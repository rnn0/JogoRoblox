--!strict
-- ActiveLoadout and AbilityArea (story habilidades-qer/001 and 003, client side).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Input = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Input")
local ActiveLoadout = require(Input:WaitForChild("ActiveLoadout"))
local AbilityArea = require(Input:WaitForChild("AbilityArea"))

local OWNED = "u1|espirito_punho|comum;u2|broca_espiral|raro"

return function(t: TestKit.Kit)
	t.describe("ActiveLoadout.powerId", function()
		t.it("acha o poder do slot ativo; sem ActiveSlot vale o 1", function()
			t.expect(ActiveLoadout.powerId("u1;u2", OWNED, 2)):toBe("broca_espiral")
			t.expect(ActiveLoadout.powerId("u1;u2", OWNED, nil)):toBe("espirito_punho")
		end)

		t.it("slot vazio, uid desconhecido ou atributos ausentes: nil", function()
			t.expect(ActiveLoadout.powerId("u1", OWNED, 3)):toBe(nil)
			t.expect(ActiveLoadout.powerId("", OWNED, 1)):toBe(nil)
			t.expect(ActiveLoadout.powerId("zz", OWNED, 1)):toBe(nil)
			t.expect(ActiveLoadout.powerId(nil, OWNED, 1)):toBe(nil)
			t.expect(ActiveLoadout.powerId("u1", nil, 1)):toBe(nil)
		end)
	end)

	t.describe("AbilityArea.of", function()
		local origin = Vector3.new(10, 0, 0)
		local aim = Vector3.new(1, 0, 0)

		t.it("caixa: centro a `offset` à frente", function()
			local a = AbilityArea.of({ kind = "caixa", size = Vector3.new(6, 6, 8), offset = 7 }, origin, aim, 6)
			t.expect(a.center.X):toBe(17)
			t.expect(a.round):toBe(false)
			t.expect(a.size.Z):toBe(8)
		end)

		t.it("linha: começa no personagem e vai até `length`, com a altura dada", function()
			local a = AbilityArea.of({ kind = "linha", width = 3, length = 14 }, origin, aim, 6)
			t.expect(a.center.X):toBe(17)
			t.expect(a.size.X):toBe(3)
			t.expect(a.size.Y):toBe(6)
			t.expect(a.size.Z):toBe(14)
		end)

		t.it("esfera: bola de diâmetro 2 × raio no personagem", function()
			local a = AbilityArea.of({ kind = "esfera", radius = 6 }, origin, aim, 6)
			t.expect(a.center.X):toBe(10)
			t.expect(a.round):toBe(true)
			t.expect(a.size.Y):toBe(12)
		end)
	end)
end
