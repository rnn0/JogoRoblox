--!strict
--[[
	Damage formula of one ability hit (design/gdd/catalogo-de-poderes.md, formula 1):
	ability_damage = baseDamage x rarityMult x awakenMult, rounded to the nearest
	integer only at the end (Insano awakened 37.5 -> 38).
	Crit is not applied here: Damage.apply adds it (ADR-0007, step 3).
]]

local CatalogMath = {}

--[[
	Damage of one hit before crit. All three inputs come from a validated catalog
	(each above 0), so the result is never below 1 for the MVP values.
]]
function CatalogMath.abilityDamage(baseDamage: number, rarityMult: number, awakenMult: number): number
	return math.floor(baseDamage * rarityMult * awakenMult + 0.5)
end

return CatalogMath
