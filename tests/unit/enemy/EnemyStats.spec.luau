--!strict
-- EnemyStats and the enemy data (story inimigos-e-ia/001, GDD formula 3 and the
-- 15% rule of Combate).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyStats = require(Shared:WaitForChild("Enemy"):WaitForChild("EnemyStats"))
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))
local CombatConfig = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local Health = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("Health"))

return function(t: TestKit.Kit)
	t.describe("EnemyStats.scaled", function()
		t.it("Capanga na Área 2 (escala 1,6) tem 192 de vida e dá 19 de dano", function()
			local stats = EnemyStats.scaled(EnemyTypes.capanga, 1.6)
			t.expect(stats.hp):toBe(192)
			t.expect(stats.damage):toBe(19)
		end)

		t.it("Área 1 (escala 1,0) devolve a tabela do GDD", function()
			t.expect(EnemyStats.scaled(EnemyTypes.capanga, 1).hp):toBe(120)
			t.expect(EnemyStats.scaled(EnemyTypes.arremessador, 1).hp):toBe(80)
			t.expect(EnemyStats.scaled(EnemyTypes.brutamontes, 1).hp):toBe(300)
			t.expect(EnemyStats.scaled(EnemyTypes.brutamontes, 1).damage):toBe(18)
		end)

		t.it("arredonda meio para cima e ignora escala inválida", function()
			-- Arremessador: 10 * 1.25 = 12.5 -> 13.
			t.expect(EnemyStats.scaled(EnemyTypes.arremessador, 1.25).damage):toBe(13)
			t.expect(EnemyStats.scaled(EnemyTypes.capanga, 0 / 0).hp):toBe(120)
			t.expect(EnemyStats.scaled(EnemyTypes.capanga, -2).hp):toBe(120)
			t.expect(EnemyStats.scaled(EnemyTypes.capanga, 0).hp):toBe(120)
		end)
	end)

	t.describe("dados dos inimigos da Área 1", function()
		t.it("nenhum golpe passa de 15% da vida do jogador no nível esperado da zona", function()
			-- Capanga and Arremessador around level 1; Brutamontes only from level 8 (Morro do Farol).
			local levels: { [string]: number } = { capanga = 1, arremessador = 1, brutamontes = 8 }
			for id, level in levels do
				local playerHp = Health.maxHpForLevel(level, CombatConfig)
				local share = EnemyStats.scaled(EnemyTypes[id], 1).damage / playerHp
				t.expect(share <= 0.15):toBe(true)
			end
		end)

		t.it("Capanga é 12% no nível 1 e Brutamontes 11,5% no nível 8", function()
			local capanga = EnemyTypes.capanga.attack.damage / Health.maxHpForLevel(1, CombatConfig)
			local brutamontes = EnemyTypes.brutamontes.attack.damage / Health.maxHpForLevel(8, CombatConfig)
			t.expect(capanga):toBeNear(0.12, 1e-9)
			t.expect(brutamontes):toBeNear(0.115, 0.001)
		end)

		t.it("a pressão de dois Capangas fica perto de 10,9 por segundo", function()
			local capanga = EnemyTypes.capanga.attack
			t.expect(2 * capanga.damage / capanga.cooldown):toBeNear(10.9, 0.05)
		end)

		t.it("só o Brutamontes ignora golpe leve e só o Arremessador guarda distância", function()
			t.expect(EnemyTypes.brutamontes.ignoresLightHits):toBe(true)
			t.expect(EnemyTypes.capanga.ignoresLightHits):toBe(false)
			t.expect(EnemyTypes.arremessador.preferredRange ~= nil):toBe(true)
			t.expect(EnemyTypes.capanga.preferredRange == nil):toBe(true)
		end)

		t.it("a tabela está congelada", function()
			t.expect(table.isfrozen(EnemyTypes)):toBe(true)
			t.expect(table.isfrozen(EnemyTypes.capanga)):toBe(true)
			t.expect(table.isfrozen(EnemyTypes.capanga.attack)):toBe(true)
		end)
	end)
end
