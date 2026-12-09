--!strict
-- CatalogStore keeps the last valid catalog (story catalogo-de-poderes/001).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local CatalogStore = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogStore"))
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

local function newStore()
	local errors: { string } = {}
	local warnings: { string } = {}
	local store = CatalogStore.new({
		reportError = function(message: string)
			table.insert(errors, message)
		end,
		reportWarning = function(message: string)
			table.insert(warnings, message)
		end,
	})
	return store, errors, warnings
end

return function(t: TestKit.Kit)
	t.describe("CatalogStore", function()
		t.it("começa vazio", function()
			local store = newStore()
			t.expect(store:get()):toBe(nil)
		end)

		t.it("aceita o catálogo do MVP sem nenhum erro no log", function()
			local store, errors = newStore()
			t.expect(store:load(MvpCatalog)):toBe(true)
			t.expect(store:get()):toBe(MvpCatalog)
			t.expect(errors):toEqual({})
		end)

		t.it("recusa um catálogo novo inválido e mantém o anterior", function()
			local store, errors = newStore()
			store:load(MvpCatalog)

			local broken: Catalog = deepCopy(MvpCatalog)
			broken.powers[1].abilities[1].cooldown = 0
			t.expect(store:load(broken)):toBe(false)

			t.expect(store:get()):toBe(MvpCatalog)
			t.expect(#errors >= 1):toBe(true)
			t.expect(string.find(errors[1], "cooldown", 1, true) ~= nil):toBe(true)
		end)

		t.it("recusa um primeiro catálogo inválido e continua vazio", function()
			local store, errors = newStore()
			local broken: Catalog = deepCopy(MvpCatalog)
			broken.rarities = {}
			t.expect(store:load(broken)):toBe(false)
			t.expect(store:get()):toBe(nil)
			t.expect(#errors >= 1):toBe(true)
		end)

		t.it("troca pelo catálogo novo quando ele é válido", function()
			local store = newStore()
			store:load(MvpCatalog)
			local updated: Catalog = deepCopy(MvpCatalog)
			updated.powers[1].rollWeight = 2
			t.expect(store:load(updated)):toBe(true)
			t.expect(store:get()):toBe(updated)
		end)

		t.it("congela o catálogo aceito para ninguém mudar depois", function()
			local store = newStore()
			local catalog: Catalog = deepCopy(MvpCatalog)
			store:load(catalog)
			t.expect(table.isfrozen(catalog)):toBe(true)
			t.expect(table.isfrozen(catalog.powers[1].abilities[1])):toBe(true)
			t.expect(function()
				catalog.powers[1].rollWeight = 99
			end):toThrow()
		end)

		t.it("manda os avisos para o log sem recusar o catálogo", function()
			local store, errors, warnings = newStore()
			local catalog: Catalog = deepCopy(MvpCatalog)
			catalog.powers[1].awakenForms = {}
			t.expect(store:load(catalog)):toBe(true)
			t.expect(errors):toEqual({})
			t.expect(#warnings):toBe(1)
		end)
	end)
end
