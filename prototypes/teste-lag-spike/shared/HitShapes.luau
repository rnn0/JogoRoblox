--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
-- Pure-Luau shape tests on recorded CFrames (ADR-0001: never GetPartBoundsInBox for rewound targets).

local HitShapes = {}

local EPS = 1e-6

-- Oriented box vs oriented box, separating axis test (15 axes).
-- tolerance grows the target box on every side.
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
		local ra = ae[1] * math.abs(a[1]:Dot(axis)) + ae[2] * math.abs(a[2]:Dot(axis)) + ae[3] * math.abs(a[3]:Dot(axis))
		local rb = be[1] * math.abs(b[1]:Dot(axis)) + be[2] * math.abs(b[2]:Dot(axis)) + be[3] * math.abs(b[3]:Dot(axis))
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

-- Sphere vs oriented box.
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

-- Point inside a flat circle on the ground (enemy telegraph), height ignored.
function HitShapes.pointInFlatCircle(point: Vector3, center: Vector3, radius: number): boolean
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	return dx * dx + dz * dz <= radius * radius
end

-- The M1 box in front of the origin, along a flat aim direction.
function HitShapes.m1Box(origin: Vector3, aimDir: Vector3, reach: number, width: number, height: number): (CFrame, Vector3)
	local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
	if flat.Magnitude < EPS then
		flat = Vector3.new(0, 0, -1)
	end
	local cf = CFrame.lookAt(origin, origin + flat.Unit) * CFrame.new(0, 0, -reach / 2)
	return cf, Vector3.new(width, height, reach)
end

return HitShapes
