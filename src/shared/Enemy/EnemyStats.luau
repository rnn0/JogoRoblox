--!strict
--[[
	Health and damage of an enemy in an area (GDD inimigos-e-ia, formula 3):
	hp = baseHp * areaScale, damage = baseDamage * areaScale, rounded half up.
]]

local EnemyTypes = require(script.Parent.Parent.Config.EnemyTypes)

export type Stats = { hp: number, damage: number }

local EnemyStats = {}

local function round(value: number): number
	return math.floor(value + 0.5)
end

--- Health and damage of `enemyType` in an area with `areaScale` (Area 1 = 1.0).
--- A bad scale (NaN, 0 or negative) counts as 1.
function EnemyStats.scaled(enemyType: EnemyTypes.EnemyType, areaScale: number): Stats
	local scale = areaScale
	if scale ~= scale or scale <= 0 then
		scale = 1
	end
	return {
		hp = round(enemyType.hp * scale),
		damage = round(enemyType.attack.damage * scale),
	}
end

return EnemyStats
