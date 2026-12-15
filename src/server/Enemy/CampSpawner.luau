--!strict
--[[
	Camps and respawn (GDD inimigos-e-ia rules 9-11, story inimigos-e-ia/006).
	Pure bookkeeping: `step` says which enemies should be born now; story 007
	creates them in the world and tells back when one dies (`markDead`, including a
	fall off the map, which is a death without reward).

	- Every slot of a camp is born at the first step. A dead slot is born again
	  after `enemyRespawn` seconds, but only when no player is within
	  `respawnClearRange` of its point.
	- More than `extraFightersFrom` players in combat within `aggroRange` of the
	  camp adds one extra enemy per extra player, up to `campMaxExtra`. Extras are
	  only born while the awake limit has room (`hasRoom`).
]]

export type Slot = {
	enemyType: string,
	position: Vector3,
}

export type Camp = {
	id: string,
	position: Vector3,
	slots: { Slot },
}

export type PlayerView = {
	position: Vector3,
	inCombat: boolean,
}

export type SpawnRequest = {
	campId: string,
	slotKey: string,
	enemyType: string,
	position: Vector3,
	isExtra: boolean,
}

export type Config = {
	enemyRespawn: number,
	respawnClearRange: number,
	campMaxExtra: number,
	aggroRange: number,
	extraFightersFrom: number,
	killY: number,
}

export type Deps = {
	camps: { Camp },
	config: Config,
	--- True when another enemy may wake (the awake limit is not full).
	hasRoom: () -> boolean,
}

export type CampSpawner = {
	--- Enemies to create now. A returned slot counts as alive until `markDead`.
	step: (self: CampSpawner, now: number, players: { PlayerView }) -> { SpawnRequest },
	--- The enemy of this slot died (or fell off the map) at `now`.
	markDead: (self: CampSpawner, slotKey: string, now: number) -> (),
	--- Whether a slot is alive.
	isAlive: (self: CampSpawner, slotKey: string) -> boolean,
	--- How many extra enemies the camp wants with these players.
	wantedExtras: (self: CampSpawner, campId: string, players: { PlayerView }) -> number,
}

type SlotState = {
	key: string,
	camp: Camp,
	enemyType: string,
	position: Vector3,
	isExtra: boolean,
	extraIndex: number,
	alive: boolean,
	diedAt: number?, -- nil: never born yet
}

type Internal = CampSpawner & {
	deps: Deps,
	slots: { SlotState },
	byKey: { [string]: SlotState },
	campById: { [string]: Camp },
}

local CampSpawner = {}
CampSpawner.__index = CampSpawner

local function flatDistance(a: Vector3, b: Vector3): number
	local d = a - b
	return Vector3.new(d.X, 0, d.Z).Magnitude
end

--- True when a position is below the kill height (fell off the map).
function CampSpawner.fellOff(position: Vector3, config: { killY: number }): boolean
	return position.Y < config.killY
end

--- Creates the spawner with every slot of every camp (and the extra slots).
function CampSpawner.new(deps: Deps): CampSpawner
	local self = {
		deps = deps,
		slots = {},
		byKey = {},
		campById = {},
	}
	for _, camp in deps.camps do
		self.campById[camp.id] = camp
		for index, slot in camp.slots do
			local key = camp.id .. "#" .. index
			local state: SlotState = {
				key = key,
				camp = camp,
				enemyType = slot.enemyType,
				position = slot.position,
				isExtra = false,
				extraIndex = 0,
				alive = false,
				diedAt = nil,
			}
			table.insert(self.slots, state)
			self.byKey[key] = state
		end
		local count = #camp.slots
		if count > 0 then
			for extra = 1, deps.config.campMaxExtra do
				local base = camp.slots[((extra - 1) % count) + 1]
				local key = camp.id .. "+" .. extra
				local state: SlotState = {
					key = key,
					camp = camp,
					enemyType = base.enemyType,
					position = base.position,
					isExtra = true,
					extraIndex = extra,
					alive = false,
					diedAt = nil,
				}
				table.insert(self.slots, state)
				self.byKey[key] = state
			end
		end
	end
	return setmetatable(self, CampSpawner) :: any
end

function CampSpawner.wantedExtras(self: Internal, campId: string, players: { PlayerView }): number
	local camp = self.campById[campId]
	if camp == nil then
		return 0
	end
	local fighters = 0
	for _, player in players do
		if player.inCombat and flatDistance(player.position, camp.position) <= self.deps.config.aggroRange then
			fighters += 1
		end
	end
	local extra = fighters - self.deps.config.extraFightersFrom
	return math.clamp(extra, 0, self.deps.config.campMaxExtra)
end

local function playerNear(players: { PlayerView }, position: Vector3, range: number): boolean
	for _, player in players do
		if flatDistance(player.position, position) < range then
			return true
		end
	end
	return false
end

function CampSpawner.step(self: Internal, now: number, players: { PlayerView }): { SpawnRequest }
	local config = self.deps.config
	local requests: { SpawnRequest } = {}
	local extrasWanted: { [string]: number } = {}
	for _, slot in self.slots do
		if slot.alive then
			continue
		end
		if slot.isExtra then
			local id = slot.camp.id
			local wanted = extrasWanted[id]
			if wanted == nil then
				wanted = self:wantedExtras(id, players)
				extrasWanted[id] = wanted
			end
			if slot.extraIndex > wanted or not self.deps.hasRoom() then
				continue
			end
		end
		local diedAt = slot.diedAt
		if diedAt ~= nil then
			if now - diedAt < config.enemyRespawn then
				continue
			end
			if playerNear(players, slot.position, config.respawnClearRange) then
				continue
			end
		end
		slot.alive = true
		table.insert(requests, {
			campId = slot.camp.id,
			slotKey = slot.key,
			enemyType = slot.enemyType,
			position = slot.position,
			isExtra = slot.isExtra,
		})
	end
	return requests
end

function CampSpawner.markDead(self: Internal, slotKey: string, now: number)
	local slot = self.byKey[slotKey]
	if slot == nil then
		return
	end
	slot.alive = false
	slot.diedAt = now
end

function CampSpawner.isAlive(self: Internal, slotKey: string): boolean
	local slot = self.byKey[slotKey]
	return slot ~= nil and slot.alive
end

return CampSpawner
