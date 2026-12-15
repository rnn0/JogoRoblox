--!strict
-- M1Combo: combo step per player (story combate/007).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local M1Combo = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("M1Combo"))

local CONFIG = { comboLength = 4, comboReset = 1.0 }

return function(t: TestKit.Kit)
	t.describe("M1Combo", function()
		t.it("sobe de 1 a 4 e volta ao 1", function()
			local combo = M1Combo.new(CONFIG)
			t.expect(combo:advance(1, 0)):toBe(1)
			t.expect(combo:advance(1, 0.3)):toBe(2)
			t.expect(combo:advance(1, 0.6)):toBe(3)
			t.expect(combo:advance(1, 0.9)):toBe(4)
			t.expect(combo:advance(1, 1.2)):toBe(1)
		end)

		t.it("passou comboReset sem clicar: recomeça; exatamente no limite ainda continua", function()
			local combo = M1Combo.new(CONFIG)
			combo:advance(1, 0)
			t.expect(combo:advance(1, 1.0)):toBe(2)
			t.expect(combo:advance(1, 2.1)):toBe(1)
		end)

		t.it("cada jogador tem o seu combo; forget zera", function()
			local combo = M1Combo.new(CONFIG)
			combo:advance(1, 0)
			combo:advance(1, 0.3)
			t.expect(combo:advance(2, 0.4)):toBe(1)
			combo:forget(1)
			t.expect(combo:advance(1, 0.5)):toBe(1)
		end)
	end)
end
