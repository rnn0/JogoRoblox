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

	t.describe("StrikeMoves.ability", function()
		local timing =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Abilities"))
		local function loadoutOf(rarityId: string, awakened: number): StrikeMoves.Loadout
			return StrikeMoves.loadout(view(rarityId, awakened), Catalog, 1) :: StrikeMoves.Loadout
		end

		t.it("Rajada: 8 golpes de 6 em 1,2 s depois de 0,1 s; só o último é pesado", function()
			local plan = StrikeMoves.ability(loadoutOf("comum", 0), "Q", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(8)
			t.expect(plan.moves[1].baseAmount):toBe(6)
			t.expect(plan.moves[1].windup):toBeNear(0.1, 0.0001)
			t.expect(plan.moves[8].windup):toBeNear(0.1 + 7 * 0.15, 0.0001)
			t.expect(plan.moves[1].reaction):toBe("nenhuma")
			t.expect(plan.moves[7].reaction):toBe("nenhuma")
			t.expect(plan.moves[8].reaction):toBe("pesado")
			t.expect(plan.cooldown):toBe(6)
			t.expect(plan.cooldownKey):toBe("espirito_punho.Q")
			t.expect(plan.firstHitAfter):toBeNear(0.1, 0.0001)
			t.expect(plan.endsAfter):toBeNear(plan.moves[8].windup, 0.0001)
		end)

		t.it("Soco Distante: um golpe pesado de 30; Insano sem despertar = 38 (37,5)", function()
			local plan = StrikeMoves.ability(loadoutOf("insano", 0), "E", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(1)
			t.expect(plan.moves[1].baseAmount):toBe(38)
			t.expect(plan.moves[1].reaction):toBe("pesado")
			t.expect(plan.moves[1].shape.kind):toBe("linha")
			t.expect(plan.endsAfter):toBe(plan.firstHitAfter)
		end)

		t.it("despertar multiplica o dano da habilidade", function()
			local plan = StrikeMoves.ability(loadoutOf("comum", 1), "E", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(plan.moves[1].baseAmount):toBe(45)
		end)

		t.it("Contra-ataque: janela de 1 s, 40 de dano, sem golpes; tecla desconhecida falha", function()
			local plan = StrikeMoves.ability(loadoutOf("comum", 0), "R", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(0)
			t.expect((plan.defense :: StrikeMoves.Defense).kind):toBe("counter")
			t.expect((plan.defense :: StrikeMoves.Defense).amount):toBe(40)
			t.expect(plan.endsAfter):toBe(1)
			t.expect(plan.cooldown):toBe(8)
			local _, other = StrikeMoves.ability(loadoutOf("comum", 0), "X", 1.5, timing)
			t.expect(other):toBe("unknown")
		end)

		t.it("Lâminas Suspensas: 5 projéteis leves de 10 em leque de 30°, sem golpe instantâneo", function()
			local blades = { power = Catalog.powers[2], rarityMult = 1, awakened = false } :: StrikeMoves.Loadout
			local plan = StrikeMoves.ability(blades, "Q", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(0)
			local projectile = plan.projectile :: any
			t.expect(projectile.count):toBe(5)
			t.expect(projectile.spreadDeg):toBe(30)
			t.expect(projectile.speed):toBe(100)
			t.expect(projectile.range):toBe(25)
			t.expect(projectile.amount):toBe(10)
			t.expect(projectile.reaction):toBe("leve")
			t.expect(projectile.pierce):toBe(false)
			t.expect(plan.firstHitAfter):toBeNear(0.15, 0.0001)
		end)

		t.it("Punho Foguete: atravessa, 28 pesado, 20 studs", function()
			local nucleo = { power = Catalog.powers[4], rarityMult = 1, awakened = false } :: StrikeMoves.Loadout
			local projectile = (StrikeMoves.ability(nucleo, "Q", 1.5, timing) :: StrikeMoves.AbilityPlan).projectile :: any
			t.expect(projectile.pierce):toBe(true)
			t.expect(projectile.amount):toBe(28)
			t.expect(projectile.reaction):toBe("pesado")
			t.expect(projectile.range):toBe(20)
		end)

		t.it("Tempo Parado congela no primeiro golpe (10 golpes de 8 em 2 s); Soco Temporal deixa lento", function()
			local tempo = { power = Catalog.powers[2], rarityMult = 1, awakened = false } :: StrikeMoves.Loadout
			local plan = StrikeMoves.ability(tempo, "R", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(10)
			t.expect(plan.moves[1].baseAmount):toBe(8)
			t.expect(plan.moves[1].effect ~= nil):toBe(true)
			t.expect((plan.moves[1].effect :: any).kind):toBe("freeze")
			t.expect((plan.moves[1].effect :: any).duration):toBe(2)
			t.expect(plan.moves[2].effect):toBe(nil)
			local slow = StrikeMoves.ability(tempo, "E", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect((slow.moves[1].effect :: any).kind):toBe("slow")
			t.expect((slow.moves[1].effect :: any).factor):toBe(0.6)
		end)

		t.it("Escudo Giratório: 4 × 6 em 2 s e escudo de 50% por 2 s", function()
			local nucleo = { power = Catalog.powers[4], rarityMult = 1, awakened = false } :: StrikeMoves.Loadout
			local plan = StrikeMoves.ability(nucleo, "E", 1.5, timing) :: StrikeMoves.AbilityPlan
			t.expect(#plan.moves):toBe(6)
			t.expect(plan.moves[1].baseAmount):toBe(4)
			local defense = plan.defense :: StrikeMoves.Defense
			t.expect(defense.kind):toBe("shield")
			t.expect(defense.reduction):toBe(0.5)
			t.expect(defense.duration):toBe(2)
		end)
	end)
end
