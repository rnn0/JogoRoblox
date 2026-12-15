--!strict
--[[
	The only server Script (ADR-0006): the composition root.
	Builds every system with `X.new(deps)`, registers remote handlers and
	connects one Heartbeat that runs the systems inside PerfMonitor:measure
	(ADR-0005). Systems are added here story by story.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

-- In the test place (test.project.json) the game must not start.
if ServerScriptService:GetAttribute("TestMode") then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local CatalogStore = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogStore"))
local NetConfig = require(Shared:WaitForChild("Config"):WaitForChild("Net"))
local NetSchema = require(Shared:WaitForChild("NetSchema"))
local Suspicion = require(script.Parent:WaitForChild("Net"):WaitForChild("Suspicion"))
local NetLog = require(script.Parent:WaitForChild("Net"):WaitForChild("Log"))
local RemoteGate = require(script.Parent:WaitForChild("Net"):WaitForChild("RemoteGate"))
local PlayerDataConfig = require(Shared:WaitForChild("Config"):WaitForChild("PlayerData"))
local PlayerData = require(script.Parent:WaitForChild("Data"):WaitForChild("PlayerData"))
local Schema = require(script.Parent:WaitForChild("Data"):WaitForChild("Schema"))
local LagCompConfig = require(Shared:WaitForChild("Config"):WaitForChild("LagComp"))
local LagComp = require(script.Parent:WaitForChild("Combat"):WaitForChild("LagComp"))
local PingService = require(script.Parent:WaitForChild("Combat"):WaitForChild("PingService"))
local CombatConfig = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local Health = require(script.Parent:WaitForChild("Combat"):WaitForChild("Health"))
local CombatState = require(script.Parent:WaitForChild("Combat"):WaitForChild("CombatState"))
local CreditLedger = require(script.Parent:WaitForChild("Combat"):WaitForChild("CreditLedger"))
local CombatEvents = require(script.Parent:WaitForChild("Combat"):WaitForChild("CombatEvents"))
local Damage = require(script.Parent:WaitForChild("Combat"):WaitForChild("Damage"))
local DodgeHandler = require(script.Parent:WaitForChild("Combat"):WaitForChild("DodgeHandler"))
local RollService = require(script.Parent:WaitForChild("Roll"):WaitForChild("RollService"))
local RollConfig = require(Shared:WaitForChild("Config"):WaitForChild("Roll"))
local DebugMap = require(script.Parent:WaitForChild("World"):WaitForChild("DebugMap"))
local HitQuery = require(script.Parent:WaitForChild("Combat"):WaitForChild("HitQuery"))
local PlayerStrike = require(script.Parent:WaitForChild("Combat"):WaitForChild("PlayerStrike"))
local TimeControl = require(script.Parent:WaitForChild("Combat"):WaitForChild("TimeControl"))
local ProjectileSim = require(script.Parent:WaitForChild("Combat"):WaitForChild("ProjectileSim"))
local AbilityState = require(script.Parent:WaitForChild("Combat"):WaitForChild("AbilityState"))
local M1Combo = require(script.Parent:WaitForChild("Combat"):WaitForChild("M1Combo"))
local StrikeMoves = require(script.Parent:WaitForChild("Combat"):WaitForChild("StrikeMoves"))
local Cooldowns = require(script.Parent:WaitForChild("Net"):WaitForChild("Cooldowns"))
local AbilitiesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Abilities"))
local ControlsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Controls"))
local EnemyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Enemy"))
local EnemyPerf = require(script.Parent:WaitForChild("Config"):WaitForChild("EnemyPerf"))
local DebugCamps = require(script.Parent:WaitForChild("Config"):WaitForChild("DebugCamps"))
local PlayerEntities = require(script.Parent:WaitForChild("Character"):WaitForChild("PlayerEntities"))
local RespawnQueue = require(script.Parent:WaitForChild("Character"):WaitForChild("RespawnQueue"))
local EnemyWorld = require(script.Parent:WaitForChild("Enemy"):WaitForChild("EnemyWorld"))
local EnemyBodies = require(script.Parent:WaitForChild("Enemy"):WaitForChild("EnemyBodies"))

-- Power catalog (catalogo-de-poderes/001). A refused catalog shows in red in the
-- Output; with no previous valid catalog the server cannot run.
local catalogStore = CatalogStore.new({
	reportError = function(message: string)
		task.spawn(error, `[Catalogo] {message}`)
	end,
	reportWarning = function(message: string)
		warn(`[Catalogo] {message}`)
	end,
})
if not catalogStore:load(Catalog) then
	error("[Catalogo] o catálogo de poderes é inválido e não há versão anterior: o servidor não pode ligar")
end

-- Player data (dados-do-jogador/001). PlayerData is the only module that touches
-- ProfileStore (ADR-0002); the store name is picked in PlayerDataConfig.
local ProfileStore = require(ServerStorage:WaitForChild("Packages"):WaitForChild("ProfileStore"))
ProfileStore.SetConstant("AUTO_SAVE_PERIOD", PlayerDataConfig.autosaveInterval)

local function catalogHas(listName: string, id: string): boolean
	local catalog = catalogStore:get()
	if catalog == nil then
		return false
	end
	for _, entry in (catalog :: any)[listName] do
		if entry.id == id then
			return true
		end
	end
	return false
end

local playerData = PlayerData.new({
	-- Cast: ProfileStore's own type lists only `Steal` in StartSessionAsync params,
	-- but the code also takes `Cancel`, which PlayerData passes (ADR-0002 §3).
	store = ProfileStore.New(PlayerDataConfig.storeNameFor(RunService:IsStudio()), Schema.template()) :: any,
	catalog = {
		isKnownPower = function(powerId: string): boolean
			return catalogHas("powers", powerId)
		end,
		isKnownRarity = function(rarityId: string): boolean
			return catalogHas("rarities", rarityId)
		end,
	},
	clock = os.clock,
	config = PlayerDataConfig,
	log = function(message: string)
		warn(message)
	end,
	kick = function(player: Player, message: string)
		player:Kick(message)
	end,
})

-- Model of each combat entity (player character, enemy). Whoever registers an
-- entity in Health/CombatState also puts its model here, so the mirrors never mix
-- an enemy id with a player's UserId.
local entityModels: { [number]: Model } = {}

-- Server-side combat state (combate/004, ADR-0007 §2): the gate asks it whether a
-- player is alive or stunned; the client only reads the attributes.
local combatState = CombatState.new({
	config = CombatConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	attrWriter = function(id: number, state: string, stunEndsAt: number)
		local model: Model? = entityModels[id]
		if model ~= nil then
			model:SetAttribute("CombatState", state)
			model:SetAttribute("StunEndsAt", stunEndsAt)
		end
	end,
})

-- Network log and suspicion (rede-e-validacao/003): every event goes to the Output
-- and to a buffer of the last 200; above the limit the player is kicked (only logged
-- in Studio).
local netLog = NetLog.new({
	capacity = NetConfig.logCapacity,
	write = function(message: string)
		warn(message)
	end,
})
local suspicion = Suspicion.new({
	config = NetConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	kick = function(player: Player, message: string)
		player:Kick(message)
	end,
	log = function(message: string)
		netLog:add(message)
	end,
	isStudio = RunService:IsStudio(),
})

-- Remotes and the request gate (rede-e-validacao/001-003): rate, format, state.
local remoteGate = RemoteGate.new({
	schema = NetSchema,
	suspicion = suspicion,
	limits = NetConfig,
	log = function(message: string)
		netLog:add(message)
	end,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	getState = function(player: Player): string?
		return playerData:getState(player)
	end,
	isAlive = function(player: Player): boolean
		return combatState:isAlive(player)
	end,
	isStunned = function(player: Player): boolean
		return combatState:isStunned(player)
	end,
})
local remotes = remoteGate:start(ReplicatedStorage)

-- Each player's round trip (combate/001, ADR-0001 §1). The server pings through
-- the Net.Ping remote; the echo comes back through the gate (allowed while Loading).
local pingRemote = remotes:WaitForChild("Net"):WaitForChild("Ping") :: RemoteEvent
local pingService = PingService.new({
	config = LagCompConfig,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	getPlayers = function(): { Player }
		return Players:GetPlayers()
	end,
	send = function(player: Player, serverTime: number)
		pingRemote:FireClient(player, serverTime)
	end,
	networkPing = function(player: Player): number?
		-- In Studio the engine ignores simulated latency, so no cap there (ADR-0001 §1).
		if RunService:IsStudio() then
			return nil
		end
		return player:GetNetworkPing()
	end,
})
remoteGate:handle("Net.Ping", function(player: Player, serverTime: number)
	pingService:onEcho(player, serverTime)
end)

-- HP of every combat entity (combate/003, ADR-0007 §1). Players are registered
-- when their character spawns (personagem/003); enemies by their own stories.
local health = Health.new({
	config = CombatConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	mirror = function(id: number, hp: number, maxHp: number)
		local model: Model? = entityModels[id]
		if model ~= nil then
			Health.writeMirror(model, model:FindFirstChildOfClass("Humanoid"), hp, maxHp)
		end
	end,
})

-- Players' characters in the combat systems (personagem-e-controles/003): the game
-- loads characters itself, through the respawn queue (first spawn due at once).
Players.CharacterAutoLoads = false
local playerEntities = PlayerEntities.new({
	config = CombatConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	health = health,
	combatState = combatState,
	maxHpFor = function(player: Player): number
		local view = playerData:getView(player)
		local level = if view ~= nil and type(view.level) == "number" then view.level else 1
		return Health.maxHpForLevel(level, CombatConfig)
	end,
	bindModel = function(id: number, model: Instance?)
		entityModels[id] = model :: any
	end,
	configureCharacter = function(character: Instance)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid ~= nil and humanoid:IsA("Humanoid") then
			humanoid.BreakJointsOnDeath = false
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		end
	end,
})
local respawnQueue = RespawnQueue.new({
	loadCharacter = function(player: Player)
		if player.Parent ~= nil then
			player:LoadCharacterAsync()
		end
	end,
	spawn = task.spawn,
	onError = function(player: Player, message: string)
		warn(`[Personagem] não consegui criar o personagem de {player.Name}: {message}`)
	end,
})

-- Who hurt whom (combate/005-006): the credit book, the signals and the single path
-- that takes HP away. A kill of an enemy (negative id) goes to the EnemyWorld.
local creditLedger = CreditLedger.new({ config = CombatConfig })
local combatEvents = CombatEvents.new(function(message: string)
	netLog:add(message)
end)
local random = Random.new()
local enemyWorld: EnemyWorld.EnemyWorld? = nil
local playerStrike: PlayerStrike.PlayerStrike? = nil
local timeControl: TimeControl.TimeControl? = nil
-- Counter-attack windows (habilidades-qer/007): the first enemy strike inside is swallowed.
local counters: { [number]: { from: number, to: number, amount: number } } = {}
local damage = Damage.new({
	config = CombatConfig,
	health = health :: any,
	state = combatState :: any,
	credit = creditLedger :: any,
	rng = function(): number
		return random:NextNumber()
	end,
	onFrozen = function(target: number, amount: number): boolean
		return timeControl ~= nil and timeControl:store(target, amount, workspace:GetServerTimeNow())
	end,
	onKilled = function(target: number, attacker: number?)
		if target < 0 then
			if timeControl ~= nil then
				timeControl:forget(target)
			end
			if enemyWorld ~= nil then
				enemyWorld:onKilled(target, attacker)
			end
			return
		end
		local player = Players:GetPlayerByUserId(target)
		if playerStrike ~= nil then
			playerStrike:forget(target)
		end
		if timeControl ~= nil then
			timeControl:ownerGone(target, workspace:GetServerTimeNow())
		end
		if player ~= nil then
			combatEvents.PlayerDied:Fire(player)
			respawnQueue:schedule(player, workspace:GetServerTimeNow() + CombatConfig.respawnTime)
		end
	end,
})

-- Time control (habilidades-qer/006): speed of the body and the warning, and the stored damage.
local clock = TimeControl.new({
	config = CombatConfig,
	onScale = function(id: number, factor: number, now: number)
		local handle = if enemyWorld ~= nil then enemyWorld:handle(id) else nil
		if handle ~= nil then
			handle:setTimeScale(factor, now)
		end
	end,
	onRelease = function(id: number, stored: number, owner: number?, now: number)
		-- All the damage taken while frozen lands at once, heavy, with no second crit draw.
		local hit = {
			attacker = owner,
			target = id,
			abilityId = "tempo_parado",
			baseAmount = stored,
			reaction = "pesado",
			hitTime = now,
			fromPlayer = owner ~= nil,
			noCrit = true,
		}
		local outcome = damage:apply(hit :: any)
		local handle = if enemyWorld ~= nil then enemyWorld:handle(id) else nil
		if outcome.blocked == nil and handle ~= nil and enemyWorld ~= nil then
			local ownerPlayer = if owner ~= nil then Players:GetPlayerByUserId(owner) else nil
			local ownerRoot = if ownerPlayer and ownerPlayer.Character
				then ownerPlayer.Character:FindFirstChild("HumanoidRootPart")
				else nil
			local away = if ownerRoot and ownerRoot:IsA("BasePart")
				then Vector3.new(
					handle:position().X - ownerRoot.Position.X,
					0,
					handle:position().Z - ownerRoot.Position.Z
				)
				else Vector3.zero
			enemyWorld:onHit(id, "pesado", now, if away.Magnitude > 0.01 then away.Unit else Vector3.new(0, 0, 1))
		end
	end,
})

timeControl = clock

-- The living players, once per frame (enemies ask many times a frame).
local playerCache: { EnemyWorld.PlayerView } = {}
local playerCacheAt = -1
local function livingPlayers(): { EnemyWorld.PlayerView }
	local stamp = os.clock()
	if stamp == playerCacheAt then
		return playerCache
	end
	playerCacheAt = stamp
	local list: { EnemyWorld.PlayerView } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root ~= nil and root:IsA("BasePart") then
			table.insert(list, {
				id = player.UserId,
				position = root.Position,
				alive = combatState:isAlive(player),
				inCombat = combatState:inCombat(player.UserId),
			})
		end
	end
	playerCache = list
	return list
end

-- Line of sight only counts the Map group (ADR-0004); with no map yet nothing blocks.
local function lineOfSight(from: Vector3, to: Vector3): boolean
	local map = workspace:FindFirstChild("Map")
	if map == nil then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	return workspace:Raycast(from, to - from, params) == nil
end

-- The dodge (personagem-e-controles/005): accepted time, cooldown, iframes; the enemies'
-- defender queue reads the accepted time (ADR-0001 §3).
local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
local dodgeHandler = DodgeHandler.new({
	lag = LagCompConfig,
	cooldown = ControlsConfig.dodgeCooldown,
	rtt = function(playerId: number): number
		local player = Players:GetPlayerByUserId(playerId)
		return if player then pingService:getRtt(player) else 0
	end,
	tryUse = function(playerId: number, key: string, cooldown: number, now: number)
		local player = Players:GetPlayerByUserId(playerId)
		if player == nil then
			return false, now
		end
		return cooldowns:tryUse(player, key, cooldown, now)
	end,
	setIFrames = function(playerId: number, untilTime: number)
		combatState:setEffect(playerId, "iframes", untilTime)
	end,
})

-- The enemies of the world (inimigos-e-ia/007). Provisional camps until the map data.
enemyWorld = EnemyWorld.new({
	config = EnemyConfig,
	perf = EnemyPerf,
	lag = LagCompConfig,
	camps = DebugCamps,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	health = health,
	combatState = combatState,
	damage = damage,
	creditLedger = creditLedger,
	events = combatEvents,
	players = livingPlayers,
	lineOfSight = lineOfSight,
	createBody = function(request, id, enemyType)
		return EnemyBodies.create(request.position, id, enemyType)
	end,
	bindModel = function(id: number, model: Instance?)
		entityModels[id] = model :: any
	end,
	writeAttributes = function(id: number, attributes)
		local model: Model? = entityModels[id]
		if model ~= nil then
			for _, attribute in attributes do
				model:SetAttribute(attribute.name, attribute.value)
			end
		end
	end,
	grace = function(playerId: number): number
		local player = Players:GetPlayerByUserId(playerId)
		local rtt = if player then pingService:getRtt(player) else 0
		return LagComp.defenderGrace(rtt, LagCompConfig)
	end,
	dodgeTime = function(playerId: number): number?
		return dodgeHandler:dodgeTime(playerId)
	end,
	counter = function(enemy: number, playerId: number, strikeTime: number): boolean
		local window = counters[playerId]
		if window == nil or strikeTime < window.from or strikeTime > window.to or enemyWorld == nil then
			return false
		end
		counters[playerId] = nil -- only the first strike is annulled
		local handle = enemyWorld:handle(enemy)
		local player = Players:GetPlayerByUserId(playerId)
		local root = if player and player.Character then player.Character:FindFirstChild("HumanoidRootPart") else nil
		damage:apply({
			attacker = playerId,
			target = enemy,
			abilityId = "counter",
			baseAmount = window.amount,
			reaction = "pesado",
			hitTime = strikeTime,
			fromPlayer = true,
		})
		if handle ~= nil and root ~= nil and root:IsA("BasePart") then
			local away = handle:position() - root.Position
			local flat = Vector3.new(away.X, 0, away.Z)
			enemyWorld:onHit(
				enemy,
				"pesado",
				strikeTime,
				if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, 1)
			)
		end
		-- Perfect when the counter was raised in the last `perfectWindow` of the warning.
		if strikeTime - window.from <= LagCompConfig.perfectWindow then
			print("[Habilidades] contra-ataque perfeito")
		end
		return true
	end,
	perfectDodge = function(_playerId: number) end,
	playerSize = Vector3.new(2, 5, 2),
	areaScale = 1,
})

-- The player's strike (combate/007): M1 now; Q/E/R reuse the same path.
local world = enemyWorld :: EnemyWorld.EnemyWorld
local hitQuery = HitQuery.new({
	histories = world.histories :: any,
	current = function(id: number)
		return world:current(id)
	end,
	lineOfSight = lineOfSight,
	config = LagCompConfig,
})
playerStrike = PlayerStrike.new({
	lag = LagCompConfig,
	maxPending = CombatConfig.maxPendingStrikes,
	hitQuery = hitQuery :: any,
	damage = damage,
	rtt = function(playerId: number): number
		local player = Players:GetPlayerByUserId(playerId)
		return if player then pingService:getRtt(player) else 0
	end,
	isAlive = function(playerId: number): boolean
		local player = Players:GetPlayerByUserId(playerId)
		return player ~= nil and combatState:isAlive(player)
	end,
	candidates = function(): { number }
		return world:ids()
	end,
	onEffect = function(attackerId: number, effect, targets: { number }, _hitTime: number)
		local now = workspace:GetServerTimeNow()
		for _, target in targets do
			local handle = if enemyWorld ~= nil then enemyWorld:handle(target) else nil
			if handle ~= nil and timeControl ~= nil then
				if effect.kind == "freeze" then
					timeControl:freeze(target, now, effect.duration, attackerId, handle.isBoss)
				elseif effect.kind == "slow" then
					timeControl:slow(target, now, effect.duration, effect.factor)
				end
			end
		end
	end,
	onHit = function(info: PlayerStrike.HitInfo)
		world:onHit(info.target, info.reaction, info.hitTime, info.aimDir)
		-- Provisional hit flash (the real impact comes with Efeitos).
		local model: Model? = entityModels[info.target]
		if model ~= nil then
			local flash = Instance.new("Highlight")
			flash.FillColor = Color3.new(1, 1, 1)
			flash.FillTransparency = 0.3
			flash.OutlineTransparency = 1
			flash.Parent = model
			game:GetService("Debris"):AddItem(flash, 0.12)
		end
	end,
})
local strikes = playerStrike :: PlayerStrike.PlayerStrike
local projectiles = ProjectileSim.new({
	hitQuery = hitQuery :: any,
	damage = damage,
	candidates = function(): { number }
		return world:ids()
	end,
	distance = function(id: number, from: Vector3): number
		local _, position = world:current(id)
		return if position ~= nil then (position - from).Magnitude else math.huge
	end,
	blocked = function(from: Vector3, to: Vector3): boolean
		return not lineOfSight(from, to)
	end,
	onHit = function(
		_attacker: number,
		target: number,
		reaction: string,
		aimDir: Vector3,
		_origin: Vector3,
		at: number
	)
		world:onHit(target, reaction, at, aimDir)
	end,
}, function(ownerId: number): Vector3?
	local owner = Players:GetPlayerByUserId(ownerId)
	local root = if owner and owner.Character then owner.Character:FindFirstChild("HumanoidRootPart") else nil
	return if root ~= nil and root:IsA("BasePart") then root.Position else nil
end)
local m1Combo = M1Combo.new(ControlsConfig)
local abilityState = AbilityState.new()
-- The active loadout slot of each player (keys 1/2/3, Loadout.SetActive); 1 by default.
local activeSlot: { [Player]: number } = {}

remoteGate:handle("Combat.Dodge", function(player: Player, _moveDir: Vector3, pressTime: number)
	local dodgeNow = workspace:GetServerTimeNow()
	local result = dodgeHandler:handle(player.UserId, pressTime, dodgeNow)
	if result.accepted and abilityState:preparing(player.UserId, dodgeNow) then
		-- A dodge before the first hit cancels the ability; its cooldown keeps running (GDD rule 3).
		strikes:forget(player.UserId)
		projectiles:cancel(player.UserId)
		abilityState:cancel(player.UserId)
	end
	if not result.formatOk then
		suspicion:add(player, NetConfig.formatInvalidPoints, "Combat.Dodge: pressTime fora do formato")
	end
	if not result.accepted then
		-- The client already did the impulse; this tells it the cooldown (no suspicion: an honest refusal).
		(remotes:WaitForChild("Result") :: RemoteEvent):FireClient(
			player,
			"Denied",
			{ action = "Dodge", reason = "cooldown", cooldownEndsAt = result.cooldownEndsAt }
		)
	end
end)

-- The roll (roleta-de-fragmentos): the server draws, spends and saves, then answers.
local resultRemote = remotes:WaitForChild("Result") :: RemoteEvent
local rollService = RollService.new({
	playerData = playerData :: any,
	catalog = function()
		return catalogStore:get()
	end,
	config = RollConfig,
	rng = function(): number
		return random:NextNumber()
	end,
	newUid = function(): string
		return game:GetService("HttpService"):GenerateGUID(false)
	end,
	now = os.time,
	inCombat = function(player: Player): boolean
		return combatState:inCombat(player.UserId)
	end,
	luckActive = function(_player: Player): boolean
		return false -- luck potions arrive with Economia
	end,
})

-- Mirrors for the on-screen panel (provisional until the HUD State channel): the Fragments, the
-- pity counter and the owned powers, as Player attributes. The saved table never leaves the server.
local function mirrorData(player: Player, view: { [string]: any })
	local catalog = catalogStore:get()
	if catalog ~= nil and type(view.fragments) == "table" then
		for _, fragment in catalog.fragmentTypes do
			local earned = view.fragments[fragment.id] or 0
			local paid = view.fragments[fragment.id .. "_pago"] or 0
			player:SetAttribute("Frag_" .. fragment.id, earned + paid)
		end
	end
	player:SetAttribute("PityCount", view.pityCount or 0)
	local owned = ""
	if type(view.ownedPowers) == "table" then
		for _, entry in view.ownedPowers do
			owned ..= `{entry.uid}|{entry.powerId}|{entry.rarityId};`
		end
	end
	player:SetAttribute("OwnedPowers", owned)
	local equipped = if type(view.equipped) == "table" then table.concat(view.equipped, ";") else ""
	player:SetAttribute("Equipped", equipped)
end
playerData.Changed:Connect(mirrorData)

remoteGate:handle("Roll.Roll", function(player: Player, fragmentType: string)
	local outcome, denied = rollService:roll(player, fragmentType)
	if outcome == nil then
		if RunService:IsStudio() then
			warn(`[Roleta] recusada: {denied}`)
		end
		resultRemote:FireClient(player, "Denied", { action = "Roll", reason = denied })
		return
	end
	resultRemote:FireClient(player, "Roll", outcome)
	if outcome.rarityId == "insano" then
		local catalog = catalogStore:get()
		local powerName = outcome.powerId
		if catalog ~= nil then
			for _, power in catalog.powers do
				if power.id == outcome.powerId then
					powerName = power.displayName
				end
			end
		end
		for _, other in Players:GetPlayers() do
			resultRemote:FireClient(
				other,
				"Announce",
				{ text = `{player.DisplayName} tirou um poder INSANO: {powerName}!` }
			)
		end
	end
end)

remoteGate:handle("Loadout.Equip", function(player: Player, slot: number, uid: string)
	local view = playerData:getView(player)
	if view == nil or type(view.equipped) ~= "table" or slot > #view.equipped + 1 then
		return
	end
	local list: { string } = table.clone(view.equipped)
	list[slot] = uid
	playerData:setEquipped(player, list)
end)

remoteGate:handle("Loadout.SetActive", function(player: Player, slot: number)
	local view = playerData:getView(player)
	if view ~= nil and type(view.equipped) == "table" and view.equipped[slot] ~= nil then
		activeSlot[player] = slot
		player:SetAttribute("ActiveSlot", slot)
	end
end)

-- Studio help: says once why a click did nothing.
local droppedWarned: { [string]: boolean } = {}
local function m1Dropped(reason: string)
	if RunService:IsStudio() and not droppedWarned[reason] then
		droppedWarned[reason] = true
		warn(`[M1] clique ignorado: {reason}`)
	end
end

-- The equipped power of the active slot. Provisional, Studio only: a player with no
-- power fights with the first power of the catalog (common, not awakened).
local function currentLoadout(player: Player, view: { [string]: any }, catalog: any): StrikeMoves.Loadout?
	local loadout = StrikeMoves.loadout(view, catalog, activeSlot[player] or 1)
	if loadout == nil and RunService:IsStudio() then
		loadout = { power = catalog.powers[1], rarityMult = catalog.rarities[1].rarityMult, awakened = false }
	end
	return loadout
end

remoteGate:handle("Combat.M1", function(player: Player, aimDir: Vector3, origin: Vector3, pressTime: number)
	local now = workspace:GetServerTimeNow()
	local view = playerData:getView(player)
	local catalog = catalogStore:get()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if view == nil or catalog == nil or root == nil or not root:IsA("BasePart") then
		m1Dropped("sem dados salvos, catálogo ou personagem")
		return
	end
	local loadout = currentLoadout(player, view, catalog)
	if loadout == nil then
		m1Dropped("nenhum poder equipado")
		return -- no power equipped: nothing to strike with
	end
	if abilityState:busy(player.UserId, now) then
		return -- an ability is being prepared or delivered: M1 waits (GDD habilidades rule 3)
	end
	-- A click inside the cooldown is dropped quietly (the client already paces itself).
	if not cooldowns:tryUse(player, "M1", ControlsConfig.m1Cooldown, now) then
		return
	end
	local step = m1Combo:advance(player.UserId, now)
	local move = StrikeMoves.m1(loadout, step, ControlsConfig.comboLength, CombatConfig.awakenMult)
	local _, formatOk =
		strikes:submit({ id = player.UserId, position = root.Position }, move, aimDir, origin, pressTime, now)
	if not formatOk then
		suspicion:add(player, NetConfig.formatInvalidPoints, "Combat.M1: pressTime fora do formato")
	end
end)

-- Q/E/R (habilidades-qer/001 and 003): one ability at a time, cooldown per power and key.
local function denyAbility(player: Player, slot: string, reason: string, cooldownEndsAt: number?)
	(remotes:WaitForChild("Result") :: RemoteEvent):FireClient(
		player,
		"Denied",
		{ action = "Ability", slot = slot, reason = reason, cooldownEndsAt = cooldownEndsAt }
	)
end

remoteGate:handle(
	"Combat.Ability",
	function(player: Player, slot: string, aimDir: Vector3, origin: Vector3, pressTime: number)
		local now = workspace:GetServerTimeNow()
		local view = playerData:getView(player)
		local catalog = catalogStore:get()
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if view == nil or catalog == nil or root == nil or not root:IsA("BasePart") then
			return
		end
		local loadout = currentLoadout(player, view, catalog)
		if loadout == nil then
			return
		end
		if abilityState:busy(player.UserId, now) then
			denyAbility(player, slot, "busy", nil)
			return
		end
		local plan, why = StrikeMoves.ability(loadout, slot, CombatConfig.awakenMult, AbilitiesConfig)
		if plan == nil then
			denyAbility(player, slot, why or "unknown", nil)
			return
		end
		local used, endsAt = cooldowns:tryUse(player, plan.cooldownKey, plan.cooldown, now)
		if not used then
			denyAbility(player, slot, "cooldown", endsAt)
			return
		end
		abilityState:start(player.UserId, now + plan.firstHitAfter, now + plan.endsAfter)
		local defense = plan.defense
		if defense ~= nil then
			if defense.kind == "shield" then
				combatState:setEffect(player.UserId, "shield", now + defense.duration, defense.reduction)
			elseif defense.kind == "counter" then
				counters[player.UserId] = { from = now, to = now + defense.duration, amount = defense.amount }
			end
		end
		if plan.projectile ~= nil then
			projectiles:schedule(player.UserId, now + plan.firstHitAfter, aimDir, plan.projectile)
		end
		local attacker = { id = player.UserId, position = root.Position }
		for _, move in plan.moves do
			local _, formatOk = strikes:submit(attacker, move, aimDir, origin, pressTime, now)
			if not formatOk then
				suspicion:add(player, NetConfig.formatInvalidPoints, "Combat.Ability: pressTime fora do formato")
				break
			end
		end
	end
)

DebugMap.build(workspace)

-- The single server loop (ADR-0005). PerfMonitor:measure wraps it in a later story.
RunService.Heartbeat:Connect(function(dt: number)
	pingService:step()
	local now = workspace:GetServerTimeNow()
	health:stepRegen(now)
	combatState:step(now)
	clock:step(now)
	respawnQueue:step(now)
	strikes:step(now)
	projectiles:step(now)
	playerData:step()
	-- Fell off the world: a death like any other (the Humanoid cannot die, see PlayerEntities).
	for _, player in Players:GetPlayers() do
		local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") else nil
		if
			root ~= nil
			and root:IsA("BasePart")
			and root.Position.Y < CombatConfig.voidY
			and combatState:isAlive(player)
		then
			combatState:setState(player.UserId, "Dead")
			clock:ownerGone(player.UserId, now)
			combatEvents.PlayerDied:Fire(player)
			respawnQueue:schedule(player, now + CombatConfig.respawnTime)
		end
	end
	if enemyWorld ~= nil then
		enemyWorld:step(dt)
	end
end)

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		playerEntities:onCharacter(player, character)
	end)
	local state = playerData:loadAsync(player)
	-- Only a player whose data is there gets a body (a failed load was kicked).
	if state == "Loaded" or state == "ReadOnly" then
		if RunService:IsStudio() and state == "Loaded" then
			-- Provisional, Studio only: Fragments to try the roll (nothing earns them yet).
			playerData:addFragments(player, "poder", 20)
			playerData:addFragments(player, "mundo_espirito", 10)
			playerData:addFragments(player, "mundo_broca", 10)
		end
		local view = playerData:getView(player)
		if view ~= nil then
			mirrorData(player, view)
		end
		respawnQueue:schedule(player, workspace:GetServerTimeNow())
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player: Player)
	remoteGate:forget(player)
	pingService:forget(player)
	if enemyWorld ~= nil then
		enemyWorld.tokens:releaseAllFor(player.UserId)
	end
	suspicion:forget(player)
	strikes:forget(player.UserId)
	clock:ownerGone(player.UserId, workspace:GetServerTimeNow())
	cooldowns:forget(player)
	activeSlot[player] = nil
	dodgeHandler:forget(player.UserId)
	m1Combo:forget(player.UserId)
	abilityState:forget(player.UserId)
	projectiles:cancel(player.UserId)
	counters[player.UserId] = nil
	respawnQueue:forget(player)
	playerEntities:onLeaving(player)
	playerData:release(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
