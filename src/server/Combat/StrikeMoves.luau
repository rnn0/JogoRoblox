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

return StrikeMoves
