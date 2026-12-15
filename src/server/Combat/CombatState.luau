--!strict
--[[
	CombatState (ADR-0007 §2): the server's record of each combat entity's state
	(Free, Attacking, Preparing, Dodging, Stunned, Menu, Dead for players; enemy
	states come with their own stories), stun end, last damage taken and dealt, and
	timed effects (iframes, shield, counter, spawnProtect, frozen, slow).

	The server decides with it; the client only gets the `CombatState` and
	`StunEndsAt` attributes through the injected `attrWriter`. The RemoteGate asks
	`isAlive` and `isStunned`. Pure: clock and writer are injected.
]]

export type EntityId = number
export type Effect = "iframes" | "shield" | "counter" | "spawnProtect" | "frozen" | "slow"

export type Config = {
	inCombatWindow: number,
}

export type Deps = {
	config: Config,
	--- Server time (`workspace:GetServerTimeNow()`).
	clock: () -> number,
	--- Writes the `CombatState` and `StunEndsAt` attributes of the entity's model.
	attrWriter: (id: EntityId, state: string, stunEndsAt: number) -> (),
}

export type CombatState = {
	register: (self: CombatState, id: EntityId) -> (),
	remove: (self: CombatState, id: EntityId) -> (),
	get: (self: CombatState, id: EntityId) -> string,
	setState: (self: CombatState, id: EntityId, state: string) -> (),
	isAlive: (self: CombatState, player: Player) -> boolean,
	isStunned: (self: CombatState, player: Player) -> boolean,
	inCombat: (self: CombatState, id: EntityId) -> boolean,
	noteDamage: (self: CombatState, target: EntityId, attacker: EntityId?, now: number) -> (),
	applyStun: (self: CombatState, id: EntityId, seconds: number) -> (),
	setEffect: (self: CombatState, id: EntityId, effect: Effect, untilTime: number, value: number?) -> (),
	effect: (self: CombatState, id: EntityId, effect: Effect) -> (boolean, number?),
	step: (self: CombatState, now: number) -> (),
}

type TimedEffect = { untilTime: number, value: number? }

type Entry = {
	state: string,
	stunEndsAt: number,
	lastDamageTakenAt: number?,
	lastDamageDealtAt: number?,
	effects: { [Effect]: TimedEffect },
}

type Internal = CombatState & {
	deps: Deps,
	entries: { [EntityId]: Entry },
}

local CombatState = {}
CombatState.__index = CombatState

function CombatState.new(deps: Deps): CombatState
	local self = setmetatable({ deps = deps, entries = {} }, CombatState)
	return (self :: any) :: CombatState
end

local function write(self: Internal, id: EntityId, entry: Entry)
	self.deps.attrWriter(id, entry.state, entry.stunEndsAt)
end

-- A stun that has run out goes back to Free (and the attribute follows).
local function expire(self: Internal, id: EntityId, entry: Entry, now: number)
	if entry.state == "Stunned" and now >= entry.stunEndsAt then
		entry.state = "Free"
		write(self, id, entry)
	end
end

--- Starts tracking an entity, Free.
function CombatState.register(self: Internal, id: EntityId)
	local entry = { state = "Free", stunEndsAt = 0, effects = {} }
	self.entries[id] = entry
	write(self, id, entry)
end

--- Stops tracking an entity.
function CombatState.remove(self: Internal, id: EntityId)
	self.entries[id] = nil
end

--- The current state; "Free" for an entity that is not tracked.
function CombatState.get(self: Internal, id: EntityId): string
	local entry = self.entries[id]
	if entry == nil then
		return "Free"
	end
	expire(self, id, entry, self.deps.clock())
	return entry.state
end

--- Sets a state (Dead on death, Free on respawn, Attacking, ...). Setting a state
--- other than Stunned ends the stun.
function CombatState.setState(self: Internal, id: EntityId, state: string)
	local entry = self.entries[id]
	if entry == nil then
		return
	end
	entry.state = state
	if state ~= "Stunned" then
		entry.stunEndsAt = 0
	end
	write(self, id, entry)
end

--- Whether the player's character is not Dead (ADR-0003 `isAlive`). A player with
--- no tracked character counts as alive.
function CombatState.isAlive(self: Internal, player: Player): boolean
	return CombatState.get(self, player.UserId) ~= "Dead"
end

--- Whether the player is Stunned right now.
function CombatState.isStunned(self: Internal, player: Player): boolean
	return CombatState.get(self, player.UserId) == "Stunned"
end

--- "In combat" (HUD rule 6, Roll rule 3): damage taken or dealt less than
--- inCombatWindow s ago. Exactly inCombatWindow s later it is no longer in combat.
function CombatState.inCombat(self: Internal, id: EntityId): boolean
	local entry = self.entries[id]
	if entry == nil then
		return false
	end
	local last = math.max(entry.lastDamageTakenAt or -math.huge, entry.lastDamageDealtAt or -math.huge)
	return self.deps.clock() - last < self.deps.config.inCombatWindow
end

--- Records a hit: the target took damage and the attacker (if tracked) dealt it.
function CombatState.noteDamage(self: Internal, target: EntityId, attacker: EntityId?, now: number)
	local targetEntry = self.entries[target]
	if targetEntry ~= nil then
		targetEntry.lastDamageTakenAt = now
	end
	if attacker ~= nil then
		local attackerEntry = self.entries[attacker]
		if attackerEntry ~= nil then
			attackerEntry.lastDamageDealtAt = now
		end
	end
end

--- Stuns for `seconds` from now. Stuns never add up: the one that ends last wins,
--- so a shorter stun never cuts a longer one. A Dead entity is not stunned.
function CombatState.applyStun(self: Internal, id: EntityId, seconds: number)
	local entry = self.entries[id]
	if entry == nil or entry.state == "Dead" or not (seconds > 0) then
		return
	end
	local now = self.deps.clock()
	expire(self, id, entry, now)
	local endsAt = now + seconds
	if entry.state == "Stunned" and entry.stunEndsAt >= endsAt then
		return
	end
	entry.state = "Stunned"
	entry.stunEndsAt = endsAt
	write(self, id, entry)
end

--- Starts or replaces a timed effect (value: shield reduction, slow factor...).
function CombatState.setEffect(self: Internal, id: EntityId, effect: Effect, untilTime: number, value: number?)
	local entry = self.entries[id]
	if entry == nil then
		return
	end
	entry.effects[effect] = { untilTime = untilTime, value = value }
end

--- Whether an effect is active now, and its value.
function CombatState.effect(self: Internal, id: EntityId, effect: Effect): (boolean, number?)
	local entry = self.entries[id]
	local timed = if entry then entry.effects[effect] else nil
	if timed == nil or self.deps.clock() >= timed.untilTime then
		return false, nil
	end
	return true, timed.value
end

--- One pass from the server loop: stuns that ran out go back to Free, so the
--- client's attribute follows even when nobody asks.
function CombatState.step(self: Internal, now: number)
	for id, entry in self.entries do
		expire(self, id, entry, now)
	end
end

return CombatState
