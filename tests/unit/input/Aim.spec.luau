--!strict
-- Aim.direction (story personagem-e-controles/001, GDD formula 1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aim = require(Shared:WaitForChild("Input"):WaitForChild("Aim"))
local Controls = require(Shared:WaitForChild("Config"):WaitForChild("Controls"))

local CAMERA = Vector3.new(0, -0.5, -1)
local BODY = Vector3.new(1, 0, 0)

return function(t: TestKit.Kit)
	t.describe("Aim.direction", function()
		t.it("personagem em (0,5,0) e cursor em (10,0,0): mira (1,0,0)", function()
			local result = Aim.direction(Vector3.new(10, 0, 0), Vector3.new(0, 5, 0), CAMERA, BODY, Controls)
			t.expect(result):toBe(Vector3.new(1, 0, 0))
		end)

		t.it("a altura do cursor não muda a direção", function()
			local result = Aim.direction(Vector3.new(0, 40, -10), Vector3.new(0, 5, 0), CAMERA, BODY, Controls)
			t.expect(result):toBe(Vector3.new(0, 0, -1))
		end)

		t.it("cursor a 0,3 stud: usa a câmera, tamanho 1 e Y = 0", function()
			local result = Aim.direction(Vector3.new(0.3, 0, 0), Vector3.new(0, 5, 0), CAMERA, BODY, Controls)
			t.expect(result.Y):toBe(0)
			t.expect(result.Magnitude):toBeNear(1, 1e-6)
			t.expect(result):toBe(Vector3.new(0, 0, -1))
		end)

		t.it("exatamente em aimMinDist ainda usa o mouse", function()
			local result = Aim.direction(Vector3.new(0.5, 0, 0), Vector3.zero, CAMERA, BODY, Controls)
			t.expect(result):toBe(Vector3.new(1, 0, 0))
		end)

		t.it("câmera olhando reto para baixo: usa o olhar do corpo", function()
			local result = Aim.direction(Vector3.zero, Vector3.zero, Vector3.new(0, -1, 0), BODY, Controls)
			t.expect(result):toBe(Vector3.new(1, 0, 0))
		end)

		t.it("câmera e corpo sem direção horizontal: nunca devolve zero", function()
			local down = Vector3.new(0, -1, 0)
			local result = Aim.direction(Vector3.zero, Vector3.zero, down, down, Controls)
			t.expect(result):toBe(Vector3.new(0, 0, -1))
		end)

		t.it("o resultado tem tamanho 1 para qualquer cursor", function()
			local result = Aim.direction(Vector3.new(3, 9, 4), Vector3.zero, CAMERA, BODY, Controls)
			t.expect(result.Magnitude):toBeNear(1, 1e-6)
			t.expect(result.X):toBeNear(0.6, 1e-6)
			t.expect(result.Z):toBeNear(0.8, 1e-6)
		end)
	end)
end
