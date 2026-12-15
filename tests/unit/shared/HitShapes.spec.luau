--!strict
-- HitShapes: pure-Luau hit areas on recorded CFrames (story combate/002, ADR-0001 §2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local HitShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HitShapes"))

local ORIGIN = Vector3.new(0, 0, 0)
local EAST = Vector3.new(1, 0, 0)
local BODY = Vector3.new(2, 4, 2)
local NO_TOLERANCE = 0
local LINE_HEIGHT = 6

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

return function(t: TestKit.Kit)
	t.describe("HitShapes.boxOverlapsBox", function()
		t.it("overlapping boxes hit, separated ones do not", function()
			local area = at(0, 0, 0)
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), at(2, 0, 0), BODY, NO_TOLERANCE)):toBe(true)
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), at(10, 0, 0), BODY, NO_TOLERANCE)):toBe(false)
		end)

		t.it("the tolerance bridges a small gap", function()
			local area = at(0, 0, 0)
			-- Area edge at x = 2, target edge at x = 2.8: a 0.8 gap.
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), at(3.8, 0, 0), BODY, NO_TOLERANCE))
				:toBe(false)
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), at(3.8, 0, 0), BODY, 1)):toBe(true)
		end)

		t.it("a turned target box is tested by its real shape", function()
			local area = at(0, 0, 0)
			local turned = CFrame.lookAt(Vector3.new(3.2, 0, 0), Vector3.new(4.2, 0, 1))
			local flat = at(3.2, 0, 0)
			local size = Vector3.new(1, 4, 6)
			-- Facing +Z the long side runs north-south; the turned one reaches west as well.
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), flat, size, NO_TOLERANCE)):toBe(false)
			t.expect(HitShapes.boxOverlapsBox(area, Vector3.new(4, 4, 4), turned, size, NO_TOLERANCE)):toBe(true)
		end)
	end)

	t.describe("HitShapes edge against edge", function()
		t.it("two turned boxes whose edges miss each other do not hit (only the cross-product axes see it)", function()
			local pos = Vector3.new(2, -2, 1)
			local target = CFrame.lookAt(pos, pos + Vector3.new(-1, -1, 1))
			local size = Vector3.new(2, 2, 2)
			t.expect(HitShapes.boxOverlapsBox(at(0, 0, 0), size, target, size, NO_TOLERANCE)):toBe(false)
			t.expect(HitShapes.boxOverlapsBox(at(0, 0, 0), size, target, size, 1)):toBe(true)
		end)
	end)

	t.describe("HitShapes spheres and circles", function()
		t.it("sphere against box: inside, outside and tolerance", function()
			local target = at(5, 0, 0)
			t.expect(HitShapes.sphereOverlapsBox(ORIGIN, 4, target, BODY, NO_TOLERANCE)):toBe(true)
			t.expect(HitShapes.sphereOverlapsBox(ORIGIN, 3.5, target, BODY, NO_TOLERANCE)):toBe(false)
			t.expect(HitShapes.sphereOverlapsBox(ORIGIN, 3.5, target, BODY, 1)):toBe(true)
		end)

		t.it("pointInFlatCircle ignores the height", function()
			local center = Vector3.new(0, 0, 0)
			t.expect(HitShapes.pointInFlatCircle(Vector3.new(3, 50, 0), center, 4)):toBe(true)
			t.expect(HitShapes.pointInFlatCircle(Vector3.new(5, 0, 0), center, 4)):toBe(false)
		end)
	end)

	t.describe("HitShapes.m1Box and overlaps", function()
		t.it("the M1 box starts at the origin and reaches forward along the aim", function()
			local cf, size = HitShapes.m1Box(ORIGIN, EAST, 6, 4, 4)
			t.expect(cf.Position.X):toBeNear(3, 1e-4)
			t.expect(size.Z):toBe(6)
		end)

		t.it("a zero aim looks to -Z", function()
			local cf = HitShapes.m1Box(ORIGIN, Vector3.new(0, 0, 0), 6, 4, 4)
			t.expect(cf.Position.Z):toBeNear(-3, 1e-4)
		end)

		t.it("the aim ignores height", function()
			local cf = HitShapes.m1Box(ORIGIN, Vector3.new(1, 5, 0), 6, 4, 4)
			t.expect(cf.Position.Y):toBeNear(0, 1e-4)
			t.expect(cf.Position.X):toBeNear(3, 1e-4)
		end)

		t.it("caixa: the center sits `offset` in front of the origin", function()
			local shape = { kind = "caixa" :: "caixa", size = Vector3.new(4, 4, 4), offset = 6 }
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(6, 0, 0), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(true)
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(-6, 0, 0), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(false)
		end)

		t.it("esfera: a ball around the origin, whatever the aim", function()
			local shape = { kind = "esfera" :: "esfera", radius = 5 }
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(-5, 0, 0), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(true)
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(0, 0, 9), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(false)
		end)

		t.it("linha: a strip of `length` from the origin; beyond it misses", function()
			local shape = { kind = "linha" :: "linha", width = 2, length = 20 }
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(18, 0, 0), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(true)
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(24, 0, 0), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(false)
			t.expect(HitShapes.overlaps(shape, ORIGIN, EAST, at(10, 0, 5), BODY, NO_TOLERANCE, LINE_HEIGHT)):toBe(false)
		end)
	end)
end
