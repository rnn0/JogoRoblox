--!strict
-- StrikeMoves: equipped power → Move (story combate/007, Catálogo formula 1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local StrikeMoves =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("StrikeMoves"))
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Catalog"))

local function view(rarityId: string, awakened: number): { [string]: any }
	return {
		equipped = { "u1" },
		ownedPowers = {
			{ uid = "u0", powerId = "broca_espiral", rarityId = "comum" },
			{ uid = "u1", powerId = "espirito_punho", rarityId = rarityId },
		},
		mastery = { espirito_punho = { level = 1, xp = 0, awakened = awakened } },
	}
end

return function(t: TestKit.Kit)
	t.describe("StrikeMoves.loadout", function()
		t.it("acha o poder, a raridade e o despertar do slot 1", function()
			local loadout = StrikeMoves.loadout(view("insano", 1), Catalog, 1)
			t.expect(loadout ~= nil):toBe(true)
			local l = loadout :: StrikeMoves.Loadout
			t.expect(l.power.id):toBe("espirito_punho")
			t.expect(l.rarityMult):toBe(1.25)
			t.expect(l.awakened):toBe(true)
			t.expect((StrikeMoves.loadout(view("comum", 0), Catalog, 1) :: StrikeMoves.Loadout).awakened):toBe(false)
		end)

		t.it("slot vazio, uid desconhecido, poder ou raridade fora do catálogo: nil", function()
			t.expect(StrikeMoves.loadout(view("comum", 0), Catalog, 2)):toBe(nil)
			local ghost = view("comum", 0)
			ghost.equipped = { "zzz" }
			t.expect(StrikeMoves.loadout(ghost, Catalog, 1)):toBe(nil)
			local noPower = view("comum", 0)
			noPower.ownedPowers[2].powerId = "nao_existe"
			t.expect(StrikeMoves.loadout(noPower, Catalog, 1)):toBe(nil)
			t.expect(StrikeMoves.loadout(view("mitico", 0), Catalog, 1)):toBe(nil)
			t.expect(StrikeMoves.loadout({}, Catalog, 1)):toBe(nil)
		end)

		t.it("maestria ausente ou torta conta como não desperto", function()
			local v = view("comum", 0)
			v.mastery = nil
			t.expect((StrikeMoves.loadout(v, Catalog, 1) :: StrikeMoves.Loadout).awakened):toBe(false)
			v.mastery = { espirito_punho = "x" }
			t.expect((StrikeMoves.loadout(v, Catalog, 1) :: StrikeMoves.Loadout).awakened):toBe(false)
		end)
	end)

	t.describe("StrikeMoves.m1", function()
		t.it("golpes 1-3 são leves (5) e o 4º é pesado (10); Insano desperto = 8 e 19", function()
			local common = StrikeMoves.loadout(view("comum", 0), Catalog, 1) :: StrikeMoves.Loadout
			t.expect(StrikeMoves.m1(common, 1, 4, 1.5).baseAmount):toBe(5)
			t.expect(StrikeMoves.m1(common, 1, 4, 1.5).reaction):toBe("leve")
			t.expect(StrikeMoves.m1(common, 3, 4, 1.5).reaction):toBe("leve")
			local last = StrikeMoves.m1(common, 4, 4, 1.5)
			t.expect(last.baseAmount):toBe(10)
			t.expect(last.reaction):toBe("pesado")
			t.expect(last.windup):toBe(0)
			local insane = StrikeMoves.loadout(view("insano", 1), Catalog, 1) :: StrikeMoves.Loadout
			t.expect(StrikeMoves.m1(insane, 1, 4, 1.5).baseAmount):toBe(9) -- 5 × 1,25 × 1,5 = 9,375
			t.expect(StrikeMoves.m1(insane, 4, 4, 1.5).baseAmount):toBe(19) -- 18,75
		end)

		t.it("combo mais longo que a lista de dano usa o último valor", function()
			local common = StrikeMoves.loadout(view("comum", 0), Catalog, 1) :: StrikeMoves.Loadout
			t.expect(StrikeMoves.m1(common, 5, 5, 1.5).baseAmount):toBe(10)
		end)
	end)
end
