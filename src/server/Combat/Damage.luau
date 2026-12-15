--!strict
--[[
	Damage.apply (ADR-0007 §3): the only way to take HP away. Fixed order:
	1 dead/protected → 2 dodge/counter → 3 crit → 4 shield → 5 frozen →
	6 posture → 7 HP → 8 credit → 9 reaction → 10 death.
	Fx and Result are sent by the caller afterwards, with the final outcome.

	Pure: Health, CombatState, the credit book, the random source and the safe-zone
	check are injected. All random draws use the injected `rng` (never math.random).
]]

local Combat =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("Combat"))

export type DamageHit = Combat.DamageHit
export type DamageOutcome = Combat.DamageOutcome
export type EntityId = Combat.EntityId

export type Config = {
	critChance: number,
	critMult: number,
	hitstunLight: number,
	hitstunHeavy: number,
	stunPlayerHeavy: number,
}

export type Deps = {
	config: Config,
	health: {
		get: (self: any, id: EntityId) -> (number, number),
		subtract: (self: any, id: EntityId, amount: number) -> number,
	},
	state: {
		get: (self: any, id: EntityId) -> string,
		setState: (self: any, id: EntityId, state: string) -> (),
		effect: (self: any, id: EntityId, effect: any) -> (boolean, number?),
		noteDamage: (self: any, target: EntityId, attacker: EntityId?, now: number) -> (),
		applyStun: (self: any, id: EntityId, seconds: number) -> (),
	},
	--- Adds `amount` to the credit book of `target` for `attacker` (story combate/006).
	credit: { add: (self: any, target: EntityId, attacker: number, amount: number) -> () },
	--- Random number in [0, 1): the server's `Random`, a fixed seed in specs.
	rng: () -> number,
	--- True while `target` must not be hurt (the safe plaza, Área 1 story 003).
	isProtected: ((target: EntityId) -> boolean)?,
	--- Frozen enemy (Habilidades): store the damage and return true to stop here.
	onFrozen: ((target: EntityId, amount: number) -> boolean)?,
	--- Boss posture (story combate/009).
	onPosture: ((target: EntityId, amount: number) -> ())?,
	--- Called once when the hit takes the target to 0 HP (story combate/006 signals).
	onKilled: ((target: EntityId, attacker: EntityId?) -> ())?,
}

export type Damage = {
	apply: (self: Damage, hit: DamageHit) -> DamageOutcome,
}

type Internal = Damage & { deps: Deps }

local Damage = {}
Damage.__index = Damage

function Damage.new(deps: Deps): Damage
	local self = setmetatable({ deps = deps }, Damage)
	return (self :: any) :: Damage
end

local function blocked(reason: Combat.Blocked): DamageOutcome
	return { applied = 0, isCrit = false, blocked = reason, killed = false }
end

-- Rounds half up; Luau has no math.round.
local function round(x: number): number
	return math.floor(x + 0.5)
end

--- Applies one hit and answers what happened. Hits on a dead, protected or
--- dodging target do nothing; a dead target also stops the rest of a multi-hit move.
function Damage.apply(self: Internal, hit: DamageHit): DamageOutcome
	local deps = self.deps
	local target = hit.target

	-- 1. Dead, returning to camp, spawn protection or a safe zone: nothing.
	local state = deps.state:get(target)
	if state == "Dead" or state == "Returning" then
		return blocked("dead")
	end
	if deps.state:effect(target, "spawnProtect") then
		return blocked("protected")
	end
	if deps.isProtected ~= nil and deps.isProtected(target) then
		return blocked("protected")
	end
	if (deps.health:get(target)) <= 0 then
		return blocked("dead")
	end

	-- 2. Dodge invulnerability (decided before, ADR-0001) and counter-attack.
	if deps.state:effect(target, "iframes") then
		return blocked("iframes")
	end
	if deps.state:effect(target, "counter") then
		return blocked("counter")
	end

	-- 3. Crit: player hits only, one draw per hit.
	local amount = hit.baseAmount
	local isCrit = false
	if hit.fromPlayer and not hit.noCrit and deps.rng() < deps.config.critChance then
		isCrit = true
		amount *= deps.config.critMult
	end

	-- 4. Shield.
	local shielded, reduction = deps.state:effect(target, "shield")
	if shielded and reduction ~= nil then
		amount *= 1 - reduction
	end

	-- 5. Frozen: the ability store keeps the damage and stops here.
	if deps.onFrozen ~= nil and deps.onFrozen(target, amount) then
		return blocked("frozen")
	end

	-- 6. Boss posture.
	if deps.onPosture ~= nil then
		deps.onPosture(target, amount)
	end

	-- 7. HP: rounded only here, never below 0.
	local applied = math.max(round(amount), 0)
	local hpLeft = deps.health:subtract(target, applied)
	deps.state:noteDamage(target, hit.attacker, hit.hitTime)

	-- 8. Credit: players only.
	if hit.fromPlayer and hit.attacker ~= nil then
		deps.credit:add(target, hit.attacker, applied)
	end

	-- 9. Reaction: stuns never add up (the longest wins, in CombatState).
	local killed = hpLeft <= 0
	if not killed then
		if hit.fromPlayer then
			if hit.reaction == "leve" then
				deps.state:applyStun(target, deps.config.hitstunLight)
			elseif hit.reaction == "pesado" then
				deps.state:applyStun(target, deps.config.hitstunHeavy)
			end
		elseif hit.reaction == "pesado" then
			deps.state:applyStun(target, deps.config.stunPlayerHeavy)
		end
	end

	-- 10. Death.
	if killed then
		deps.state:setState(target, "Dead")
		if deps.onKilled ~= nil then
			deps.onKilled(target, hit.attacker)
		end
	end

	return { applied = applied, isCrit = isCrit, blocked = nil, killed = killed }
end

return Damage
