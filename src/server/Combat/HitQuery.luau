--!strict
--[[
	Who does an area hit? (ADR-0001 §2, story combate/002). Each candidate is tested
	at the position the player saw (rewound to `viewTime`) AND at the current one:
	touching either counts (the "two positions" rule). A ray from the origin to the
	target must be clear of the Map group. Each target appears once.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HitShapes = require(Shared:WaitForChild("HitShapes"))
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("Combat"))

export type Area = {
	shape: CatalogTypes.Shape,
	aimDir: Vector3,
}

export type Config = {
	hitTolerance: number,
	requireLineOfSight: boolean,
	--- Height of a `linha` strip.
	lineHeight: number,
}

export type Deps = {
	--- Recorded positions of each enemy.
	histories: { [Types.EntityId]: { sampleAt: (self: any, t: number) -> (CFrame?, Vector3?) } },
	--- Where each entity is right now.
	current: (id: Types.EntityId) -> (CFrame?, Vector3?),
	--- True when nothing of the Map group blocks the line `from` → `to`.
	lineOfSight: (from: Vector3, to: Vector3) -> boolean,
	config: Config,
}

export type HitQuery = {
	query: (
		self: HitQuery,
		area: Area,
		origin: Vector3,
		viewTime: number,
		candidates: { Types.EntityId }
	) -> { Types.EntityId },
}

type Internal = HitQuery & { deps: Deps }

local HitQuery = {}
HitQuery.__index = HitQuery

function HitQuery.new(deps: Deps): HitQuery
	local self = setmetatable({ deps = deps }, HitQuery)
	return (self :: any) :: HitQuery
end

local function touches(self: Internal, area: Area, origin: Vector3, cframe: CFrame, size: Vector3): boolean
	local cfg = self.deps.config
	if not HitShapes.overlaps(area.shape, origin, area.aimDir, cframe, size, cfg.hitTolerance, cfg.lineHeight) then
		return false
	end
	return (not cfg.requireLineOfSight) or self.deps.lineOfSight(origin, cframe.Position)
end

--- The candidates the area hits, in candidate order, each once.
function HitQuery.query(
	self: Internal,
	area: Area,
	origin: Vector3,
	viewTime: number,
	candidates: { Types.EntityId }
): { Types.EntityId }
	local result: { Types.EntityId } = {}
	local seen: { [Types.EntityId]: boolean } = {}
	for _, id in candidates do
		if not seen[id] then
			seen[id] = true
			local hit = false
			local history = self.deps.histories[id]
			if history ~= nil then
				local cframe, size = history:sampleAt(viewTime)
				if cframe ~= nil and size ~= nil then
					hit = touches(self, area, origin, cframe, size)
				end
			end
			if not hit then
				local cframe, size = self.deps.current(id)
				if cframe ~= nil and size ~= nil then
					hit = touches(self, area, origin, cframe, size)
				end
			end
			if hit then
				table.insert(result, id)
			end
		end
	end
	return result
end

return HitQuery
