--!strict
-- Models: every code-built model stays inside its budget and builds a valid Model
-- (design/art/brief-modelos.md, section 3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = require(Shared:WaitForChild("Config"):WaitForChild("Models"))
local ModelBuilder = require(Shared:WaitForChild("Models"):WaitForChild("ModelBuilder"))

local EXPECTED_IDS = { "espirito_punho", "espirito_tempo", "broca_espiral", "broca_gigante", "lamina_suspensa" }

return function(t: TestKit.Kit)
	t.describe("Config/Models", function()
		t.it("has every model of stage 1", function()
			for _, id in EXPECTED_IDS do
				t.expect(Models.models[id] ~= nil):toBe(true)
			end
		end)

		t.it("every part uses a colour that exists in the palette", function()
			for id, spec in Models.models do
				for _, part in spec.parts do
					if Models.palette[part.color] == nil then
						error(`{id}.{part.name}: colour "{part.color}" is not in the palette`)
					end
				end
			end
		end)

		t.it("every model has its primary part and unique part names", function()
			for id, spec in Models.models do
				local seen: { [string]: boolean } = {}
				for _, part in spec.parts do
					if seen[part.name] then
						error(`{id}: part name "{part.name}" is repeated`)
					end
					seen[part.name] = true
				end
				if not seen[spec.primary] then
					error(`{id}: primary part "{spec.primary}" does not exist`)
				end
			end
		end)

		t.it("no part is red (red is only for danger, art bible)", function()
			for id, spec in Models.models do
				for _, part in spec.parts do
					local color = Color3.fromHex(Models.palette[part.color])
					if color.R > 0.8 and color.G < 0.4 and color.B < 0.4 then
						error(`{id}.{part.name} is red`)
					end
				end
			end
		end)
	end)

	t.describe("ModelBuilder.stats and budget", function()
		t.it("every model stays inside its budget", function()
			for id, spec in Models.models do
				local stats = ModelBuilder.stats(spec, Models.triEstimate)
				local b = spec.budget
				if stats.parts > b.maxParts then
					error(`{id}: {stats.parts} parts, limit {b.maxParts}`)
				end
				if stats.neon > b.maxNeon then
					error(`{id}: {stats.neon} Neon parts, limit {b.maxNeon}`)
				end
				if stats.tris > b.maxTris then
					error(`{id}: ~{stats.tris} triangles, limit {b.maxTris}`)
				end
				local e = stats.extent
				if e.X > b.maxExtent.X or e.Y > b.maxExtent.Y or e.Z > b.maxExtent.Z then
					error(`{id}: size {e} is over {b.maxExtent}`)
				end
			end
		end)

		t.it("the Broca Gigante is bigger than the player (5 studs)", function()
			local stats = ModelBuilder.stats(Models.models.broca_gigante, Models.triEstimate)
			t.expect(stats.extent.Z > 10):toBe(true)
		end)

		t.it("the Broca Gigante is the Broca Espiral at 3x", function()
			local small = ModelBuilder.stats(Models.models.broca_espiral, Models.triEstimate)
			local big = ModelBuilder.stats(Models.models.broca_gigante, Models.triEstimate)
			t.expect(big.extent.Z / small.extent.Z):toBeNear(3, 0.01)
		end)

		t.it("the Espírito stands taller than the player", function()
			local stats = ModelBuilder.stats(Models.models.espirito_punho, Models.triEstimate)
			t.expect(stats.extent.Y > 5):toBe(true)
		end)
	end)

	t.describe("ModelBuilder.build", function()
		t.it("builds a welded, collision-free Model with the primary part set", function()
			for id, spec in Models.models do
				local model = ModelBuilder.build(spec, Models.palette)
				t.expect(model.Name):toBe(id)
				t.expect(model.PrimaryPart ~= nil):toBe(true)
				local count = 0
				for _, part in model:GetChildren() do
					if part:IsA("BasePart") then
						count += 1
						t.expect(part.CanCollide):toBe(false)
						t.expect(part.CanQuery):toBe(false)
					end
				end
				t.expect(count):toBe(#spec.parts)
				model:Destroy()
			end
		end)
	end)
end
