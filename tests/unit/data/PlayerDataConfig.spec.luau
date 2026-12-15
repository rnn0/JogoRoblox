--!strict
-- The save settings hold together (story dados-do-jogador/002, ADR-0002 §3, GDD formula 2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local PlayerDataConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlayerData"))

-- A copy of the real settings with some values changed.
local function with(changes: { [string]: any }): any
	local copy: { [string]: any } = {}
	for key, value in PlayerDataConfig :: any do
		copy[key] = value
	end
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

return function(t: TestKit.Kit)
	t.describe("Configuração de salvamento", function()
		t.it("os valores reais passam na verificação", function()
			t.expect(#PlayerDataConfig.check(PlayerDataConfig)):toBe(0)
		end)

		t.it("loadTimeout 40 falha (fórmula 2)", function()
			local problems = PlayerDataConfig.check(with({ loadTimeout = 40 }))
			t.expect(#problems):toBe(1)
		end)

		t.it("loadTimeout 55 passa e 54 falha: o limite é 5 + 40 + 10", function()
			t.expect(#PlayerDataConfig.check(with({ loadTimeout = 55 }))):toBe(0)
			t.expect(#PlayerDataConfig.check(with({ loadTimeout = 54 }))):toBe(1)
		end)

		t.it("a tomada de sessão arredonda para cima em passos de loadRepeatPeriod", function()
			-- 45 s to steal means 5 reads of 10 s: 5 + 50 + 10 = 65 > 60.
			local slow = table.clone(PlayerDataConfig.profileStore)
			slow.sessionSteal = 45
			t.expect(#PlayerDataConfig.check(with({ profileStore = slow }))):toBe(1)
		end)

		t.it("autosave lento demais falha: assumeDead precisa passar autosaveInterval + espalhamento", function()
			t.expect(#PlayerDataConfig.check(with({ autosaveInterval = 450 }))):toBe(1)
			t.expect(#PlayerDataConfig.check(with({ autosaveInterval = 449 }))):toBe(0)
		end)
	end)
end
