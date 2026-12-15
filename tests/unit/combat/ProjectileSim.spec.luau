--!strict
-- ProjectileSim and ProjectileFan (story habilidades-qer/004).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local ProjectileSim =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("ProjectileSim"))
local ProjectileFan =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Input"):WaitForChild("ProjectileFan"))

local EAST = Vector3.new(1, 0, 0)

type Rig = {
	sim: ProjectileSim.ProjectileSim,
	positions: { [number]: Vector3 },
	hits: { string },
	walls: { number },
}

local function setup(): Rig
	local rig: Rig = { sim = nil :: any, positions = {}, hits = {}, walls = {} }
	rig.sim = ProjectileSim.new({
		hitQuery = {
			query = function(_self, area, origin, _viewTime, candidates)
				local found = {}
				local d = area.aimDir
				for _, id in candidates do
					local p = rig.positions[id]
					local dx, dz = p.X - origin.X, p.Z - origin.Z
					local along = dx * d.X + dz * d.Z
					local lateral = math.abs(dx * d.Z - dz * d.X)
					local shape = area.shape
					if along >= 0 and along <= shape.length and lateral <= shape.width / 2 + 1 then
						table.insert(found, id)
					end
				end
				return found
			end,
		},
		damage = {
			apply = function(_self, hit)
				table.insert(rig.hits, `{hit.target}:{hit.baseAmount}`)
				return { applied = hit.baseAmount, isCrit = false, blocked = nil, killed = false }
			end,
		},
		candidates = function()
			return { -1, -2 }
		end,
		distance = function(id, from)
			return math.abs(rig.positions[id].X - from.X)
		end,
		blocked = function(_from, to)
			for _, x in rig.walls do
				if to.X >= x then
					return true
				end
			end
			return false
		end,
	}, function(_owner)
		return Vector3.new(0, 0, 0)
	end)
	return rig
end

local function spec(pierce: boolean, count: number?, spread: number?): ProjectileSim.Spec
	return {
		abilityId = "x.Q",
		count = count or 1,
		spreadDeg = spread or 0,
		speed = 90,
		range = 20,
		width = 3,
		pierce = pierce,
		amount = 28,
		reaction = "pesado",
	}
end

local function fly(rig: Rig, from: number, to: number)
	local t = from
	while t <= to do
		rig.sim:step(t)
		t += 1 / 60
	end
end

return function(t: TestKit.Kit)
	t.describe("ProjectileSim", function()
		t.it("atravessa: dois inimigos em linha levam 28 cada, uma vez cada", function()
			local rig = setup()
			rig.positions = { [-1] = Vector3.new(8, 0, 0), [-2] = Vector3.new(15, 0, 0) }
			rig.sim:schedule(1, 10, EAST, spec(true))
			fly(rig, 10, 11)
			t.expect(#rig.hits):toBe(2)
			t.expect(rig.hits[1]):toBe("-1:28")
			t.expect(rig.hits[2]):toBe("-2:28")
			t.expect(rig.sim:flying()):toBe(0)
		end)

		t.it("sem atravessar: só o mais perto leva e o projétil some", function()
			local rig = setup()
			rig.positions = { [-1] = Vector3.new(15, 0, 0), [-2] = Vector3.new(8, 0, 0) }
			rig.sim:schedule(1, 10, EAST, spec(false))
			fly(rig, 10, 11)
			t.expect(#rig.hits):toBe(1)
			t.expect(rig.hits[1]):toBe("-2:28")
		end)

		t.it("parede a 8 studs: ninguém atrás dela leva dano", function()
			local rig = setup()
			rig.walls = { 8 }
			rig.positions = { [-1] = Vector3.new(12, 0, 0), [-2] = Vector3.new(100, 0, 100) }
			rig.sim:schedule(1, 10, EAST, spec(false))
			fly(rig, 10, 11)
			t.expect(#rig.hits):toBe(0)
			t.expect(rig.sim:flying()):toBe(0)
		end)

		t.it("some no alcance: inimigo a 25 studs não é atingido", function()
			local rig = setup()
			rig.positions = { [-1] = Vector3.new(25, 0, 0), [-2] = Vector3.new(100, 0, 100) }
			rig.sim:schedule(1, 10, EAST, spec(true))
			fly(rig, 10, 11)
			t.expect(#rig.hits):toBe(0)
		end)

		t.it("esquiva antes do lançamento cancela; depois, o projétil continua", function()
			local rig = setup()
			rig.positions = { [-1] = Vector3.new(8, 0, 0), [-2] = Vector3.new(100, 0, 100) }
			rig.sim:schedule(1, 10, EAST, spec(false))
			rig.sim:cancel(1)
			fly(rig, 10, 11)
			t.expect(#rig.hits):toBe(0)
			rig.sim:schedule(1, 12, EAST, spec(false))
			fly(rig, 12, 12.02)
			rig.sim:cancel(1) -- already flying: not touched
			fly(rig, 12.02, 13)
			t.expect(#rig.hits):toBe(1)
		end)

		t.it("espera o lançamento: nada voa antes da hora", function()
			local rig = setup()
			rig.positions = { [-1] = Vector3.new(2, 0, 0), [-2] = Vector3.new(100, 0, 100) }
			rig.sim:schedule(1, 10, EAST, spec(false))
			rig.sim:step(9.9)
			t.expect(#rig.hits):toBe(0)
			t.expect(rig.sim:flying()):toBe(0)
		end)
	end)

	t.describe("ProjectileFan", function()
		t.it("um projétil vai reto; cinco abrem 30° (-15° a +15°)", function()
			local one = ProjectileFan.directions(EAST, 1, 30)
			t.expect(#one):toBe(1)
			t.expect(one[1].X):toBeNear(1, 1e-6)
			local fan = ProjectileFan.directions(EAST, 5, 30)
			t.expect(#fan):toBe(5)
			t.expect(fan[3].Z):toBeNear(0, 1e-6)
			t.expect(fan[1].Z):toBeNear(-math.sin(math.rad(15)), 1e-6)
			t.expect(fan[5].Z):toBeNear(math.sin(math.rad(15)), 1e-6)
		end)
	end)
end
