--!strict
--[[
	Provisional camp for testing enemies in Studio, until the real map data
	(area-1-e-mundo story 001, `Config/World`) replaces it. 70 studs in front of
	the default spawn: far enough to start asleep, close enough to wake.
]]

local CampSpawner = require(script.Parent.Parent:WaitForChild("Enemy"):WaitForChild("CampSpawner"))

local camps: { CampSpawner.Camp } = {
	{
		id = "debug-1",
		position = Vector3.new(0, 0, -70),
		slots = {
			{ enemyType = "capanga", position = Vector3.new(-6, 0, -70) },
			{ enemyType = "capanga", position = Vector3.new(0, 0, -74) },
			{ enemyType = "capanga", position = Vector3.new(6, 0, -70) },
			{ enemyType = "arremessador", position = Vector3.new(0, 0, -64) },
		},
	},
}

return camps
