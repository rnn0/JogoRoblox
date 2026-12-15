--!strict
--[[
	Which powers a Fragment can give and how likely each is (Catálogo formula 2,
	story catalogo-de-poderes/003). Pure. An empty pool means the Fragment is
	blocked: the roll refuses before spending anything.
]]

local CatalogTypes = require(script.Parent:WaitForChild("CatalogTypes"))

local CatalogPools = {}

--- The active powers a Fragment type can give, in catalog order. Empty for an
--- unknown type or a style with no active power.
function CatalogPools.poolFor(catalog: CatalogTypes.Catalog, fragmentType: string): { CatalogTypes.Power }
	local fragment: CatalogTypes.FragmentType? = nil
	for _, candidate in catalog.fragmentTypes do
		if candidate.id == fragmentType then
			fragment = candidate
			break
		end
	end
	local pool: { CatalogTypes.Power } = {}
	if fragment == nil then
		return pool
	end
	for _, power in catalog.powers do
		if power.active and (fragment.rule == "todos" or power.styleId == fragment.styleId) then
			table.insert(pool, power)
		end
	end
	return pool
end

--- Chance (0-1) of each power in the pool, by powerId. Empty for an empty pool.
function CatalogPools.chances(pool: { CatalogTypes.Power }): { [string]: number }
	local total = 0
	for _, power in pool do
		total += power.rollWeight
	end
	local result: { [string]: number } = {}
	if total <= 0 then
		return result
	end
	for _, power in pool do
		result[power.id] = power.rollWeight / total
	end
	return result
end

--- Draws a power from the pool with `rng()` in [0, 1). Nil for an empty pool.
function CatalogPools.pick(pool: { CatalogTypes.Power }, rng: () -> number): CatalogTypes.Power?
	local chances = CatalogPools.chances(pool)
	local roll = rng()
	local acc = 0
	local last: CatalogTypes.Power? = nil
	for _, power in pool do
		last = power
		acc += chances[power.id]
		if roll < acc then
			return power
		end
	end
	return last
end

return CatalogPools
