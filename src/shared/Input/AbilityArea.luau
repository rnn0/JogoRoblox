--!strict
--[[
	Where the hit area of a catalog shape is drawn, the same place the server tests
	(`HitShapes.overlaps`): the pillar "every attack shows its area". Pure.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))

export type Area = {
	center: Vector3,
	size: Vector3,
	--- Draw a ball (the size is its diameter on every axis) instead of a box.
	round: boolean,
	--- The box points along this direction (ignored for a ball).
	forward: Vector3,
}

local AbilityArea = {}

--- `origin` is the character's position, `aimDir` a unit vector, `lineHeight` the height of a "linha".
function AbilityArea.of(shape: CatalogTypes.Shape, origin: Vector3, aimDir: Vector3, lineHeight: number): Area
	if shape.kind == "esfera" then
		local d = shape.radius * 2
		return { center = origin, size = Vector3.new(d, d, d), round = true, forward = aimDir }
	elseif shape.kind == "caixa" then
		return { center = origin + aimDir * shape.offset, size = shape.size, round = false, forward = aimDir }
	end
	return {
		center = origin + aimDir * (shape.length / 2),
		size = Vector3.new(shape.width, lineHeight, shape.length),
		round = false,
		forward = aimDir,
	}
end

return AbilityArea
