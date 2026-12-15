--!strict
--[[
	Hit-area tests in pure Luau (ADR-0001 §2, story combate/002). Never
	GetPartBoundsInBox for a rewound target: the target is only a recorded CFrame and
	size, so the tests work on those. The same module draws the area on the client.
	`tolerance` grows the target box on every side (hitTolerance).
]]

local CatalogTypes = require(script.Parent.Catalog.CatalogTypes)

type Shape = CatalogTypes.Shape

local HitShapes = {}

local EPS = 1e-6

--- Oriented box against oriented box, separating axis test (15 axes). `tolerance`
--- grows the target box on every side.
function HitShapes.boxOverlapsBox(
	areaCFrame: CFrame,
	areaSize: Vector3,
	targetCFrame: CFrame,
	targetSize: Vector3,
	tolerance: number
): boolean
	local ea = areaSize / 2
	local eb = targetSize / 2 + Vector3.new(tolerance, tolerance, tolerance)
	local a = { areaCFrame.XVector, areaCFrame.YVector, areaCFrame.ZVector }
	local b = { targetCFrame.XVector, targetCFrame.YVector, targetCFrame.ZVector }
	local ae = { ea.X, ea.Y, ea.Z }
	local be = { eb.X, eb.Y, eb.Z }
	local t = targetCFrame.Position - areaCFrame.Position

	local function separated(axis: Vector3): boolean
		if axis:Dot(axis) < EPS then
			return false
		end
		local ra = ae[1] * math.abs(a[1]:Dot(axis))
			+ ae[2] * math.abs(a[2]:Dot(axis))
			+ ae[3] * math.abs(a[3]:Dot(axis))
		local rb = be[1] * math.abs(b[1]:Dot(axis))
			+ be[2] * math.abs(b[2]:Dot(axis))
			+ be[3] * math.abs(b[3]:Dot(axis))
		return math.abs(t:Dot(axis)) > ra + rb
	end

	for i = 1, 3 do
		if separated(a[i]) or separated(b[i]) then
			return false
		end
	end
	for i = 1, 3 do
		for j = 1, 3 do
			if separated(a[i]:Cross(b[j])) then
				return false
			end
		end
	end
	return true
end

--- Sphere against oriented box.
function HitShapes.sphereOverlapsBox(
	center: Vector3,
	radius: number,
	targetCFrame: CFrame,
	targetSize: Vector3,
	tolerance: number
): boolean
	local half = targetSize / 2 + Vector3.new(tolerance, tolerance, tolerance)
	local p = targetCFrame:PointToObjectSpace(center)
	local closest = Vector3.new(
		math.clamp(p.X, -half.X, half.X),
		math.clamp(p.Y, -half.Y, half.Y),
		math.clamp(p.Z, -half.Z, half.Z)
	)
	return (p - closest).Magnitude <= radius
end

--- Point inside a flat circle on the ground (enemy telegraph); height is ignored.
function HitShapes.pointInFlatCircle(point: Vector3, center: Vector3, radius: number): boolean
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	return dx * dx + dz * dz <= radius * radius
end

--- Box of a given size, `distance` in front of `origin` along the flat aim direction
--- (its center is `distance` away). A zero aim looks to -Z.
function HitShapes.forwardBox(origin: Vector3, aimDir: Vector3, distance: number, size: Vector3): (CFrame, Vector3)
	local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
	if flat.Magnitude < EPS then
		flat = Vector3.new(0, 0, -1)
	end
	local cf = CFrame.lookAt(origin, origin + flat.Unit) * CFrame.new(0, 0, -distance)
	return cf, size
end

--- The M1 box in front of the origin: starts at the origin and reaches `reach`.
function HitShapes.m1Box(
	origin: Vector3,
	aimDir: Vector3,
	reach: number,
	width: number,
	height: number
): (CFrame, Vector3)
	return HitShapes.forwardBox(origin, aimDir, reach / 2, Vector3.new(width, height, reach))
end

--- Does a catalog shape, fired from `origin` toward `aimDir`, touch the target box?
--- caixa: its `size`, center `offset` in front. esfera: `radius` around the origin.
--- linha: a strip of `width` and `length` starting at the origin, `lineHeight` tall.
function HitShapes.overlaps(
	shape: Shape,
	origin: Vector3,
	aimDir: Vector3,
	targetCFrame: CFrame,
	targetSize: Vector3,
	tolerance: number,
	lineHeight: number
): boolean
	if shape.kind == "esfera" then
		return HitShapes.sphereOverlapsBox(origin, shape.radius, targetCFrame, targetSize, tolerance)
	elseif shape.kind == "caixa" then
		local cf, size = HitShapes.forwardBox(origin, aimDir, shape.offset, shape.size)
		return HitShapes.boxOverlapsBox(cf, size, targetCFrame, targetSize, tolerance)
	else
		local cf, size =
			HitShapes.forwardBox(origin, aimDir, shape.length / 2, Vector3.new(shape.width, lineHeight, shape.length))
		return HitShapes.boxOverlapsBox(cf, size, targetCFrame, targetSize, tolerance)
	end
end

return HitShapes
