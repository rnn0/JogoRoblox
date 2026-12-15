--!strict
-- Controls settings hold together (story personagem-e-controles/001, GDD formulas 2-3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Controls = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Controls"))

local function with(changes: { [string]: any }): any
	local copy: { [string]: any } = table.clone(Controls :: any)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

return function(t: TestKit.Kit)
	t.describe("Controls.check", function()
		t.it("os valores reais passam", function()
			t.expect(#Controls.check(Controls)):toBe(0)
		end)

		t.it("comboReset 0,2 com m1Cooldown 0,3 falha", function()
			local problems = Controls.check(with({ comboReset = 0.2 }))
			t.expect(#problems >= 1):toBe(true)
		end)

		t.it("comboReset igual a m1Cooldown falha (o combo nunca passaria do 1º golpe)", function()
			local problems = Controls.check(with({ comboReset = 1.0, m1Cooldown = 1.0 }))
			local joined = table.concat(problems, "|")
			t.expect(string.find(joined, "greater than m1Cooldown", 1, true) ~= nil):toBe(true)
		end)

		t.it("esquiva fora das faixas falha", function()
			t.expect(#Controls.check(with({ dodgeSpeed = 39 }))):toBe(1)
			t.expect(#Controls.check(with({ dodgeSpeed = 81 }))):toBe(1)
			t.expect(#Controls.check(with({ dodgeDuration = 0.14 }))):toBe(1)
			t.expect(#Controls.check(with({ dodgeDuration = 0.31, dodgeIFrames = 0.4 }))):toBe(1)
		end)

		t.it("os limites das faixas passam", function()
			t.expect(#Controls.check(with({ dodgeSpeed = 40 }))):toBe(0)
			t.expect(#Controls.check(with({ dodgeSpeed = 80 }))):toBe(0)
			t.expect(#Controls.check(with({ dodgeDuration = 0.15 }))):toBe(0)
			t.expect(#Controls.check(with({ dodgeDuration = 0.3 }))):toBe(0)
			t.expect(#Controls.check(with({ comboLength = 3 }))):toBe(0)
			t.expect(#Controls.check(with({ comboLength = 5 }))):toBe(0)
			t.expect(#Controls.check(with({ m1Cooldown = 0.25 }))):toBe(0)
			t.expect(#Controls.check(with({ m1Cooldown = 0.45 }))):toBe(0)
			t.expect(#Controls.check(with({ comboReset = 0.8 }))):toBe(0)
			t.expect(#Controls.check(with({ comboReset = 1.5 }))):toBe(0)
		end)

		t.it("combo e recarga fora das faixas falham", function()
			t.expect(#Controls.check(with({ comboLength = 2 }))):toBe(1)
			t.expect(#Controls.check(with({ comboLength = 6 }))):toBe(1)
			t.expect(#Controls.check(with({ m1Cooldown = 0.24 }))):toBe(1)
			t.expect(#Controls.check(with({ m1Cooldown = 0.46 }))):toBe(1)
			t.expect(#Controls.check(with({ comboReset = 1.6 }))):toBe(1)
		end)

		t.it("invencibilidade menor que o impulso falha", function()
			t.expect(#Controls.check(with({ dodgeIFrames = 0.2 }))):toBe(1)
			t.expect(#Controls.check(with({ dodgeIFrames = 0.22 }))):toBe(1)
		end)

		t.it("câmera: mínimo abaixo do máximo", function()
			t.expect(#Controls.check(with({ camMinZoom = 28, camMaxZoom = 28 }))):toBe(1)
		end)

		t.it("valor NaN falha em vez de passar", function()
			t.expect(#Controls.check(with({ dodgeSpeed = 0 / 0 })) >= 1):toBe(true)
		end)
	end)
end
