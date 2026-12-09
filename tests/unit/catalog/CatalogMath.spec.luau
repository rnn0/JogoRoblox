--!strict
-- Damage formula of one hit (story catalogo-de-poderes/002).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatalogMath = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogMath"))
local MvpCatalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))

local NOT_AWAKENED = 1.00
local AWAKENED = 1.50 -- awakenMult confirmed in design/gdd/treino-e-despertar.md

local function rarityMult(id: string): number
	for _, rarity in MvpCatalog.rarities do
		if rarity.id == id then
			return rarity.rarityMult
		end
	end
	error(`raridade {id} não está no catálogo`)
end

return function(t: TestKit.Kit)
	t.describe("abilityDamage", function()
		t.it("baseDamage 20 Insano não desperto dá 25", function()
			t.expect(CatalogMath.abilityDamage(20, rarityMult("insano"), NOT_AWAKENED)):toBe(25)
		end)

		t.it("baseDamage 20 Comum desperto dá 30, mais que o Insano não desperto", function()
			local commonAwakened = CatalogMath.abilityDamage(20, rarityMult("comum"), AWAKENED)
			local insaneAsleep = CatalogMath.abilityDamage(20, rarityMult("insano"), NOT_AWAKENED)
			t.expect(commonAwakened):toBe(30)
			t.expect(commonAwakened > insaneAsleep):toBe(true)
		end)

		t.it("baseDamage 4 Comum não desperto dá 4, nunca 0", function()
			t.expect(CatalogMath.abilityDamage(4, rarityMult("comum"), NOT_AWAKENED)):toBe(4)
		end)

		t.it("arredonda só no final: Insano desperto 37,5 vira 38", function()
			t.expect(CatalogMath.abilityDamage(20, rarityMult("insano"), AWAKENED)):toBe(38)
		end)

		t.it("dá um inteiro para cada uma das 5 raridades com baseDamage 20", function()
			local expected: { [string]: number } = { comum = 20, raro = 21, epico = 22, lendario = 24, insano = 25 }
			for id, damage in expected do
				t.expect(CatalogMath.abilityDamage(20, rarityMult(id), NOT_AWAKENED)):toBe(damage)
			end
		end)
	end)
end
