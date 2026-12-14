--!strict
--[[
	Health (ADR-0007 §1): the only module that changes HP. Keeps hp and maxHp of
	every combat entity by EntityId (a player's UserId or an enemy id). Every change
	goes to the injected `mirror`, which writes the Hp/MaxHp attributes and the
	Humanoid for the screen; nothing is ever read back from the Humanoid.

	Only `Damage.apply` (story combate/005) calls `subtract`. Regeneration runs in one
	pass for every entity from the server's single Heartbeat loop (`stepRegen`).
	Pure: clock, config and mirror are injected, so tests need no running game.
]]

export type EntityId = number

export type Config = {
	baseHp: number,
	hpPerLevel: number,
	regenDelay: number,
	regenRate: number,
}

export type Deps = {
	config: Config,
	--- Server time (`workspace:GetServerTimeNow()`), used to stamp damage.
	clock: () -> number,
	--- Called when the shown values change: hp rounded up to a whole number (0 only
	--- when dead) and maxHp. Regeneration moves hp a little every frame; the
	--- screen, and the network, only see whole-number steps.
	mirror: (id: EntityId, hp: number, maxHp: number) -> (),
}

export type Health = {
	register: (self: Health, id: EntityId, maxHp: number, regenerates: boolean?) -> (),
	remove: (self: Health, id: EntityId) -> (),
	get: (self: Health, id: EntityId) -> (number, number),
	setMax: (self: Health, id: EntityId, maxHp: number, refill: boolean) -> (),
	subtract: (self: Health, id: EntityId, amount: number) -> number,
	heal: (self: Health, id: EntityId, amount: number) -> (),
	stepRegen: (self: Health, now: number) -> (),
}

type Entry = {
	hp: number,
	maxHp: number,
	regenerates: boolean,
	lastDamageAt: number?,
	shownHp: number?,
	shownMaxHp: number?,
}

type Internal = Health & {
	deps: Deps,
	entries: { [EntityId]: Entry },
	lastRegenAt: number?,
}

local Health = {}
Health.__index = Health

--- Player max HP for a level (GDD combate formula 1).
function Health.maxHpForLevel(level: number, config: Config): number
	return config.baseHp + config.hpPerLevel * (level - 1)
end

--- Writes HP to a model for the screen (ADR-0007 §1): the Hp/MaxHp attributes,
--- then Humanoid.MaxHealth before Health (Health is capped by MaxHealth). The
--- Humanoid never shows less than 1, so it does not die while a respawn is pending.
function Health.writeMirror(model: Model, humanoid: Humanoid?, hp: number, maxHp: number)
	model:SetAttribute("MaxHp", maxHp)
	model:SetAttribute("Hp", hp)
	if humanoid ~= nil then
		humanoid.MaxHealth = maxHp
		humanoid.Health = if hp > 0 then hp else 1
	end
end

function Health.new(deps: Deps): Health
	local self = setmetatable({
		deps = deps,
		entries = {},
		lastRegenAt = nil,
	}, Health)
	return (self :: any) :: Health
end

local function changed(self: Internal, id: EntityId, entry: Entry)
	local shown = math.ceil(entry.hp)
	if shown == entry.shownHp and entry.maxHp == entry.shownMaxHp then
		return
	end
	entry.shownHp = shown
	entry.shownMaxHp = entry.maxHp
	self.deps.mirror(id, shown, entry.maxHp)
end

--- Starts tracking an entity at full HP. `regenerates` (players) turns on the
--- out-of-combat regeneration; enemies leave it off.
function Health.register(self: Internal, id: EntityId, maxHp: number, regenerates: boolean?)
	local entry = { hp = maxHp, maxHp = maxHp, regenerates = regenerates == true, lastDamageAt = nil }
	self.entries[id] = entry
	changed(self, id, entry)
end

--- Stops tracking an entity (player left, enemy despawned).
function Health.remove(self: Internal, id: EntityId)
	self.entries[id] = nil
end

--- hp, maxHp of an entity; 0, 0 if it is not registered.
function Health.get(self: Internal, id: EntityId): (number, number)
	local entry = self.entries[id]
	if entry == nil then
		return 0, 0
	end
	return entry.hp, entry.maxHp
end

--- Changes max HP (level change). `refill` fills HP (leveling up, GDD nível rule 2);
--- otherwise HP stays, capped at the new max.
function Health.setMax(self: Internal, id: EntityId, maxHp: number, refill: boolean)
	local entry = self.entries[id]
	if entry == nil then
		return
	end
	entry.maxHp = maxHp
	entry.hp = if refill then maxHp else math.min(entry.hp, maxHp)
	changed(self, id, entry)
end

--- Takes HP away and returns what is left. Only `Damage.apply` calls this.
--- Stamps the damage time, which restarts the regeneration wait.
function Health.subtract(self: Internal, id: EntityId, amount: number): number
	local entry = self.entries[id]
	if entry == nil then
		return 0
	end
	if amount ~= amount then -- NaN would ruin hp for good
		return entry.hp
	end
	entry.hp = math.max(entry.hp - math.max(amount, 0), 0)
	entry.lastDamageAt = self.deps.clock()
	changed(self, id, entry)
	return entry.hp
end

--- Heals up to max HP (NaN and amounts ≤ 0 are ignored). A dead entity (hp 0) is not healed: respawning refills it.
function Health.heal(self: Internal, id: EntityId, amount: number)
	local entry = self.entries[id]
	if entry == nil or entry.hp <= 0 or entry.hp >= entry.maxHp or not (amount > 0) then
		return
	end
	entry.hp = math.min(entry.hp + amount, entry.maxHp)
	changed(self, id, entry)
end

--- One pass for every entity (GDD combate rule 13): an entity that regenerates and
--- has taken no damage for regenDelay s heals regenRate × maxHp per second since
--- the last pass. The first pass only starts the clock.
function Health.stepRegen(self: Internal, now: number)
	local last = self.lastRegenAt
	self.lastRegenAt = now
	if last == nil or now <= last then
		return
	end
	local elapsed = now - last
	local config = self.deps.config
	for id, entry in self.entries do
		if entry.regenerates and entry.hp > 0 and entry.hp < entry.maxHp then
			local damagedAt = entry.lastDamageAt
			if damagedAt == nil or now - damagedAt >= config.regenDelay then
				Health.heal(self, id, config.regenRate * entry.maxHp * elapsed)
			end
		end
	end
end

return Health
