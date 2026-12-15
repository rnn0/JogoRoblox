--!strict
--[[
	Time control of the Guardião do Tempo (GDD habilidades-qer rule 9, story 006).
	- Freeze: the enemy stops completely; the damage it takes is stored and lands all at
	  once when time returns; then it is immune to freezing for `freezeImmunity`.
	- Bosses never freeze: they are slowed by `bossSlowFactor` for the same time.
	- Slow: a share of speed is lost for walking and for the warning to fill.
	- A second freeze neither stacks nor renews; if the caster dies, time returns at once.
	Pure: the world reacts through `onScale` (speed of body and warning) and `onRelease`.
]]

export type Config = {
	freezeImmunity: number,
	bossSlowFactor: number,
}

export type Deps = {
	config: Config,
	--- The enemy's speed changed: 0 stopped, 1 normal, 0.6 a 40% slow.
	onScale: (id: number, factor: number, now: number) -> (),
	--- Time returned for a frozen enemy: apply `stored` damage at once.
	onRelease: (id: number, stored: number, owner: number?, now: number) -> (),
}

export type Result = "frozen" | "slowed" | "already" | "immune"

export type TimeControl = {
	freeze: (self: TimeControl, id: number, now: number, duration: number, owner: number?, isBoss: boolean) -> Result,
	slow: (self: TimeControl, id: number, now: number, duration: number, factor: number) -> (),
	--- Damage to a frozen enemy: stored, returns true. False when it is not frozen.
	store: (self: TimeControl, id: number, amount: number, now: number) -> boolean,
	isFrozen: (self: TimeControl, id: number, now: number) -> boolean,
	step: (self: TimeControl, now: number) -> (),
	--- The caster died or left: everything they froze returns now.
	ownerGone: (self: TimeControl, owner: number, now: number) -> (),
	forget: (self: TimeControl, id: number) -> (),
}

type Entry = {
	frozenUntil: number,
	owner: number?,
	stored: number,
	immuneUntil: number,
	slowUntil: number,
	slowFactor: number,
}

type Internal = TimeControl & { deps: Deps, entries: { [number]: Entry } }

local TimeControl = {}
TimeControl.__index = TimeControl

function TimeControl.new(deps: Deps): TimeControl
	return (setmetatable({ deps = deps, entries = {} }, TimeControl) :: any) :: TimeControl
end

local function entryOf(self: Internal, id: number): Entry
	local entry = self.entries[id]
	if entry == nil then
		entry = { frozenUntil = 0, owner = nil, stored = 0, immuneUntil = 0, slowUntil = 0, slowFactor = 1 }
		self.entries[id] = entry
	end
	return entry
end

local function scaleOf(entry: Entry, now: number): number
	if entry.frozenUntil > now then
		return 0
	end
	if entry.slowUntil > now then
		return entry.slowFactor
	end
	return 1
end

local function release(self: Internal, id: number, entry: Entry, now: number)
	local stored, owner = entry.stored, entry.owner
	entry.frozenUntil = 0
	entry.stored = 0
	entry.owner = nil
	entry.immuneUntil = now + self.deps.config.freezeImmunity
	self.deps.onScale(id, scaleOf(entry, now), now)
	if stored > 0 then
		self.deps.onRelease(id, stored, owner, now)
	end
end

function TimeControl.slow(self: Internal, id: number, now: number, duration: number, factor: number)
	local entry = entryOf(self, id)
	if entry.slowUntil > now and entry.slowFactor < factor then
		return -- a stronger slow is running
	end
	entry.slowUntil = now + duration
	entry.slowFactor = factor
	self.deps.onScale(id, scaleOf(entry, now), now)
end

function TimeControl.freeze(
	self: Internal,
	id: number,
	now: number,
	duration: number,
	owner: number?,
	isBoss: boolean
): Result
	if isBoss then
		TimeControl.slow(self, id, now, duration, self.deps.config.bossSlowFactor)
		return "slowed"
	end
	local entry = entryOf(self, id)
	if entry.frozenUntil > now then
		return "already"
	end
	if entry.immuneUntil > now then
		return "immune"
	end
	entry.frozenUntil = now + duration
	entry.owner = owner
	entry.stored = 0
	self.deps.onScale(id, 0, now)
	return "frozen"
end

function TimeControl.store(self: Internal, id: number, amount: number, now: number): boolean
	local entry = self.entries[id]
	if entry == nil or entry.frozenUntil <= now then
		return false
	end
	entry.stored += amount
	return true
end

function TimeControl.isFrozen(self: Internal, id: number, now: number): boolean
	local entry = self.entries[id]
	return entry ~= nil and entry.frozenUntil > now
end

function TimeControl.step(self: Internal, now: number)
	for id, entry in table.clone(self.entries) do
		if entry.frozenUntil > 0 and now >= entry.frozenUntil then
			release(self, id, entry, now)
		end
		if entry.slowUntil > 0 and now >= entry.slowUntil then
			entry.slowUntil = 0
			entry.slowFactor = 1
			self.deps.onScale(id, scaleOf(entry, now), now)
		end
	end
end

function TimeControl.ownerGone(self: Internal, owner: number, now: number)
	for id, entry in table.clone(self.entries) do
		if entry.owner == owner and entry.frozenUntil > now then
			release(self, id, entry, now)
		end
	end
end

function TimeControl.forget(self: Internal, id: number)
	self.entries[id] = nil
end

return TimeControl
