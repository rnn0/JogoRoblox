--!strict
--[[
	The enemies of the world (story inimigos-e-ia/007): builds them from the camps
	(CampSpawner), wakes and thinks them (EnemyScheduler), runs their warnings and the
	hits of the defenders (Telegraph + DefenderQueue), and handles their death
	(KillInfo, removal after 1 s, respawn) and falling off the map.

	Everything that touches the Roblox world is injected (`createBody`, `players`,
	`lineOfSight`...), so the rules run in the specs with fake bodies.
	Enemy ids are negative so they never meet a player's UserId.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))
local EnemyStats = require(Shared:WaitForChild("Enemy"):WaitForChild("EnemyStats"))
local HitShapes = require(Shared:WaitForChild("HitShapes"))
local CombatTypes = require(Shared:WaitForChild("Types"):WaitForChild("Combat"))
local CampSpawner = require(script.Parent:WaitForChild("CampSpawner"))
local EnemyBrain = require(script.Parent:WaitForChild("EnemyBrain"))
local EnemyHandle = require(script.Parent:WaitForChild("EnemyHandle"))
local EnemyScheduler = require(script.Parent:WaitForChild("EnemyScheduler"))
local AttackTokens = require(script.Parent:WaitForChild("AttackTokens"))
local Combat = script.Parent.Parent:WaitForChild("Combat")
local DefenderQueue = require(Combat:WaitForChild("DefenderQueue"))
local PositionHistory = require(Combat:WaitForChild("PositionHistory"))
local Telegraph = require(Combat:WaitForChild("Telegraph"))

--- What the world needs to know about a player each turn.
export type PlayerView = {
	id: number,
	position: Vector3,
	alive: boolean,
	inCombat: boolean,
}

export type BodyBundle = {
	body: EnemyHandle.Body,
	--- Bound to the entity (HP and state mirrors); nil in the specs.
	model: Instance?,
	--- Removes the body from the world.
	destroy: () -> (),
}

export type Deps = {
	config: any, -- Config/Enemy
	perf: any, -- server/Config/EnemyPerf
	lag: any, -- Config/LagComp
	camps: { CampSpawner.Camp },
	clock: () -> number,
	health: any,
	combatState: any,
	damage: { apply: (self: any, hit: CombatTypes.DamageHit) -> CombatTypes.DamageOutcome },
	creditLedger: any,
	events: any,
	tokens: AttackTokens.AttackTokens?,
	players: () -> { PlayerView },
	lineOfSight: (from: Vector3, to: Vector3) -> boolean,
	createBody: (request: CampSpawner.SpawnRequest, id: number, enemyType: EnemyTypes.EnemyType) -> BodyBundle,
	--- The model of an entity changed (nil: it is gone).
	bindModel: (id: number, model: Instance?) -> (),
	--- Writes the attributes the client reads for the warning.
	writeAttributes: (id: number, attributes: { { name: string, value: any } }) -> (),
	grace: (playerId: number) -> number,
	dodgeTime: (playerId: number) -> number?,
	perfectDodge: (playerId: number) -> (),
	--- A counter-attack of the player swallows the strike (true = annulled).
	counter: ((enemy: number, playerId: number, strikeTime: number) -> boolean)?,
	--- Size of a player's body for the hit tests.
	playerSize: Vector3,
	areaScale: number,
}

export type EnemyWorld = {
	step: (self: EnemyWorld, dt: number) -> (),
	--- Number of enemies in the world (alive).
	count: (self: EnemyWorld) -> number,
	handle: (self: EnemyWorld, id: number) -> EnemyHandle.EnemyHandle?,
	--- Position history of an enemy, for the rewind of the player's hits.
	history: (self: EnemyWorld, id: number) -> PositionHistory.PositionHistory?,
	--- The ids of the living enemies (the candidates of a player's strike).
	ids: (self: EnemyWorld) -> { number },
	--- Where an enemy is right now and how big (nil: unknown id).
	current: (self: EnemyWorld, id: number) -> (CFrame?, Vector3?),
	--- A player's hit landed on an enemy: cancels its warning and shoves it (see EnemyHandle.onHit).
	onHit: (self: EnemyWorld, id: number, reaction: string, hitTime: number, aimDir: Vector3) -> (),
	--- `Damage.onKilled` goes here for ids below 0.
	onKilled: (self: EnemyWorld, id: number, attacker: number?) -> (),
	--- All histories by id (the HitQuery reads this table).
	histories: { [number]: PositionHistory.PositionHistory },
	scheduler: EnemyScheduler.EnemyScheduler,
	telegraph: Telegraph.Telegraph,
	defenderQueue: DefenderQueue.DefenderQueue,
	tokens: AttackTokens.AttackTokens,
}

type Dying = { id: number, removeAt: number, bundle: BodyBundle }

type Internal = EnemyWorld & {
	deps: Deps,
	spawner: CampSpawner.CampSpawner,
	handles: { [number]: EnemyHandle.EnemyHandle },
	bundles: { [number]: BodyBundle },
	members: { [string]: { [number]: true } },
	dying: { Dying },
	nextId: number,
	lastRecord: number,
}

local DEAD_LINGER = 1 -- seconds the body stays after death
local MODE_FIGHTING: { [string]: boolean } = { Alert = true, Chase = true, Attack = true, Recover = true }

local EnemyWorld = {}
EnemyWorld.__index = EnemyWorld

local function playerCFrame(position: Vector3): CFrame
	return CFrame.new(position)
end

local function findPlayer(self: Internal, id: number): PlayerView?
	for _, player in self.deps.players() do
		if player.id == id then
			return player
		end
	end
	return nil
end

-- Does the strike of `enemy` touch a player standing at `position`?
local function touches(self: Internal, enemy: number, position: Vector3): boolean
	local handle = self.handles[enemy]
	local strike = if handle then handle:strike() else nil
	if strike == nil then
		return false
	end
	local lag = self.deps.lag
	if
		not HitShapes.overlaps(
			strike.shape,
			strike.origin,
			strike.aimDir,
			playerCFrame(position),
			self.deps.playerSize,
			lag.hitTolerance,
			lag.lineHeight
		)
	then
		return false
	end
	return (not lag.requireLineOfSight) or self.deps.lineOfSight(strike.origin, position)
end

local function perceive(self: Internal, id: number, position: Vector3, _now: number): EnemyHandle.Perception
	local infos: { EnemyBrain.PlayerInfo } = {}
	for _, player in self.deps.players() do
		table.insert(infos, {
			id = player.id,
			position = player.position,
			alive = player.alive,
			visible = player.alive and self.deps.lineOfSight(position, player.position),
			damageDealt10s = 0,
			pathBlocked = false,
		})
	end
	local handle = self.handles[id]
	local alerted = false
	if handle ~= nil then
		local members = self.members[handle.campId]
		if members ~= nil then
			for otherId in members do
				local other = self.handles[otherId]
				if otherId ~= id and other ~= nil and MODE_FIGHTING[other:mode()] then
					alerted = true
					break
				end
			end
		end
	end
	return {
		players = infos,
		campAlerted = alerted,
		stunned = self.deps.combatState:get(id) == "Stunned",
	}
end

local function spawn(self: Internal, request: CampSpawner.SpawnRequest, now: number)
	local deps = self.deps
	local enemyType = EnemyTypes[request.enemyType]
	if enemyType == nil then
		warn(`[Inimigos] tipo desconhecido "{request.enemyType}" no acampamento {request.campId}`)
		self.spawner:markDead(request.slotKey, now)
		return
	end
	local id = self.nextId
	self.nextId -= 1
	local stats = EnemyStats.scaled(enemyType, deps.areaScale)
	deps.health:register(id, stats.hp, false)
	deps.combatState:register(id)
	deps.combatState:setEffect(id, "spawnProtect", now + deps.config.respawnBirthGuard)
	local bundle = deps.createBody(request, id, enemyType)
	deps.bindModel(id, bundle.model)

	local brain = EnemyBrain.new({ id = id, enemyType = enemyType, config = deps.config, tokens = self.tokens })
	local handle = EnemyHandle.new({
		id = id,
		slotKey = request.slotKey,
		campId = request.campId,
		campPoint = request.position,
		enemyType = enemyType,
		brain = brain :: any,
		body = bundle.body,
		telegraph = self.telegraph,
		config = deps.config,
		lineHeight = deps.lag.lineHeight,
		perceive = function(enemyId, position, at)
			return perceive(self, enemyId, position, at)
		end,
		onReturnStart = function(enemyId)
			deps.combatState:setState(enemyId, "Returning")
		end,
		onArrive = function(enemyId)
			deps.combatState:setState(enemyId, "Free")
			local _, maxHp = deps.health:get(enemyId)
			deps.health:heal(enemyId, maxHp)
			deps.creditLedger:reset(enemyId)
		end,
	})
	self.handles[id] = handle
	self.bundles[id] = bundle
	local members = self.members[request.campId]
	if members == nil then
		members = {}
		self.members[request.campId] = members
	end
	members[id] = true
	self.histories[id] = PositionHistory.new(math.ceil(deps.lag.historyHz * deps.lag.historySeconds) + 2)
	self.scheduler:register(handle)
end

-- Takes the enemy out of every system. The body is removed by `removeBody` later.
local function retire(self: Internal, id: number, now: number, lingers: boolean)
	local handle = self.handles[id]
	if handle == nil then
		return
	end
	handle:cleanup()
	self.scheduler:unregister(handle)
	self.spawner:markDead(handle.slotKey, now)
	self.handles[id] = nil
	self.histories[id] = nil
	local members = self.members[handle.campId]
	if members ~= nil then
		members[id] = nil
	end
	local bundle = self.bundles[id]
	self.bundles[id] = nil
	if bundle ~= nil then
		table.insert(self.dying, { id = id, removeAt = if lingers then now + DEAD_LINGER else now, bundle = bundle })
	end
end

function EnemyWorld.new(deps: Deps): EnemyWorld
	local tokens = deps.tokens or AttackTokens.new({ config = deps.config })
	local self: any = {
		deps = deps,
		handles = {},
		bundles = {},
		members = {},
		histories = {},
		dying = {},
		nextId = -1,
		lastRecord = -math.huge,
		tokens = tokens,
	}
	setmetatable(self, EnemyWorld)

	self.scheduler = EnemyScheduler.new({
		config = deps.perf,
		simRange = deps.config.simRange,
		clock = deps.clock,
	})
	self.spawner = CampSpawner.new({
		camps = deps.camps,
		config = deps.config,
		hasRoom = function(): boolean
			return self.scheduler:awakeCount() < deps.perf.maxAwakeEnemies
		end,
	})
	self.defenderQueue = nil
	self.telegraph = Telegraph.new({
		write = deps.writeAttributes,
		reschedule = function(enemy: number, endsAt: number?)
			if endsAt == nil then
				self.defenderQueue:cancelEnd(enemy)
			else
				self.defenderQueue:scheduleEnd(enemy, endsAt)
			end
		end,
	})
	self.defenderQueue = DefenderQueue.new({
		config = deps.lag,
		victims = function(enemy: number, _strikeTime: number): { number }
			local list: { number } = {}
			for _, player in deps.players() do
				if touches(self, enemy, player.position) then
					table.insert(list, player.id)
				end
			end
			return list
		end,
		grace = deps.grace,
		dodgeTime = deps.dodgeTime,
		inArea = function(enemy: number, playerId: number, _at: number): boolean
			local player = findPlayer(self, playerId)
			return player ~= nil and player.alive and touches(self, enemy, player.position)
		end,
		hit = function(enemy: number, playerId: number, strikeTime: number)
			local handle = self.handles[enemy]
			local strike = if handle then handle:strike() else nil
			if strike == nil then
				return
			end
			deps.damage:apply({
				attacker = enemy,
				target = playerId,
				abilityId = nil,
				baseAmount = strike.damage,
				reaction = strike.reaction,
				hitTime = strikeTime,
				fromPlayer = false,
			})
		end,
		counter = deps.counter,
		perfectDodge = deps.perfectDodge,
	})
	return self :: EnemyWorld
end

function EnemyWorld.count(self: Internal): number
	local n = 0
	for _ in self.handles do
		n += 1
	end
	return n
end

function EnemyWorld.handle(self: Internal, id: number): EnemyHandle.EnemyHandle?
	return self.handles[id]
end

function EnemyWorld.history(self: Internal, id: number): PositionHistory.PositionHistory?
	return self.histories[id]
end

function EnemyWorld.ids(self: Internal): { number }
	local list: { number } = {}
	for id in self.handles do
		table.insert(list, id)
	end
	return list
end

function EnemyWorld.current(self: Internal, id: number): (CFrame?, Vector3?)
	local handle = self.handles[id]
	if handle == nil then
		return nil, nil
	end
	return handle:bodyCFrame()
end

function EnemyWorld.onHit(self: Internal, id: number, reaction: string, hitTime: number, aimDir: Vector3)
	local handle = self.handles[id]
	if handle ~= nil then
		handle:onHit(reaction, hitTime, aimDir)
	end
end

function EnemyWorld.onKilled(self: Internal, id: number, _attacker: number?)
	local handle = self.handles[id]
	if handle == nil then
		return
	end
	local deps = self.deps
	local now = deps.clock()
	local _, maxHp = deps.health:get(id)
	local present: { number } = {}
	for _, player in deps.players() do
		table.insert(present, player.id)
	end
	local killer = deps.creditLedger:lastAttacker(id)
	local kind = "enemy"
	deps.events.Killed:Fire({
		targetId = id,
		kind = kind,
		killerUserId = killer,
		creditUserIds = deps.creditLedger:creditList(id, maxHp, present),
		position = handle:position(),
		at = now,
	})
	deps.creditLedger:reset(id)
	retire(self, id, now, true)
end

function EnemyWorld.step(self: Internal, dt: number)
	local deps = self.deps
	local now = deps.clock()
	local players = deps.players()

	-- Births (and respawns).
	local views: { CampSpawner.PlayerView } = {}
	local positions: { Vector3 } = {}
	for _, player in players do
		if player.alive then
			table.insert(views, { position = player.position, inCombat = player.inCombat })
			table.insert(positions, player.position)
		end
	end
	for _, request in self.spawner:step(now, views) do
		spawn(self, request, now)
	end

	-- Hits of the defenders first (so a strike is judged before its enemy moves on).
	self.defenderQueue:step(now)

	-- Falling off the map: dies with no reward.
	for id, handle in table.clone(self.handles) do
		if CampSpawner.fellOff(handle:position(), deps.config) then
			deps.health:subtract(id, math.huge)
			deps.combatState:setState(id, "Dead")
			retire(self, id, now, false)
		end
	end

	self.scheduler:step(dt, positions)

	-- Position history of the awake enemies at historyHz.
	if now - self.lastRecord >= 1 / deps.lag.historyHz - 1e-4 then
		self.lastRecord = now
		for id, handle in self.handles do
			if self.scheduler:isAwake(handle) then
				local cframe, size = handle:bodyCFrame()
				local history = self.histories[id]
				if history ~= nil then
					history:record(now, cframe, size)
				end
			end
		end
	end

	-- Bodies that stayed after death go away.
	for index = #self.dying, 1, -1 do
		local item = self.dying[index]
		if now >= item.removeAt then
			table.remove(self.dying, index)
			deps.bindModel(item.id, nil)
			deps.health:remove(item.id)
			deps.combatState:remove(item.id)
			item.bundle.destroy()
		end
	end
end

return EnemyWorld
