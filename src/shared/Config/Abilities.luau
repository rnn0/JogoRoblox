--!strict
--[[
	Timing and reaction of the Q/E/R abilities that the Catálogo does not hold
	(GDD habilidades-qer, the four power tables). Keyed by `<powerId>.<Q|E|R>`.
	Never hardcode these in code.
]]

local Abilities = {
	-- Seconds across which the hits of a multi-hit ability land, counted from the end of the windup.
	hitSpan = {
		["espirito_punho.Q"] = 1.2,
		["espirito_tempo.Q"] = 0.1,
		["espirito_tempo.R"] = 2.0,
		["broca_espiral.R"] = 1.0,
		["broca_nucleo.E"] = 2.0,
		["broca_nucleo.R"] = 0.4,
	} :: { [string]: number },
	defaultSpan = 0.4,

	-- Abilities whose hits are light; every other one ends with a heavy hit (GDD tables).
	lightReaction = {
		["espirito_tempo.Q"] = true,
		["broca_nucleo.E"] = true,
	} :: { [string]: boolean },

	-- Control effect applied to the enemies the FIRST hit touches. `freeze` stops them,
	-- `slow` multiplies their speed by `factor`, both for `duration` seconds.
	effects = {
		["espirito_tempo.R"] = { kind = "freeze", duration = 2.0, factor = 0 },
		["espirito_tempo.E"] = { kind = "slow", duration = 2.0, factor = 0.6 },
	} :: { [string]: { kind: string, duration: number, factor: number } },

	-- Defense abilities: counter-attack (first enemy strike inside the window is annulled and
	-- answered) and shield (damage taken is cut by `reduction` while it lasts).
	defenses = {
		["espirito_punho.R"] = { kind = "counter", duration = 1.0, reduction = 0 },
		["broca_nucleo.E"] = { kind = "shield", duration = 2.0, reduction = 0.5 },
	} :: { [string]: { kind: string, duration: number, reduction: number } },

	-- Dashes: the client moves the character (its own physics) right after the windup;
	-- the server hits everyone on the path (`linha` shape of the ability).
	dashes = {
		["broca_espiral.Q"] = { speed = 70, duration = 0.4 },
		["broca_nucleo.R"] = { speed = 30, duration = 0.4 },
	} :: { [string]: { speed: number, duration: number } },

	-- An ability with no windup still shows its area this long (GDD rule 2).
	minAreaTime = 0.15,
}

return Abilities
