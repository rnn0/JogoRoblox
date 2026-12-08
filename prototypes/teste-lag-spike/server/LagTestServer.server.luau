--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
--
-- One enemy walks side to side and attacks with a red telegraph. Every M1 and every enemy strike is
-- judged twice: with ADR-0001's compensation and without it (as the first prototype did). The
-- mode chosen with C decides what really happens; both results go to the player's screen and Output.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("LagTestShared")
local Config = require(Shared:WaitForChild("Config"))
local HitShapes = require(Shared:WaitForChild("HitShapes"))
local LagComp = require(script.Parent.LagComp)
local PositionHistory = require(script.Parent.PositionHistory)
local RttEstimator = require(script.Parent.RttEstimator)
local Tests = require(script.Parent.Tests)

local IS_STUDIO = RunService:IsStudio()

local function now(): number
	return workspace:GetServerTimeNow()
end

-- 1. Unit tests -----------------------------------------------------------------------------
do
	local passed, failed, lines = Tests.run()
	for _, line in lines do
		warn(line)
	end
	print(string.format("[TesteLag] Testes de unidade: %d ok, %d falharam", passed, failed))
	workspace:SetAttribute("UnitTests", string.format("%d ok, %d falharam", passed, failed))
end

-- 2. Remotes --------------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "LagTestRemotes"
local CombatRemote = Instance.new("RemoteEvent")
CombatRemote.Name = "Combat"
CombatRemote.Parent = remotes
local PingRemote = Instance.new("RemoteEvent")
PingRemote.Name = "Ping"
PingRemote.Parent = remotes
local ResultRemote = Instance.new("RemoteEvent")
ResultRemote.Name = "Result"
ResultRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local compensationOn = true
workspace:SetAttribute("CompensationOn", compensationOn)

-- 3. Enemy (a real Humanoid, so replication matches the real game) -------------------------
local enemy = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
enemy.Name = "Alvo"
local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid") :: Humanoid
local enemyRoot = enemy:FindFirstChild("HumanoidRootPart") :: BasePart
enemyHumanoid.WalkSpeed = Config.enemyWalkSpeed
enemyHumanoid.MaxHealth = 1e9
enemyHumanoid.Health = 1e9
enemyHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
enemy:PivotTo(CFrame.new(Config.enemyHome))
enemy.Parent = workspace
-- ADR-0001: enemies never belong to a client.
for _, d in enemy:GetDescendants() do
	if d:IsA("BasePart") and not d.Anchored then
		d:SetNetworkOwner(nil)
	end
end

local history = PositionHistory.new(math.ceil(Config.historyHz * Config.historySeconds))

-- One Heartbeat loop: record history and run scheduled decisions.
type Scheduled = { at: number, run: () -> () }
local queue: { Scheduled } = {}
local function schedule(at: number, run: () -> ())
	table.insert(queue, { at = at, run = run })
end

local recordAccumulator = 0
RunService.Heartbeat:Connect(function(dt: number)
	recordAccumulator += dt
	local step = 1 / Config.historyHz
	if recordAccumulator >= step then
		recordAccumulator -= step
		if recordAccumulator > step then
			recordAccumulator = 0
		end
		history:record(now(), enemyRoot.CFrame, Config.enemyHitbox)
	end
	local t = now()
	local i = 1
	while i <= #queue do
		local item = queue[i]
		if item.at <= t then
			table.remove(queue, i)
			item.run()
		else
			i += 1
		end
	end
end)

-- 4. Per-player state ---------------------------------------------------------------------
type PlayerState = {
	rtt: RttEstimator.RttEstimator,
	pings: { [number]: number },
	nextPingId: number,
	lastM1Receive: number,
	lastDodgeReceive: number,
	lastDodgeAccepted: number,
	lastDodgeRaw: number,
	joinedAt: number,
}
local states: { [Player]: PlayerState } = {}

local function addPlayer(player: Player)
	states[player] = {
		rtt = RttEstimator.new(Config.rttAlpha),
		pings = {},
		nextPingId = 0,
		lastM1Receive = -math.huge,
		lastDodgeReceive = -math.huge,
		lastDodgeAccepted = -math.huge,
		lastDodgeRaw = -math.huge,
		joinedAt = now(),
	}
end
Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end
Players.PlayerRemoving:Connect(function(player: Player)
	states[player] = nil
end)

local function effectiveRtt(player: Player, state: PlayerState): number
	local enginePing: number? = nil
	if not IS_STUDIO then
		enginePing = player:GetNetworkPing()
	end
	return LagComp.capRtt(state.rtt:get(), enginePing, Config)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Echo pings
task.spawn(function()
	while true do
		task.wait(Config.pingInterval)
		for player, state in states do
			state.nextPingId += 1
			state.pings[state.nextPingId] = now()
			state.pings[state.nextPingId - 10] = nil
			PingRemote:FireClient(player, state.nextPingId)
		end
	end
end)

PingRemote.OnServerEvent:Connect(function(player: Player, id: any)
	local state = states[player]
	if not state or typeof(id) ~= "number" then
		return
	end
	local sent = state.pings[id]
	if sent then
		state.pings[id] = nil
		if now() - state.joinedAt < Config.rttWarmup then
			return
		end
		state.rtt:addSample(now() - sent)
		player:SetAttribute("RttMs", math.floor(effectiveRtt(player, state) * 1000 + 0.5))
	end
end)

-- 5. Player M1 ------------------------------------------------------------------------------
local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude

local function lineOfSight(from: Vector3, to: Vector3): boolean
	local ignore: { Instance } = { enemy }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	losParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, losParams) == nil
end

local function handleM1(player: Player, state: PlayerState, aimDir: any, origin: any, pressTime: any, clientSaw: any)
	if typeof(aimDir) ~= "Vector3" or typeof(origin) ~= "Vector3" or typeof(pressTime) ~= "number" then
		return
	end
	if aimDir ~= aimDir or origin ~= origin or aimDir.Magnitude < 0.9 or aimDir.Magnitude > 1.1 then
		return
	end
	local receive = now()
	if receive - state.lastM1Receive < Config.m1Cooldown - Config.cooldownGrace then
		return
	end
	state.lastM1Receive = receive
	local root = rootOf(player)
	if not root then
		return
	end

	local rtt = effectiveRtt(player, state)
	local accepted, formatOk = LagComp.acceptedTime(pressTime, receive, rtt, Config)

	-- With compensation: client origin within tolerance, enemy rewound OR current.
	local usedOrigin = origin
	if (origin - root.Position).Magnitude > Config.originTolerance then
		usedOrigin = root.Position
	end
	local areaCF, areaSize = HitShapes.m1Box(usedOrigin, aimDir, Config.m1Reach, Config.m1Width, Config.m1Height)
	local view = LagComp.viewTime(accepted, receive, rtt, Config)
	local pastCF, pastSize = history:sampleAt(view)
	local hitPast = pastCF ~= nil
		and pastSize ~= nil
		and HitShapes.boxOverlapsBox(areaCF, areaSize, pastCF, pastSize, Config.hitTolerance)
	local hitNow = HitShapes.boxOverlapsBox(areaCF, areaSize, enemyRoot.CFrame, Config.enemyHitbox, Config.hitTolerance)
	local withComp = (hitPast or hitNow) and lineOfSight(usedOrigin, enemyRoot.Position)

	-- Without compensation (first prototype): server's copy of the player, enemy as it is now.
	local plainCF, plainSize = HitShapes.m1Box(root.Position, aimDir, Config.m1Reach, Config.m1Width, Config.m1Height)
	local withoutComp = HitShapes.boxOverlapsBox(plainCF, plainSize, enemyRoot.CFrame, Config.enemyHitbox, 0)

	local applied = if compensationOn then withComp else withoutComp
	local decidedBy = if hitPast and hitNow then "as duas" elseif hitPast then "rebobinada" elseif hitNow then "atual" else "nenhuma"
	local rewindMs = math.floor((receive - view) * 1000 + 0.5)

	ResultRemote:FireClient(player, "M1", {
		applied = applied,
		withComp = withComp,
		withoutComp = withoutComp,
		clientSaw = clientSaw == true,
		decidedBy = decidedBy,
		rewindMs = rewindMs,
		rttMs = math.floor(rtt * 1000 + 0.5),
		formatOk = formatOk,
	})
	print(string.format(
		"[TesteLag] M1 %s | tela=%s com=%s sem=%s | posição=%s | rebobinou %d ms | rtt %d ms",
		player.Name,
		tostring(clientSaw == true),
		tostring(withComp),
		tostring(withoutComp),
		decidedBy,
		rewindMs,
		math.floor(rtt * 1000 + 0.5)
	))
end

-- 6. Player dodge ---------------------------------------------------------------------------
local function handleDodge(player: Player, state: PlayerState, pressTime: any)
	if typeof(pressTime) ~= "number" then
		return
	end
	local receive = now()
	if receive - state.lastDodgeReceive < Config.dodgeCooldown - Config.cooldownGrace then
		return
	end
	local accepted = LagComp.acceptedTime(pressTime, receive, effectiveRtt(player, state), Config)
	state.lastDodgeReceive = receive
	state.lastDodgeAccepted = accepted
	if pressTime == pressTime and math.abs(pressTime - receive) < Config.formatPastLimit then
		state.lastDodgeRaw = pressTime
	else
		state.lastDodgeRaw = receive
	end
end

CombatRemote.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any, c: any, d: any)
	local state = states[player]
	if not state then
		return
	end
	if action == "M1" then
		handleM1(player, state, a, b, c, d)
	elseif action == "Dodge" then
		handleDodge(player, state, a)
	elseif action == "Toggle" then
		compensationOn = not compensationOn
		workspace:SetAttribute("CompensationOn", compensationOn)
		print("[TesteLag] Compensação " .. (if compensationOn then "LIGADA" else "DESLIGADA") .. " por " .. player.Name)
	end
end)

-- 7. Enemy strike: decided twice --------------------------------------------------------------
local function strikePlayer(player: Player, state: PlayerState, center: Vector3, strikeTime: number)
	-- Without compensation: at strikeTime, server position, dodge counted from when it arrived.
	local root = rootOf(player)
	if not root then
		return
	end
	local inAreaPlain = HitShapes.pointInFlatCircle(root.Position, center, Config.enemyAttackRadius)
	local dodgedPlain = state.lastDodgeReceive <= strikeTime and strikeTime < state.lastDodgeReceive + Config.dodgeIFrames
	local hurtPlain = inAreaPlain and not dodgedPlain

	-- What the player's own screen showed: dodge pressed before the fill ended (synced clock).
	local screenDodged = state.lastDodgeRaw <= strikeTime and strikeTime < state.lastDodgeRaw + Config.dodgeIFrames
	-- Only a dodge pressed in the last second counts as "tried to dodge this strike".
	local sinceDodge = strikeTime - state.lastDodgeRaw
	local screenMarginMs: number? = if sinceDodge > -1 and sinceDodge < 1 then math.floor(sinceDodge * 1000 + 0.5) else nil

	local rtt = effectiveRtt(player, state)
	local grace = LagComp.defenderGrace(rtt, Config)
	schedule(strikeTime + grace, function()
		local laterRoot = rootOf(player)
		if not laterRoot or not states[player] then
			return
		end
		local inArea = HitShapes.pointInFlatCircle(laterRoot.Position, center, Config.enemyAttackRadius)
		local safe, perfect = LagComp.dodgeCovers(state.lastDodgeAccepted, strikeTime, Config)
		local hurtComp = inArea and not safe

		local hurt = if compensationOn then hurtComp else hurtPlain
		if hurt then
			local humanoid = (laterRoot.Parent :: Model):FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:TakeDamage(Config.enemyDamage)
			end
		end
		ResultRemote:FireClient(player, "Strike", {
			hurt = hurt,
			hurtComp = hurtComp,
			hurtPlain = hurtPlain,
			inArea = inArea,
			screenDodged = screenDodged,
			screenMarginMs = screenMarginMs,
			perfect = inArea and safe and perfect,
			graceMs = math.floor(grace * 1000 + 0.5),
		})
		print(string.format(
			"[TesteLag] Golpe no %s | área=%s esquivou_na_tela=%s (%s) | com=%s sem=%s perfeita=%s | espera %d ms",
			player.Name,
			tostring(inArea),
			tostring(screenDodged),
			if screenMarginMs then string.format("margem %d ms", screenMarginMs) else "sem esquiva recente",
			if hurtComp then "levou" else "salvo",
			if hurtPlain then "levou" else "salvo",
			tostring(inArea and safe and perfect),
			math.floor(grace * 1000 + 0.5)
		))
	end)
end

local function nearestPlayer(): (Player?, BasePart?)
	local best: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDist = Config.enemyRange
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root then
			local dist = (root.Position - enemyRoot.Position).Magnitude
			if dist < bestDist then
				best, bestRoot, bestDist = player, root, dist
			end
		end
	end
	return best, bestRoot
end

task.spawn(function()
	local side = 1
	local lastAttack = now()
	while true do
		-- Walk side to side (a moving target is what makes rewinding matter).
		side = -side
		enemyHumanoid:MoveTo(Config.enemyHome + Vector3.new(side * Config.enemyStrafeDistance, 0, 0))
		task.wait(Config.enemyStrafeTime)

		if now() - lastAttack >= Config.enemyAttackEvery then
			local target, targetRoot = nearestPlayer()
			if target and targetRoot then
				lastAttack = now()
				enemyHumanoid:MoveTo(enemyRoot.Position)
				local center = Vector3.new(targetRoot.Position.X, 0, targetRoot.Position.Z)
				local startsAt = now()
				local strikeTime = startsAt + Config.enemyWindup
				local diameter = Config.enemyAttackRadius * 2
				enemy:SetAttribute("TelegraphShape", "circle")
				enemy:SetAttribute("TelegraphCFrame", CFrame.new(center))
				enemy:SetAttribute("TelegraphSize", Vector3.new(diameter, 0.2, diameter))
				enemy:SetAttribute("TelegraphStartsAt", startsAt)
				enemy:SetAttribute("TelegraphEndsAt", strikeTime) -- last, per ADR-0001
				schedule(strikeTime, function()
					for player, state in states do
						strikePlayer(player, state, center, strikeTime)
					end
				end)
				task.wait(Config.enemyWindup + 0.3)
			end
		end
	end
end)

print("[TesteLag] Servidor pronto. Compensação LIGADA (tecla C troca).")
