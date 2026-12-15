--!strict
-- Threat: target choice and the 30% rule (story inimigos-e-ia/004, GDD formula 1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Threat = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Enemy"):WaitForChild("Threat"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Enemy"))

return function(t: TestKit.Kit)
	t.describe("Threat.score", function()
		t.it("A a 10 studs sem dano vale 60; B a 30 studs com 50 de dano vale 70", function()
			t.expect(Threat.score(0, 10, Config)):toBe(60)
			t.expect(Threat.score(50, 30, Config)):toBe(70)
		end)

		t.it("fora do alcance e sem dano vale 0", function()
			t.expect(Threat.score(0, 45, Config)):toBe(0)
			t.expect(Threat.score(0, 40, Config)):toBe(0)
		end)

		t.it("dano negativo não conta", function()
			t.expect(Threat.score(-30, 10, Config)):toBe(60)
		end)
	end)

	t.describe("Threat.best", function()
		t.it("escolhe B (mais dano) em vez de A (mais perto)", function()
			local id = Threat.best({
				{ id = 1, damageDealt10s = 0, distance = 10 },
				{ id = 2, damageDealt10s = 50, distance = 30 },
			}, Config)
			t.expect(id):toBe(2)
		end)

		t.it("ninguém no alcance e sem dano: nenhum alvo", function()
			local id = Threat.best({ { id = 1, damageDealt10s = 0, distance = 80 } }, Config)
			t.expect(id):toBe(nil)
			t.expect((Threat.best({}, Config))):toBe(nil)
		end)

		t.it("empate vai para o menor id, qualquer que seja a ordem", function()
			local id = Threat.best({
				{ id = 9, damageDealt10s = 0, distance = 10 },
				{ id = 3, damageDealt10s = 0, distance = 10 },
			}, Config)
			t.expect(id):toBe(3)
		end)
	end)

	t.describe("Threat.shouldSwitch", function()
		t.it("alvo com 70: A a 85 não troca, A a 92 troca", function()
			t.expect(Threat.shouldSwitch(70, 85, Config)):toBe(false)
			t.expect(Threat.shouldSwitch(70, 92, Config)):toBe(true)
		end)

		t.it("exatamente 30% maior (91) ainda não troca", function()
			t.expect(Threat.shouldSwitch(70, 91, Config)):toBe(false)
		end)
	end)
end
