--!strict
--[[
	Provisional ground for testing in Studio, until the real map (area-1-e-mundo)
	exists: a flat plate and a SpawnLocation inside a `Map` folder (the group the
	line-of-sight and movement checks read, ADR-0004). Does nothing when a `Map`
	folder is already there, so the real map replaces it without touching code.
]]

local DebugMap = {}

--- Builds the test ground. Returns true when it created one.
function DebugMap.build(parent: Instance): boolean
	if parent:FindFirstChild("Map") ~= nil then
		return false
	end
	local map = Instance.new("Folder")
	map.Name = "Map"

	local ground = Instance.new("Part")
	ground.Name = "DebugGround"
	ground.Anchored = true
	ground.Size = Vector3.new(512, 2, 512)
	ground.Position = Vector3.new(0, -1, 0) -- top surface at y = 0
	ground.Material = Enum.Material.Grass
	ground.Color = Color3.fromRGB(110, 140, 100)
	ground.TopSurface = Enum.SurfaceType.Smooth
	ground.BottomSurface = Enum.SurfaceType.Smooth
	ground.Parent = map

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "DebugSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Transparency = 0.5
	spawn.Parent = map

	map.Parent = parent
	return true
end

return DebugMap
