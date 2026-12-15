--!strict
--[[
	Fragment roll numbers (GDD roleta-de-fragmentos rules 7-9, 15, 16). Shared on
	purpose: the panel shows these same numbers, nothing is written by hand in the UI.
]]

local Roll = {
	-- Base chance of each rarity (rule 7). Must add up to 1; Comum is the rest.
	baseChance = table.freeze({
		comum = 0.55,
		raro = 0.27,
		epico = 0.12,
		lendario = 0.05,
		insano = 0.01,
	}),
	-- Order used to draw and to list (worst to best).
	rarityOrder = table.freeze({ "comum", "raro", "epico", "lendario", "insano" }),
	-- Rarities that count as "Lendário ou melhor" for the guarantee (rule 8).
	pityRarities = table.freeze({ "lendario", "insano" }),
	pityThreshold = 50, -- the 50th roll without one is guaranteed
	luckBonus = 1.10, -- luck potion multiplier (validated <= 1.25)
	powerStorageCap = 30, -- owned powers an inventory holds (rule 15)
	revealTime = 2.5,
	revealSkipAfter = 0.8,
}

--- Problems with the numbers above (empty = fine).
function Roll.check(config: typeof(Roll)): { string }
	local problems: { string } = {}
	local sum = 0
	for _, id in config.rarityOrder do
		local chance = config.baseChance[id]
		if chance == nil or chance <= 0 then
			table.insert(problems, `baseChance[{id}] must be positive`)
		else
			sum += chance
		end
	end
	if math.abs(sum - 1) > 1e-9 then
		table.insert(problems, "baseChance must add up to 1")
	end
	if config.luckBonus < 1 or config.luckBonus > 1.25 then
		table.insert(problems, "luckBonus must be in 1..1.25")
	end
	if config.pityThreshold < 2 then
		table.insert(problems, "pityThreshold must be at least 2")
	end
	if config.revealSkipAfter >= config.revealTime then
		table.insert(problems, "revealSkipAfter must be below revealTime")
	end
	return problems
end

return table.freeze(Roll)
