--!strict
--[[
	Who thinks and when (ADR-0005 §3, story inimigos-e-ia/002). Every enemy has a
	fixed turn (one of `thinkSlots`); a turn advances every `thinkInterval /
	thinkSlots`, so each enemy thinks every `thinkInterval` and each frame handles
	about 1/thinkSlots of the awake ones. An enemy with no player within `simRange`
	sleeps; at most `maxAwakeEnemies` are awake (the farthest sleep first; a boss is
	extra). One loop for all enemies: no `while` or `task.delay` per enemy.
]]

export type Handle = {
	--- Boss: awake on top of the limit.
	isBoss: boolean,
	position: (self: Handle) -> Vector3,
	wake: (self: Handle) -> (),
	sleep: (self: Handle) -> (),
	--- One decision. Must not yield.
	think: (self: Handle, now: number) -> (),
}

export type Config = {
	maxAwakeEnemies: number,
	thinkInterval: number,
	thinkSlots: number,
	maxTurnsPerFrame: number,
}

export type Deps = {
	config: Config,
	--- Studs: no player this close and the enemy sleeps.
	simRange: number,
	clock: () -> number,
}

export type EnemyScheduler = {
	register: (self: EnemyScheduler, enemy: Handle) -> (),
	unregister: (self: EnemyScheduler, enemy: Handle) -> (),
	step: (self: EnemyScheduler, dt: number, players: { Vector3 }) -> (),
	awakeCount: (self: EnemyScheduler) -> number,
	isAwake: (self: EnemyScheduler, enemy: Handle) -> boolean,
}

type Entry = { handle: Handle, slot: number, awake: boolean }

type Internal = EnemyScheduler & {
	deps: Deps,
	entries: { Entry },
	slotCounts: { number },
	currentSlot: number,
	elapsed: number,
}

local EnemyScheduler = {}
EnemyScheduler.__index = EnemyScheduler

local EPS = 1e-9

function EnemyScheduler.new(deps: Deps): EnemyScheduler
	local slotCounts: { number } = {}
	for slot = 1, deps.config.thinkSlots do
		slotCounts[slot] = 0
	end
	local self = setmetatable({
		deps = deps,
		entries = {},
		slotCounts = slotCounts,
		currentSlot = 0,
		elapsed = 0,
	}, EnemyScheduler)
	return (self :: any) :: EnemyScheduler
end

--- Gives the enemy the turn with the fewest enemies. It starts asleep.
function EnemyScheduler.register(self: Internal, enemy: Handle)
	for _, entry in self.entries do
		if entry.handle == enemy then
			return
		end
	end
	local best = 1
	for slot = 2, #self.slotCounts do
		if self.slotCounts[slot] < self.slotCounts[best] then
			best = slot
		end
	end
	self.slotCounts[best] += 1
	table.insert(self.entries, { handle = enemy, slot = best, awake = false })
end

--- Forgets the enemy (it died or was removed); an awake one is put to sleep.
function EnemyScheduler.unregister(self: Internal, enemy: Handle)
	for index, entry in self.entries do
		if entry.handle == enemy then
			self.slotCounts[entry.slot] -= 1
			table.remove(self.entries, index)
			return
		end
	end
end

local function nearest(position: Vector3, players: { Vector3 }): number
	local best = math.huge
	for _, player in players do
		best = math.min(best, (player - position).Magnitude)
	end
	return best
end

-- Decides who is awake: in range, the nearest `maxAwakeEnemies`, bosses on top.
local function updateAwake(self: Internal, players: { Vector3 })
	local candidates: { { entry: Entry, distance: number } } = {}
	for _, entry in self.entries do
		local distance = nearest(entry.handle:position(), players)
		if distance <= self.deps.simRange then
			table.insert(candidates, { entry = entry, distance = distance })
		end
	end
	table.sort(candidates, function(a, b)
		return a.distance < b.distance
	end)
	local shouldBeAwake: { [Entry]: boolean } = {}
	local awake = 0
	for _, candidate in candidates do
		if candidate.entry.handle.isBoss then
			shouldBeAwake[candidate.entry] = true
		elseif awake < self.deps.config.maxAwakeEnemies then
			shouldBeAwake[candidate.entry] = true
			awake += 1
		end
	end
	for _, entry in self.entries do
		local want = shouldBeAwake[entry] == true
		if want and not entry.awake then
			entry.awake = true
			entry.handle:wake()
		elseif not want and entry.awake then
			entry.awake = false
			entry.handle:sleep()
		end
	end
end

--- One frame: wakes and sleeps by distance, then runs the turns that are due.
--- `players` are the positions of the living players.
function EnemyScheduler.step(self: Internal, dt: number, players: { Vector3 })
	updateAwake(self, players)

	local config = self.deps.config
	local turnLength = config.thinkInterval / config.thinkSlots
	if dt == dt and dt > 0 then
		-- A backlog never grows past one full round.
		self.elapsed = math.min(self.elapsed + dt, config.thinkInterval)
	end
	local turns = 0
	while self.elapsed >= turnLength - EPS and turns < config.maxTurnsPerFrame do
		self.elapsed = math.max(self.elapsed - turnLength, 0)
		turns += 1
		self.currentSlot = self.currentSlot % config.thinkSlots + 1
		local now = self.deps.clock()
		for _, entry in table.clone(self.entries) do
			if entry.awake and entry.slot == self.currentSlot then
				entry.handle:think(now)
			end
		end
	end
end

--- How many enemies are awake.
function EnemyScheduler.awakeCount(self: Internal): number
	local count = 0
	for _, entry in self.entries do
		if entry.awake then
			count += 1
		end
	end
	return count
end

--- Is this enemy awake?
function EnemyScheduler.isAwake(self: Internal, enemy: Handle): boolean
	for _, entry in self.entries do
		if entry.handle == enemy then
			return entry.awake
		end
	end
	return false
end

return EnemyScheduler
