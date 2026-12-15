--!strict
--[[
	The directions of the projectiles of one use: `count` of them spread evenly inside a
	cone of `spreadDeg` degrees around `aimDir` (flat turn around the Y axis). Shared so
	the server's simulation and the client's drawing agree. Pure.
]]

local ProjectileFan = {}

--- A single projectile (or no spread) goes straight along `aimDir`.
function ProjectileFan.directions(aimDir: Vector3, count: number, spreadDeg: number): { Vector3 }
	local list: { Vector3 } = {}
	for i = 1, math.max(1, count) do
		local degrees = 0
		if count > 1 and spreadDeg > 0 then
			degrees = -spreadDeg / 2 + spreadDeg * (i - 1) / (count - 1)
		end
		local rad = math.rad(degrees)
		local c, s = math.cos(rad), math.sin(rad)
		list[i] = Vector3.new(aimDir.X * c - aimDir.Z * s, aimDir.Y, aimDir.X * s + aimDir.Z * c)
	end
	return list
end

return ProjectileFan
