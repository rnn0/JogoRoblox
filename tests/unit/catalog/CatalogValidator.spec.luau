--!strict
-- Catalog validation and damage budget (story catalogo-de-poderes/001).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local CatalogValidator = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogValidator"))
local MvpCatalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))

type Catalog = CatalogTypes.Catalog

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

-- A fresh copy of the MVP catalog each test can break without touching the others.
local function freshCatalog(): Catalog
	return deepCopy(MvpCatalog)
end

local function hasError(catalog: Catalog, fragment: string): boolean
	local result = CatalogValidator.validate(catalog)
	if result.ok then
		return false
	end
	for _, message in result.errors do
		if string.find(message, fragment, 1, true) then
			return true
		end
	end
	return false
end

return function(t: TestKit.Kit)
	t.describe("catálogo do MVP", function()
		t.it("é válido e não dá nenhum erro", function()
			local result = CatalogValidator.validate(freshCatalog())
			t.expect(result.errors):toEqual({})
			t.expect(result.ok):toBe(true)
		end)

		t.it("tem 2 estilos, 4 poderes, 12 habilidades e 5 raridades", function()
			local catalog = freshCatalog()
			local abilityCount = 0
			for _, power in catalog.powers do
				abilityCount += #power.abilities
			end
			t.expect(#catalog.styles):toBe(2)
			t.expect(#catalog.powers):toBe(4)
			t.expect(abilityCount):toBe(12)
			t.expect(#catalog.rarities):toBe(5)
		end)

		t.it("não tem aviso: todo poder ativo tem forma de Despertar", function()
			t.expect(CatalogValidator.validate(freshCatalog()).warnings):toEqual({})
		end)
	end)

	t.describe("orçamento de dano (fórmula 3)", function()
		t.it("todo poder ativo fica entre 36 e 44 de dano por segundo", function()
			local catalog = freshCatalog()
			t.expect(CatalogValidator.checkBudget(catalog)):toEqual({})
			for _, power in catalog.powers do
				local dps = CatalogValidator.powerDps(power, catalog.budget)
				t.expect(dps >= 36 and dps <= 44):toBe(true)
			end
		end)

		t.it("calcula o Guardião de Punho como 39,8 por segundo", function()
			local catalog = freshCatalog()
			t.expect(CatalogValidator.powerDps(catalog.powers[1], catalog.budget)):toBeNear(39.8, 0.05)
		end)

		t.it("aceita exatamente 36 e 44 e recusa 35,9 e 44,1", function()
			local budget = freshCatalog().budget
			t.expect(CatalogValidator.isWithinBudget(36, budget)):toBe(true)
			t.expect(CatalogValidator.isWithinBudget(44, budget)):toBe(true)
			t.expect(CatalogValidator.isWithinBudget(35.9, budget)):toBe(false)
			t.expect(CatalogValidator.isWithinBudget(44.1, budget)):toBe(false)
		end)

		t.it("aponta um poder que passou do orçamento", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[1].baseDamage = 20
			local problems = CatalogValidator.checkBudget(catalog)
			t.expect(#problems):toBe(1)
			t.expect(string.find(problems[1], "espirito_punho", 1, true) ~= nil):toBe(true)
		end)

		t.it("ignora um poder retirado do jogo", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[1].baseDamage = 20
			catalog.powers[1].active = false
			t.expect(CatalogValidator.checkBudget(catalog)):toEqual({})
		end)
	end)

	t.describe("valores fora do intervalo recusam o catálogo", function()
		t.it("recusa uma habilidade com cooldown 0", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[1].cooldown = 0
			t.expect(hasError(catalog, "cooldown")):toBe(true)
		end)

		t.it("recusa cooldown 1,9 e aceita cooldown 2", function()
			local slow = freshCatalog()
			slow.powers[1].abilities[1].cooldown = 1.9
			t.expect(hasError(slow, "cooldown")):toBe(true)

			local limit = freshCatalog()
			limit.powers[1].abilities[1].cooldown = 2
			t.expect(CatalogValidator.validate(limit).ok):toBe(true)
		end)

		t.it("recusa baseDamage 0 e negativo", function()
			local zero = freshCatalog()
			zero.powers[2].abilities[2].baseDamage = 0
			t.expect(hasError(zero, "baseDamage")):toBe(true)

			local negative = freshCatalog()
			negative.powers[2].m1.comboDamage[1] = -5
			t.expect(CatalogValidator.validate(negative).ok):toBe(false)
		end)

		t.it("recusa rollWeight 0", function()
			local catalog = freshCatalog()
			catalog.powers[3].rollWeight = 0
			t.expect(hasError(catalog, "rollWeight")):toBe(true)
		end)

		t.it("recusa uma raridade sem cor", function()
			local catalog = freshCatalog()
			catalog.rarities[2].color = ""
			t.expect(hasError(catalog, "sem cor")):toBe(true)
		end)

		t.it("recusa rarityMult 0", function()
			local catalog = freshCatalog()
			catalog.rarities[1].rarityMult = 0
			t.expect(hasError(catalog, "rarityMult")):toBe(true)
		end)

		t.it("recusa NaN no lugar de um número", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[2].baseDamage = 0 / 0
			t.expect(hasError(catalog, "baseDamage")):toBe(true)
		end)
	end)

	t.describe("estrutura", function()
		t.it("recusa um catálogo vazio", function()
			local catalog = freshCatalog()
			catalog.styles = {}
			catalog.powers = {}
			catalog.rarities = {}
			catalog.fragmentTypes = {}
			local result = CatalogValidator.validate(catalog)
			t.expect(result.ok):toBe(false)
			t.expect(#result.errors >= 4):toBe(true)
		end)

		t.it("recusa um catálogo sem raridades", function()
			local catalog = freshCatalog()
			catalog.rarities = {}
			t.expect(hasError(catalog, "sem raridades")):toBe(true)
		end)

		t.it("recusa id repetido", function()
			local catalog = freshCatalog()
			catalog.powers[2].id = catalog.powers[1].id
			t.expect(hasError(catalog, "id repetido")):toBe(true)
		end)

		t.it("recusa um poder de um estilo que não existe", function()
			local catalog = freshCatalog()
			catalog.powers[1].styleId = "fantasma"
			t.expect(hasError(catalog, "fantasma")):toBe(true)
		end)

		t.it("recusa um Fragmento de mundo de um estilo que não existe", function()
			local catalog = freshCatalog()
			catalog.fragmentTypes[2].styleId = "fantasma"
			t.expect(hasError(catalog, "fantasma")):toBe(true)
		end)

		t.it("recusa habilidade de dano sem área de acerto", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[1].shape = nil
			t.expect(hasError(catalog, "área de acerto")):toBe(true)
		end)

		t.it("aceita o contra-ataque sem área de acerto", function()
			local catalog = freshCatalog()
			t.expect(catalog.powers[1].abilities[3].shape):toBe(nil)
			t.expect(CatalogValidator.validate(catalog).ok):toBe(true)
		end)

		t.it("recusa um poder sem as 3 habilidades", function()
			local catalog = freshCatalog()
			table.remove(catalog.powers[1].abilities, 3)
			t.expect(hasError(catalog, "exatamente")):toBe(true)
		end)

		t.it("recusa a tecla errada numa habilidade", function()
			local catalog = freshCatalog()
			catalog.powers[1].abilities[1].key = "E"
			t.expect(hasError(catalog, "tecla")):toBe(true)
		end)
	end)

	t.describe("avisos", function()
		t.it("avisa, sem recusar, um poder ativo sem forma de Despertar", function()
			local catalog = freshCatalog()
			catalog.powers[4].awakenForms = {}
			local result = CatalogValidator.validate(catalog)
			t.expect(result.ok):toBe(true)
			t.expect(#result.warnings):toBe(1)
			t.expect(string.find(result.warnings[1], "broca_nucleo", 1, true) ~= nil):toBe(true)
		end)

		t.it("não avisa de um poder retirado do jogo", function()
			local catalog = freshCatalog()
			catalog.powers[4].awakenForms = {}
			catalog.powers[4].active = false
			t.expect(CatalogValidator.validate(catalog).warnings):toEqual({})
		end)
	end)
end
