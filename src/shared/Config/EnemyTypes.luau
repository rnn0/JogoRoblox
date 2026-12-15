--!strict
--[[
	The 3 enemy types of the MVP, for Area 1 (`areaScale` 1.0) (GDD inimigos-e-ia,
	Core Rules table). Server reads it; the client can draw the warning from the
	same shapes. `rewardTable` ids are defined by Economia.
]]

local CatalogTypes = require(script.Parent.Parent.Catalog.CatalogTypes)

export type Reaction = "leve" | "pesado"

export type Attack = {
	--- The area of the strike, around or in front of the enemy.
	shape: CatalogTypes.Shape,
	--- Seconds of warning before the strike lands.
	windup: number,
	damage: number,
	--- Seconds before the enemy can attack again.
	cooldown: number,
	--- How the hit reacts on the player: "pesado" also stuns.
	reaction: Reaction,
}

export type EnemyType = {
	id: string,
	hp: number,
	--- Studs per second.
	speed: number,
	attack: Attack,
	--- Light player hits do not stun it (only heavy ones do).
	ignoresLightHits: boolean,
	--- Distance range kept from the target; nil = close in to the attack's reach.
	preferredRange: { min: number, max: number, retreatBelow: number }?,
	rewardTable: string,
}

local EnemyTypes: { [string]: EnemyType } = {
	capanga = {
		id = "capanga",
		hp = 120,
		speed = 14,
		-- The GDD says "90 degree cone, 6 studs"; the hit shapes are boxes, so the
		-- cone is a box 8 wide and 6 long, centered 3 in front.
		attack = {
			shape = { kind = "caixa", size = Vector3.new(8, 6, 6), offset = 3 },
			windup = 0.6,
			damage = 12,
			cooldown = 2.2,
			reaction = "leve",
		},
		ignoresLightHits = false,
		preferredRange = nil,
		rewardTable = "capanga",
	},
	arremessador = {
		id = "arremessador",
		hp = 80,
		speed = 13,
		attack = {
			shape = { kind = "linha", width = 3, length = 25 },
			windup = 0.9,
			damage = 10,
			cooldown = 3.0,
			reaction = "leve",
		},
		ignoresLightHits = false,
		preferredRange = { min = 15, max = 22, retreatBelow = 10 },
		rewardTable = "arremessador",
	},
	brutamontes = {
		id = "brutamontes",
		hp = 300,
		speed = 10,
		attack = {
			shape = { kind = "esfera", radius = 8 },
			windup = 1.0,
			damage = 18,
			cooldown = 3.5,
			reaction = "pesado",
		},
		ignoresLightHits = true,
		preferredRange = nil,
		rewardTable = "brutamontes",
	},
}

for _, enemyType in EnemyTypes do
	table.freeze(enemyType.attack)
	if enemyType.preferredRange then
		table.freeze(enemyType.preferredRange)
	end
	table.freeze(enemyType)
end

return table.freeze(EnemyTypes)
