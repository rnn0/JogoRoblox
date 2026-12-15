--!strict
-- RarityOdds, CatalogPools and RollService (stories roleta/001-002, catalogo/003).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RollConfig = require(Shared:WaitForChild("Config"):WaitForChild("Roll"))
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local RarityOdds = require(Shared:WaitForChild("Roll"):WaitForChild("RarityOdds"))
local CatalogPools = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogPools"))
local RollService = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Roll"):WaitForChild("RollService"))

local function sum(chances: { [string]: number }): number
	local total = 0
	for _, value in chances do
		total += value
	end
	return total
end

-- A fake PlayerData over a plain record.
local function fakeData(record: { [string]: any })
	local applied: { any } = {}
	local data: any = {
		getView = function(_self, _player)
			return record
		end,
		applyRoll = function(_self, _player, fragmentType: string, power: any, newPity: number)
			local key = if (record.fragments[fragmentType] or 0) >= 1 then fragmentType else fragmentType .. "_pago"
			if (record.fragments[key] or 0) < 1 then
				return false
			end
			record.fragments[key] -= 1
			table.insert(record.ownedPowers, power)
			record.pityCount = newPity
			table.insert(applied, power)
			return true
		end,
		setEquipped = function(_self, _player, uids: { string })
			record.equipped = uids
			return true
		end,
	}
	return data, applied
end

local function service(record: { [string]: any }, rng: (() -> number)?, combat: boolean?)
	local data, applied = fakeData(record)
	local counter = 0
	local roller = RollService.new({
		playerData = data,
		catalog = function()
			return Catalog
		end,
		config = RollConfig,
		rng = rng or function()
			return 0.5
		end,
		newUid = function()
			counter += 1
			return `uid{counter}`
		end,
		now = function()
			return 1765000000
		end,
		inCombat = function()
			return combat == true
		end,
		luckActive = function()
			return false
		end,
	})
	return roller, applied
end

local function record(fragments: { [string]: number }?, pity: number?, owned: number?): { [string]: any }
	local powers: { any } = {}
	for i = 1, owned or 0 do
		table.insert(powers, { uid = `x{i}` })
	end
	return { fragments = fragments or { poder = 1 }, ownedPowers = powers, equipped = {}, pityCount = pity or 0 }
end

return function(t: TestKit.Kit)
	t.describe("RollConfig", function()
		t.it("os números do GDD passam na checagem", function()
			t.expect(#RollConfig.check(RollConfig)):toBe(0)
		end)
	end)

	t.describe("RarityOdds.chances", function()
		t.it("sem poção e sem garantia: 55/27/12/5/1", function()
			local c = RarityOdds.chances(0, false, RollConfig)
			t.expect(c.comum):toBeNear(0.55, 1e-9)
			t.expect(c.raro):toBeNear(0.27, 1e-9)
			t.expect(c.epico):toBeNear(0.12, 1e-9)
			t.expect(c.lendario):toBeNear(0.05, 1e-9)
			t.expect(c.insano):toBeNear(0.01, 1e-9)
		end)

		t.it("com poção: 50,5 / 29,7 / 13,2 / 5,5 / 1,1 e soma 100", function()
			local c = RarityOdds.chances(10, true, RollConfig)
			t.expect(c.comum):toBeNear(0.505, 1e-9)
			t.expect(c.raro):toBeNear(0.297, 1e-9)
			t.expect(c.epico):toBeNear(0.132, 1e-9)
			t.expect(c.lendario):toBeNear(0.055, 1e-9)
			t.expect(c.insano):toBeNear(0.011, 1e-9)
			t.expect(sum(c)):toBeNear(1, 1e-9)
		end)

		t.it("pityCount 49: só Lendário (83,33%) e Insano (16,67%), com ou sem poção", function()
			for _, luck in { false, true } do
				local c = RarityOdds.chances(49, luck, RollConfig)
				t.expect(c.lendario):toBeNear(5 / 6, 1e-9)
				t.expect(c.insano):toBeNear(1 / 6, 1e-9)
				t.expect(c.comum):toBe(0)
				t.expect(c.raro):toBe(0)
				t.expect(c.epico):toBe(0)
			end
		end)

		t.it("pityCount 48 ainda é sorteio normal", function()
			t.expect(RarityOdds.chances(48, false, RollConfig).comum):toBeNear(0.55, 1e-9)
		end)
	end)

	t.describe("RarityOdds.pick", function()
		t.it("1.000.000 de sorteios com semente fixa ficam a ±0,2 ponto da tabela", function()
			-- A fixed Park-Miller generator: same numbers on every run.
			local seed = 12345
			local function nextNumber(): number
				seed = (seed * 16807) % 2147483647
				return seed / 2147483647
			end
			local chances = RarityOdds.chances(0, false, RollConfig)
			local counts: { [string]: number } = {}
			local draws = 1000000
			for _ = 1, draws do
				local id = RarityOdds.pick(chances, RollConfig.rarityOrder, function()
					return nextNumber()
				end)
				counts[id] = (counts[id] or 0) + 1
			end
			for _, id in RollConfig.rarityOrder do
				local expected = RollConfig.baseChance[id]
				t.expect(math.abs((counts[id] or 0) / draws - expected) < 0.002):toBe(true)
			end
		end)

		t.it("os extremos do intervalo caem na primeira e na última raridade possível", function()
			local chances = RarityOdds.chances(0, false, RollConfig)
			t.expect(RarityOdds.pick(chances, RollConfig.rarityOrder, function()
				return 0
			end)):toBe("comum")
			t.expect(RarityOdds.pick(chances, RollConfig.rarityOrder, function()
				return 0.999999999
			end)):toBe("insano")
		end)
	end)

	t.describe("CatalogPools", function()
		t.it("Fragmento de Poder: 4 poderes a 25%; mundo do Espírito: 2 a 50%", function()
			local all = CatalogPools.poolFor(Catalog, "poder")
			t.expect(#all):toBe(4)
			t.expect(CatalogPools.chances(all).espirito_punho):toBeNear(0.25, 1e-9)
			local world = CatalogPools.poolFor(Catalog, "mundo_espirito")
			t.expect(#world):toBe(2)
			t.expect(CatalogPools.chances(world).espirito_tempo):toBeNear(0.5, 1e-9)
			t.expect(CatalogPools.chances(world).broca_espiral):toBe(nil)
		end)

		t.it("tipo desconhecido ou estilo sem poder ativo: conjunto vazio, sem divisão por zero", function()
			t.expect(#CatalogPools.poolFor(Catalog, "nao_existe")):toBe(0)
			t.expect((next(CatalogPools.chances({})))):toBe(nil)
			t.expect(CatalogPools.pick({}, function()
				return 0.5
			end)):toBe(nil)
		end)

		t.it("poder retirado não entra no sorteio", function()
			local copy: any = table.clone(Catalog)
			local powers: { any } = {}
			for _, power in Catalog.powers do
				local p: any = table.clone(power)
				if p.id == "espirito_punho" then
					p.active = false
				end
				table.insert(powers, p)
			end
			copy.powers = powers
			t.expect(#CatalogPools.poolFor(copy, "poder")):toBe(3)
		end)
	end)

	t.describe("RollService.roll", function()
		t.it("gasta 1 Fragmento, grava poder e garantia, equipa o primeiro poder", function()
			local rec = record({ poder = 2 })
			local roller = service(rec)
			local outcome, denied = roller:roll({}, "poder")
			t.expect(denied):toBe(nil)
			local o = outcome :: RollService.Outcome
			t.expect(o.uid):toBe("uid1")
			t.expect(rec.fragments.poder):toBe(1)
			t.expect(#rec.ownedPowers):toBe(1)
			t.expect(rec.pityCount):toBe(1)
			t.expect(rec.equipped[1]):toBe("uid1")
			-- o segundo poder não troca o equipado
			roller:roll({}, "poder")
			t.expect(rec.equipped[1]):toBe("uid1")
		end)

		t.it("garantia: com 49 sai Lendário ou Insano e zera; Lendário por sorte também zera", function()
			local rec = record({ poder = 1 }, 49)
			local outcome = service(rec):roll({}, "poder") :: any
			t.expect(outcome.rarityId == "lendario" or outcome.rarityId == "insano"):toBe(true)
			t.expect(outcome.guaranteed):toBe(true)
			t.expect(rec.pityCount):toBe(0)
			local lucky = record({ poder = 1 }, 10)
			-- rng 0.95 cai em Lendário (0.55+0.27+0.12 = 0.94 .. 0.99)
			local o2 = service(lucky, function()
				return 0.95
			end):roll({}, "poder") :: any
			t.expect(o2.rarityId):toBe("lendario")
			t.expect(lucky.pityCount):toBe(0)
			local epic = record({ poder = 1 }, 10)
			service(epic, function()
				return 0.9
			end):roll({}, "poder")
			t.expect(epic.pityCount):toBe(11)
		end)

		t.it("recusas não gastam nada: sem Fragmento, inventário 30/30, em combate, conjunto vazio", function()
			local none = record({ poder = 0 })
			local _, d1 = service(none):roll({}, "poder")
			t.expect(d1):toBe("noFragment")
			local full = record({ poder = 1 }, 0, 30)
			local _, d2 = service(full):roll({}, "poder")
			t.expect(d2):toBe("inventoryFull")
			t.expect(full.fragments.poder):toBe(1)
			local fight = record({ poder = 1 })
			local _, d3 = service(fight, nil, true):roll({}, "poder")
			t.expect(d3):toBe("inCombat")
			t.expect(fight.fragments.poder):toBe(1)
			local _, d4 = service(record({ poder = 1 })):roll({}, "tipo_que_nao_existe")
			t.expect(d4):toBe("noPower")
		end)

		t.it("inventário 29/30 deixa rolar e fica 30/30", function()
			local rec = record({ poder = 1 }, 0, 29)
			local outcome = service(rec):roll({}, "poder")
			t.expect(outcome ~= nil):toBe(true)
			t.expect(#rec.ownedPowers):toBe(30)
		end)
	end)
end
