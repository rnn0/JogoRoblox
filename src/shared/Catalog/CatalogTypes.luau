--!strict
--[[
	Types of the power catalog (design/gdd/catalogo-de-poderes.md, "Estrutura dos dados").
	The catalog is plain data: ids never change and are never deleted (rule 6),
	because the player's save keeps only `powerId` and `rarityId`.
]]

export type AbilityKey = "Q" | "E" | "R"
export type AbilityKind = "dano" | "movimento" | "contra-ataque"
export type M1Mode = "perto" | "a_distancia"

--[[
	Hit area shown on screen and used by the server.
	- caixa: `size` is (largura, altura, comprimento); `offset` is how far in front of the user the center sits.
	- esfera: a circle/sphere of `radius` around the user (or around the target point).
	- linha: a strip of `width` and `length` starting at the user.
]]
export type Shape =
	{ kind: "caixa", size: Vector3, offset: number }
	| { kind: "esfera", radius: number }
	| { kind: "linha", width: number, length: number }

export type Projectile = {
	speed: number, -- studs per second
	pierce: boolean, -- passes through enemies
	count: number, -- projectiles per use
	spreadDeg: number, -- cone angle that holds all of them (0 for one)
}

export type Ability = {
	key: AbilityKey,
	displayName: string,
	kind: AbilityKind,
	baseDamage: number, -- damage per hit, before rarity, awakening and crit
	hits: number, -- hits per use
	cooldown: number, -- seconds, at least 2
	windup: number, -- seconds before the hit lands
	budgetFactor: number, -- share counted in the damage budget (0.5 for the conditional counter-attack)
	shape: Shape?, -- required when `kind` is "dano" or "movimento"
	projectile: Projectile?,
}

export type M1 = {
	comboDamage: { number }, -- damage of each strike of the combo, the last one doubled
	strikeInterval: number, -- seconds per strike
	shape: Shape,
}

export type AwakenForm = {
	id: string,
}

export type Power = {
	id: string,
	styleId: string,
	displayName: string,
	description: string,
	m1: M1,
	abilities: { Ability }, -- exactly Q, E and R
	awakenForms: { AwakenForm },
	rollWeight: number, -- weight in the Fragment roll, 1 by default
	active: boolean,
}

export type Style = {
	id: string,
	displayName: string,
	color: string, -- "#RRGGBB", from the art bible
	worldId: string,
	m1Mode: M1Mode,
	active: boolean,
}

export type Rarity = {
	id: string,
	displayName: string,
	order: number, -- 1 to 5
	color: string, -- "#RRGGBB", from the art bible
	borderColor: string?,
	rarityMult: number,
}

export type FragmentType = {
	id: string,
	displayName: string,
	rule: "todos" | "estilo", -- all active powers, or the active powers of one style
	styleId: string?, -- required when `rule` is "estilo"
}

-- Damage budget of a power (formula 3 of the catalog GDD).
export type Budget = {
	target: number, -- damage per second goal for an unawakened Common power
	tolerance: number, -- accepted deviation, 0.10 = 10%
	critBonus: number, -- average crit bonus counted in the budget (base crit 5% x 1.5 = 2.5%)
}

export type Catalog = {
	styles: { Style },
	powers: { Power },
	rarities: { Rarity },
	fragmentTypes: { FragmentType },
	budget: Budget,
}

return {}
