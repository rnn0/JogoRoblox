--!strict
-- AttackTokens (story inimigos-e-ia/005, GDD rule 7).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local AttackTokens =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Enemy"):WaitForChild("AttackTokens"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Enemy"))

return function(t: TestKit.Kit)
	local function make()
		return AttackTokens.new({ config = Config })
	end

	t.describe("AttackTokens", function()
		t.it("4 capangas no mesmo jogador: só 2 ganham ficha", function()
			local tokens = make()
			local got = 0
			for enemy = 1, 4 do
				if tokens:tryTake(1, enemy) then
					got += 1
				end
			end
			t.expect(got):toBe(2)
			t.expect(tokens:held(1)):toBe(2)
		end)

		t.it("2 jogadores e 6 inimigos: até 4 atacam, 2 em cada", function()
			local tokens = make()
			local got = 0
			for enemy = 1, 6 do
				local player = if enemy % 2 == 0 then 1 else 2
				if tokens:tryTake(player, enemy) then
					got += 1
				end
			end
			t.expect(got):toBe(4)
			t.expect(tokens:held(1)):toBe(2)
			t.expect(tokens:held(2)):toBe(2)
		end)

		t.it("pedir de novo com a ficha na mão continua verdadeiro e não gasta outra", function()
			local tokens = make()
			t.expect(tokens:tryTake(1, 10)):toBe(true)
			t.expect(tokens:tryTake(1, 10)):toBe(true)
			t.expect(tokens:held(1)):toBe(1)
		end)

		t.it("a ficha fica com o inimigo até ele soltar; soltar libera a vaga", function()
			local tokens = make()
			tokens:tryTake(1, 1)
			tokens:tryTake(1, 2)
			t.expect(tokens:tryTake(1, 3)):toBe(false)
			tokens:release(1, 1)
			t.expect(tokens:tryTake(1, 3)):toBe(true)
		end)

		t.it("um inimigo com ficha de um jogador não pega ficha de outro", function()
			local tokens = make()
			tokens:tryTake(1, 1)
			t.expect(tokens:tryTake(2, 1)):toBe(false)
			t.expect(tokens:held(2)):toBe(0)
		end)

		t.it("release de outro jogador não tira a ficha", function()
			local tokens = make()
			tokens:tryTake(1, 1)
			tokens:release(2, 1)
			t.expect(tokens:held(1)):toBe(1)
		end)

		t.it("releaseEnemy (morte ou volta ao acampamento) devolve a ficha", function()
			local tokens = make()
			tokens:tryTake(1, 1)
			tokens:releaseEnemy(1)
			t.expect(tokens:held(1)):toBe(0)
			tokens:releaseEnemy(99) -- unknown: no error
		end)

		t.it("releaseAllFor libera todas as fichas do jogador e deixa as dos outros", function()
			local tokens = make()
			tokens:tryTake(1, 1)
			tokens:tryTake(1, 2)
			tokens:tryTake(2, 3)
			tokens:releaseAllFor(1)
			t.expect(tokens:held(1)):toBe(0)
			t.expect(tokens:held(2)):toBe(1)
			t.expect(tokens:tryTake(2, 1)):toBe(true)
			tokens:releaseAllFor(77) -- unknown: no error
		end)
	end)
end
