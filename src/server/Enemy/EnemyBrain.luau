--!strict
--[[
	The decisions of one enemy (GDD inimigos-e-ia, States and Transitions and rules
	1-8; story inimigos-e-ia/004). Pure: it gets a picture of the world and answers
	with actions; the enemy handle (story 007) carries them out. It only decides on
	its own turn (EnemyScheduler). Sleeping and stunned are not states here: the
	scheduler does not call a sleeping enemy, and a stunned one is passed in.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))
local Threat = require(script.Parent.Threat)

export type Mode = "Idle" | "Alert" | "Chase" | "Attack" | "Recover" | "Return"

export type Config = {
	aggroRange: number,
	leashRange: number,
	proximityWeight: number,
	retargetFactor: number,
	retargetInterval: number,
	recoverTime: number,
	returnAfterNoTarget: number,
	idleRange: number,
	arriveRange: number,
	noPathLimit: number,
	prowlMin: number,
	prowlMax: number,
}

export type PlayerInfo = {
	id: number,
	position: Vector3,
	alive: boolean,
	--- A clear line from the enemy to the player (no Map wall).
	visible: boolean,
	damageDealt10s: number,
	--- There is no path on foot to this player right now.
	pathBlocked: boolean,
}

export type Snapshot = {
	position: Vector3,
	camp: Vector3,
	players: { PlayerInfo },
	--- A neighbor of the same camp entered Alert.
	campAlerted: boolean,
	stunned: boolean,
}

export type Action =
	{ kind: "moveTo", position: Vector3 }
	| { kind: "hold", facing: Vector3? }
	| { kind: "startAttack", target: number, direction: Vector3 }
	| { kind: "alert" }
	| { kind: "returnToCamp" }
	| { kind: "arrive" }

export type Tokens = {
	tryTake: (self: Tokens, playerId: number, enemyId: number) -> boolean,
	release: (self: Tokens, playerId: number, enemyId: number) -> (),
}

export type Deps = {
	id: number,
	enemyType: EnemyTypes.EnemyType,
	config: Config,
	tokens: Tokens,
}

export type EnemyBrain = {
	think: (self: EnemyBrain, snapshot: Snapshot, now: number) -> { Action },
	strikeFinished: (self: EnemyBrain, now: number) -> (),
	interrupt: (self: EnemyBrain, now: number) -> (),
	reset: (self: EnemyBrain) -> (),
	mode: (self: EnemyBrain) -> Mode,
	target: (self: EnemyBrain) -> number?,
}

type Internal = EnemyBrain & {
	deps: Deps,
	state: Mode,
	targetId: number?,
	lastReview: number,
	noTargetSince: number?,
	noPathSince: number?,
	attackReadyAt: number,
	attackStartedAt: number,
	recoverUntil: number,
	tokenFor: number?,
}

local EnemyBrain = {}
EnemyBrain.__index = EnemyBrain

--- How close the enemy must be to land its attack: the reach of the area it draws.
function EnemyBrain.attackReach(attack: EnemyTypes.Attack): number
	local shape = attack.shape
	if shape.kind == "caixa" then
		return shape.offset + shape.size.Z / 2
	elseif shape.kind == "esfera" then
		return shape.radius
	else
		return shape.length
	end
end

function EnemyBrain.new(deps: Deps): EnemyBrain
	local self = setmetatable({
		deps = deps,
		state = "Idle",
		targetId = nil,
		lastReview = 0,
		noTargetSince = nil,
		noPathSince = nil,
		attackReadyAt = 0,
		attackStartedAt = 0,
		recoverUntil = 0,
		tokenFor = nil,
	}, EnemyBrain)
	return (self :: any) :: EnemyBrain
end

function EnemyBrain.mode(self: Internal): Mode
	return self.state
end

function EnemyBrain.target(self: Internal): number?
	return self.targetId
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function distance(a: Vector3, b: Vector3): number
	return flat(a - b).Magnitude
end

local function releaseToken(self: Internal)
	if self.tokenFor ~= nil then
		self.deps.tokens:release(self.tokenFor, self.deps.id)
		self.tokenFor = nil
	end
end

local function findPlayer(players: { PlayerInfo }, id: number?): PlayerInfo?
	if id == nil then
		return nil
	end
	for _, player in players do
		if player.id == id and player.alive then
			return player
		end
	end
	return nil
end

-- Candidates for the target: living players within aggroRange and in sight.
local function candidates(self: Internal, snapshot: Snapshot): { Threat.Candidate }
	local list: { Threat.Candidate } = {}
	for _, player in snapshot.players do
		local d = distance(snapshot.position, player.position)
		if player.alive and player.visible and d <= self.deps.config.aggroRange then
			table.insert(list, { id = player.id, damageDealt10s = player.damageDealt10s, distance = d })
		end
	end
	return list
end

local function startReturn(self: Internal, snapshot: Snapshot): { Action }
	releaseToken(self)
	self.state = "Return"
	self.targetId = nil
	self.noTargetSince = nil
	self.noPathSince = nil
	return { { kind = "returnToCamp" }, { kind = "moveTo", position = snapshot.camp } }
end

local function doReturn(self: Internal, snapshot: Snapshot): { Action }
	if distance(snapshot.position, snapshot.camp) <= self.deps.config.arriveRange then
		self.state = "Idle"
		return { { kind = "arrive" } }
	end
	return { { kind = "moveTo", position = snapshot.camp } }
end

local function doIdle(self: Internal, snapshot: Snapshot): { Action }
	local seen = false
	for _, player in snapshot.players do
		if
			player.alive
			and player.visible
			and distance(snapshot.position, player.position) <= self.deps.config.aggroRange
		then
			seen = true
			break
		end
	end
	if seen then
		self.state = "Alert"
		self.lastReview = -math.huge
		return { { kind = "alert" } }
	end
	if snapshot.campAlerted then
		self.state = "Alert"
		self.lastReview = -math.huge
		return {}
	end
	if distance(snapshot.position, snapshot.camp) > self.deps.config.idleRange then
		return { { kind = "moveTo", position = snapshot.camp } }
	end
	return {}
end

-- Where a ranged or melee enemy wants to stand against `target`, or nil to stay.
local function chaseMove(self: Internal, snapshot: Snapshot, target: PlayerInfo): Action?
	local enemyType = self.deps.enemyType
	local d = distance(snapshot.position, target.position)
	local range = enemyType.preferredRange
	if range ~= nil then
		if d < range.retreatBelow then
			local away = flat(snapshot.position - target.position)
			local direction = if away.Magnitude > 1e-6 then away.Unit else Vector3.new(0, 0, 1)
			return { kind = "moveTo", position = target.position + direction * ((range.min + range.max) / 2) }
		elseif d > range.max then
			local toward = flat(snapshot.position - target.position)
			local direction = if toward.Magnitude > 1e-6 then toward.Unit else Vector3.new(0, 0, 1)
			return { kind = "moveTo", position = target.position + direction * ((range.min + range.max) / 2) }
		end
		return nil
	end
	local reach = EnemyBrain.attackReach(enemyType.attack)
	if d > reach then
		return { kind = "moveTo", position = target.position }
	end
	return nil
end

-- Is the target where this enemy can land its attack? A ranged enemy only shoots
-- between its retreat distance and its maximum; a melee one inside its reach.
local function inAttackRange(self: Internal, snapshot: Snapshot, target: PlayerInfo): boolean
	local enemyType = self.deps.enemyType
	local d = distance(snapshot.position, target.position)
	local range = enemyType.preferredRange
	if range ~= nil then
		return d >= range.retreatBelow and d <= range.max
	end
	return d <= EnemyBrain.attackReach(enemyType.attack)
end

-- Is the target close enough that this enemy needs an attack token to go on? Melee
-- enemies ask a little before their reach, so the ones without a token wait outside.
local function needsToken(self: Internal, snapshot: Snapshot, target: PlayerInfo): boolean
	local enemyType = self.deps.enemyType
	local d = distance(snapshot.position, target.position)
	local range = enemyType.preferredRange
	if range ~= nil then
		return d >= range.retreatBelow and d <= range.max
	end
	return d <= math.max(EnemyBrain.attackReach(enemyType.attack), self.deps.config.prowlMax)
end

-- Without a token a melee enemy prowls at prowlMin..prowlMax; a ranged one only aims.
local function prowl(self: Internal, snapshot: Snapshot, target: PlayerInfo): { Action }
	local facing = flat(target.position - snapshot.position)
	local face = if facing.Magnitude > 1e-6 then facing.Unit else nil
	if self.deps.enemyType.preferredRange ~= nil then
		return { { kind = "hold", facing = face } }
	end
	local config = self.deps.config
	local d = distance(snapshot.position, target.position)
	local away = flat(snapshot.position - target.position)
	local direction = if away.Magnitude > 1e-6 then away.Unit else Vector3.new(0, 0, 1)
	if d > config.prowlMax or d < config.prowlMin then
		return {
			{ kind = "moveTo", position = target.position + direction * ((config.prowlMin + config.prowlMax) / 2) },
		}
	end
	return { { kind = "hold", facing = face } }
end

-- Alert and Chase: pick the target, check the leash and the path, then move or attack.
local function engaged(self: Internal, snapshot: Snapshot, now: number): { Action }
	local config = self.deps.config
	local list = candidates(self, snapshot)
	local bestId, bestScore = Threat.best(list, config)

	local current = findPlayer(snapshot.players, self.targetId)
	if current == nil then
		self.targetId = nil
	end

	if self.targetId == nil then
		if bestId == nil then
			local since = self.noTargetSince or now
			self.noTargetSince = since
			if now - since >= config.returnAfterNoTarget then
				return startReturn(self, snapshot)
			end
			return { { kind = "hold" } }
		end
		self.targetId = bestId
		self.lastReview = now
		self.noTargetSince = nil
		current = findPlayer(snapshot.players, bestId)
	elseif now - self.lastReview >= config.retargetInterval then
		self.lastReview = now
		local currentScore = 0
		for _, candidate in list do
			if candidate.id == self.targetId then
				currentScore = Threat.score(candidate.damageDealt10s, candidate.distance, config)
			end
		end
		if bestId ~= nil and bestId ~= self.targetId and Threat.shouldSwitch(currentScore, bestScore, config) then
			self.targetId = bestId
			current = findPlayer(snapshot.players, bestId)
		end
	end

	local target = current :: PlayerInfo
	self.state = "Chase"

	-- Too far from the camp: give up.
	if distance(target.position, snapshot.camp) > config.leashRange then
		return startReturn(self, snapshot)
	end

	-- No way to reach the target for too long: give up (a ranged enemy with a clear
	-- view keeps shooting).
	local ranged = self.deps.enemyType.preferredRange ~= nil
	if target.pathBlocked and not (ranged and target.visible) then
		local since = self.noPathSince or now
		self.noPathSince = since
		if now - since >= config.noPathLimit then
			return startReturn(self, snapshot)
		end
	else
		self.noPathSince = nil
	end

	if target.visible and now >= self.attackReadyAt and needsToken(self, snapshot, target) then
		if self.tokenFor ~= target.id then
			releaseToken(self)
			if not self.deps.tokens:tryTake(target.id, self.deps.id) then
				return prowl(self, snapshot, target)
			end
			self.tokenFor = target.id
		end
		if inAttackRange(self, snapshot, target) then
			self.state = "Attack"
			self.attackStartedAt = now
			local direction = flat(target.position - snapshot.position)
			-- The direction is fixed at the start of the warning.
			local fixed = if direction.Magnitude > 1e-6 then direction.Unit else Vector3.new(0, 0, -1)
			return { { kind = "startAttack", target = target.id, direction = fixed } }
		end
	elseif self.tokenFor ~= nil then
		-- Out of reach or on cooldown: do not sit on a token.
		releaseToken(self)
	end

	local move = chaseMove(self, snapshot, target)
	if move ~= nil then
		return { move }
	end
	return { { kind = "hold", facing = flat(target.position - snapshot.position) } }
end

--- One decision. Call it only on this enemy's turn. Returns what to do now.
function EnemyBrain.think(self: Internal, snapshot: Snapshot, now: number): { Action }
	if snapshot.stunned then
		return {}
	end
	if self.state == "Return" then
		return doReturn(self, snapshot)
	elseif self.state == "Idle" then
		local actions = doIdle(self, snapshot)
		if (self.state :: Mode) ~= "Alert" then
			return actions
		end
		-- Noticed someone: pick the target in the same turn.
		local rest = engaged(self, snapshot, now)
		for _, action in rest do
			table.insert(actions, action)
		end
		return actions
	elseif self.state == "Attack" then
		return {}
	elseif self.state == "Recover" then
		if now < self.recoverUntil then
			return { { kind = "hold" } }
		end
		self.state = "Chase"
	end
	return engaged(self, snapshot, now)
end

--- The strike landed (the warning ended and its decision ran): recover, give the token back.
function EnemyBrain.strikeFinished(self: Internal, now: number)
	if self.state ~= "Attack" then
		return
	end
	releaseToken(self)
	self.state = "Recover"
	self.recoverUntil = now + self.deps.config.recoverTime
	self.attackReadyAt = self.attackStartedAt + self.deps.enemyType.attack.cooldown
end

--- The attack was cut short (stunned): give the token back and chase again.
function EnemyBrain.interrupt(self: Internal, now: number)
	if self.state ~= "Attack" then
		return
	end
	releaseToken(self)
	self.state = "Chase"
	self.attackReadyAt = self.attackStartedAt + self.deps.enemyType.attack.cooldown
	self.recoverUntil = now
end

--- Back to a fresh Idle (it died and is born again).
function EnemyBrain.reset(self: Internal)
	releaseToken(self)
	self.state = "Idle"
	self.targetId = nil
	self.noTargetSince = nil
	self.noPathSince = nil
	self.lastReview = 0
	self.attackReadyAt = 0
end

return EnemyBrain
