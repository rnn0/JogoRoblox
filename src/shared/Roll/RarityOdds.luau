--!strict
--[[
	Rarity chances (GDD roleta-de-fragmentos formulas 1 and 2). Pure, so the server
	draws with it and the panel shows the very same numbers.
]]

export type Config = {
	baseChance: { [string]: number },
	rarityOrder: { string },
	pityRarities: { string },
	pityThreshold: number,
	luckBonus: number,
}

local RarityOdds = {}

--- Chance (0-1) of each rarity for a player with `pityCount` rolls without a
--- Lendário or better and a luck potion active or not.
function RarityOdds.chances(pityCount: number, luckActive: boolean, config: Config): { [string]: number }
	local boost = if luckActive then config.luckBonus else 1
	local weights: { [string]: number } = {}
	local isPityRarity: { [string]: boolean } = {}
	for _, id in config.pityRarities do
		isPityRarity[id] = true
	end
	local guaranteed = pityCount >= config.pityThreshold - 1
	local total = 0
	for _, id in config.rarityOrder do
		if id ~= config.rarityOrder[1] then
			if (not guaranteed) or isPityRarity[id] then
				weights[id] = config.baseChance[id] * boost
				total += weights[id]
			end
		end
	end
	local result: { [string]: number } = {}
	if guaranteed then
		for _, id in config.rarityOrder do
			result[id] = if weights[id] ~= nil then weights[id] / total else 0
		end
		return result
	end
	for _, id in config.rarityOrder do
		result[id] = weights[id] or 0
	end
	-- Comum is what is left (formula 2).
	result[config.rarityOrder[1]] = 1 - total
	return result
end

--- Draws a rarity from `chances` with `rng()` in [0, 1).
function RarityOdds.pick(chances: { [string]: number }, order: { string }, rng: () -> number): string
	local roll = rng()
	local acc = 0
	local last = order[1]
	for _, id in order do
		local chance = chances[id] or 0
		if chance > 0 then
			last = id
			acc += chance
			if roll < acc then
				return id
			end
		end
	end
	return last -- float rounding at the very end of the range
end

return RarityOdds
