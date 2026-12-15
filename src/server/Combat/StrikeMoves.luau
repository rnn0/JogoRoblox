--!strict
--[[
	Turns a player's equipped power into the `Move` of a strike (story combate/007,
	Catálogo formula 1). Pure: the catalog and the save view come in as arguments.
	Only the M1 combo exists here; the Q/E/R abilities add their own builders
	(Habilidades epic) on the same `Move`.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local CatalogMath = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogMath"))
local PlayerStrike = require(script.Parent:WaitForChild("PlayerStrike"))
local ProjectileSim = require(script.Parent:WaitForChild("ProjectileSim"))

export type Loadout = {
	power: CatalogTypes.Power,
	rarityMult: number,
	awakened: boolean,
}

local StrikeMoves = {}

--- The power in the given loadout slot (1-3) of the save view, with its rarity and awaken.
--- Nil when the slot is empty or the save names something the catalog does not know.
function StrikeMoves.loadout(view: { [string]: any }, catalog: CatalogTypes.Catalog, slot: number): Loadout?
	local equipped = view.equipped
	local owned = view.ownedPowers
	if type(equipped) ~= "table" or type(owned) ~= "table" then
		return nil
	end
	local uid = equipped[slot]
	if uid == nil then
		return nil
	end
	local entry = nil
	for _, candidate in owned do
		if candidate.uid == uid then
			entry = candidate
			break
		end
	end
	if entry == nil then
		return nil
	end
	local power: CatalogTypes.Power? = nil
	for _, candidate in catalog.powers do
		if candidate.id == entry.powerId then
			power = candidate
			break
		end
	end
	local rarityMult: number? = nil
	for _, rarity in catalog.rarities do
		if rarity.id == entry.rarityId then
			rarityMult = rarity.rarityMult
			break
		end
	end
	if power == nil or rarityMult == nil then
		return nil
	end
	local mastery = if type(view.mastery) == "table" then view.mastery[power.id] else nil
	local awakened = type(mastery) == "table" and type(mastery.awakened) == "number" and mastery.awakened >= 1
	return { power = power, rarityMult = rarityMult, awakened = awakened }
end

--- The move of M1 hit number `step`. The last hit of the combo is heavy (`pesado`).
function StrikeMoves.m1(loadout: Loadout, step: number, comboLength: number, awakenMult: number): PlayerStrike.Move
	local damages = loadout.power.m1.comboDamage
	local base = damages[math.min(step, #damages)]
	return {
		abilityId = nil,
		shape = loadout.power.m1.shape,
		baseAmount = CatalogMath.abilityDamage(base, loadout.rarityMult, if loadout.awakened then awakenMult else 1),
		reaction = if step >= comboLength then "pesado" else "leve",
		windup = 0,
	}
end

--- What one use of an ability does (story habilidades-qer/001 and 003).
export type AbilityPlan = {
	--- Id for the cooldown: `<powerId>.<key>` (cooldowns are separate per power).
	cooldownKey: string,
	cooldown: number,
	--- One move per hit; `windup` of each already includes the spacing of the hits.
	moves: { PlayerStrike.Move },
	--- Seconds after the press that the first hit lands (the dodge may still cancel before it).
	firstHitAfter: number,
	--- Seconds after the press that the last hit lands (the player is busy until then).
	endsAfter: number,
	--- Defense given by the ability (counter window or shield), if any.
	defense: Defense?,
	--- A projectile ability: launched at `firstHitAfter`, flown by the ProjectileSim (no moves).
	projectile: ProjectileSim.Spec?,
}

--- A counter window or a shield (habilidades-qer rule 8).
export type Defense = {
	kind: string,
	duration: number,
	--- Share of the damage a shield removes.
	reduction: number,
	--- Damage the counter-attack answers with (rarity and awaken included).
	amount: number,
}

export type AbilityTiming = {
	hitSpan: { [string]: number },
	defaultSpan: number,
	lightReaction: { [string]: boolean },
	effects: { [string]: { kind: string, duration: number, factor: number } },
	defenses: { [string]: { kind: string, duration: number, reduction: number } },
}

--- The plan for the ability `key` (Q/E/R) of the loadout, or nil and why:
--- "unknown" (no such key) or "unsupported" (counter-attack, no area: not built yet).
--- Projectiles and dashes are provisional: they hit their line at once, without travelling.
function StrikeMoves.ability(
	loadout: Loadout,
	key: string,
	awakenMult: number,
	timing: AbilityTiming
): (AbilityPlan?, string?)
	local ability = nil
	for _, candidate in loadout.power.abilities do
		if candidate.key == key then
			ability = candidate
			break
		end
	end
	if ability == nil then
		return nil, "unknown"
	end
	local shape = ability.shape
	local id = `{loadout.power.id}.{key}`
	local rarityAwaken = if loadout.awakened then awakenMult else 1
	local defense = timing.defenses[id]
	if ability.kind == "contra-ataque" then
		if defense == nil then
			return nil, "unsupported"
		end
		return {
			cooldownKey = id,
			cooldown = ability.cooldown,
			moves = {},
			firstHitAfter = 0,
			endsAfter = defense.duration,
			defense = {
				kind = defense.kind,
				duration = defense.duration,
				reduction = 0,
				amount = CatalogMath.abilityDamage(ability.baseDamage, loadout.rarityMult, rarityAwaken),
			},
			projectile = nil,
		},
			nil
	end
	if shape == nil then
		return nil, "unsupported"
	end
	local projectile = ability.projectile
	if projectile ~= nil then
		local light = timing.lightReaction[id] == true
		local shapeLine = if shape.kind == "linha" then shape else nil
		return {
			cooldownKey = id,
			cooldown = ability.cooldown,
			moves = {},
			firstHitAfter = ability.windup,
			endsAfter = ability.windup,
			defense = nil,
			projectile = {
				abilityId = id,
				count = projectile.count,
				spreadDeg = projectile.spreadDeg,
				speed = projectile.speed,
				range = if shapeLine then shapeLine.length else 20,
				width = if shapeLine then shapeLine.width else 2,
				pierce = projectile.pierce,
				amount = CatalogMath.abilityDamage(ability.baseDamage, loadout.rarityMult, rarityAwaken),
				reaction = if light then "leve" else "pesado",
			},
		},
			nil
	end
	local hits = math.max(1, ability.hits)
	local interval = if hits > 1 then (timing.hitSpan[id] or timing.defaultSpan) / hits else 0
	local amount =
		CatalogMath.abilityDamage(ability.baseDamage, loadout.rarityMult, if loadout.awakened then awakenMult else 1)
	local light = timing.lightReaction[id] == true
	local moves: { PlayerStrike.Move } = {}
	for hit = 1, hits do
		local last = hit == hits
		moves[hit] = {
			abilityId = id,
			shape = shape,
			baseAmount = amount,
			reaction = if light then "leve" elseif last then "pesado" else "nenhuma",
			windup = ability.windup + (hit - 1) * interval,
		}
	end
	moves[1].effect = timing.effects[id]
	return {
		cooldownKey = id,
		cooldown = ability.cooldown,
		moves = moves,
		firstHitAfter = ability.windup,
		endsAfter = math.max(moves[hits].windup, if defense ~= nil then defense.duration else 0),
		defense = if defense ~= nil
			then { kind = defense.kind, duration = defense.duration, reduction = defense.reduction, amount = 0 }
			else nil,
		projectile = nil,
	},
		nil
end

return StrikeMoves
