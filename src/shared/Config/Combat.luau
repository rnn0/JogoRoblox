--!strict
--[[
	CombatConfig (ADR-0007 Key Interfaces table; GDD combate formulas 1 and rule 13).
	The values are defined in the GDD; this is only where they live. Never
	hardcode these in code.
]]

local Combat = {
	-- Player max HP (GDD combate formula 1): baseHp + hpPerLevel × (level − 1).
	baseHp = 100,
	hpPerLevel = 8,

	-- Regeneration (GDD combate rule 13): after regenDelay s without taking damage,
	-- heal regenRate × maxHp per second.
	regenDelay = 6,
	regenRate = 0.04,

	-- Damage (story combate/005).
	critChance = 0.05,
	critMult = 1.5,

	-- Hit reactions on enemies (GDD combate rule 5): short and heavy stun, seconds.
	hitstunLight = 0.3,
	hitstunHeavy = 0.6,

	-- Awakened damage multiplier (GDD treino-e-despertar rule 6, Catálogo formula 1).
	awakenMult = 1.5,

	-- Time control (GDD habilidades-qer rule 9).
	freezeImmunity = 4, -- seconds immune to freezing after time returns
	bossSlowFactor = 0.5, -- speed of a boss "frozen" (it only slows)

	-- Strikes of one player waiting for their windup (story combate/007).
	maxPendingStrikes = 12, -- the biggest ability has 10 hits (Tempo Parado)

	-- Kill credit (story combate/006): share of the target's max HP to earn the reward.
	creditThreshold = 0.10,

	-- Death and respawn (ADR-0007 §5).
	respawnTime = 5,
	spawnProtect = 1,
	seaRescueDelay = 2,
	-- A character below this height fell off the world: it counts as a death (provisional,
	-- until the SeaZone rescue of ADR-0007 §5 exists).
	voidY = -100,

	-- Player stun and combat windows (ADR-0007 §2).
	stunPlayerHeavy = 0.3,
	stunWalkFactor = 0.30,
	inCombatWindow = 5,
	afkDamageWindow = 10,

	-- Daily clock (ADR-0007 §7): Brasília, UTC−3.
	dayOffsetHours = -3,

	-- Quest drops (ADR-0007 §8). The lifetime is set by the Coletar story (GDD says 30 s).
	dropPickupRange = 6,
}

export type CombatConfig = typeof(Combat)

return table.freeze(Combat)
