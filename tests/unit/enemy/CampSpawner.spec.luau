--!strict
-- CampSpawner (story inimigos-e-ia/006, GDD rules 9-11).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local CampSpawner =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Enemy"):WaitForChild("CampSpawner"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Enemy"))

return function(t: TestKit.Kit)
	local origin = Vector3.new(0, 0, 0)

	local function camp(size: number): CampSpawner.Camp
		local slots: { CampSpawner.Slot } = {}
		for i = 1, size do
			table.insert(slots, { enemyType = "capanga", position = Vector3.new(i * 3, 0, 0) })
		end
		return { id = "c1", position = origin, slots = slots }
	end

	local function setup(size: number, room: boolean?)
		local state = { room = if room == nil then true else room }
		local spawner = CampSpawner.new({
			camps = { camp(size) },
			config = Config,
			hasRoom = function()
				return state.room
			end,
		})
		return spawner, state
	end

	local function fighters(n: number, at: Vector3?): { CampSpawner.PlayerView }
		local list: { CampSpawner.PlayerView } = {}
		for _ = 1, n do
			table.insert(list, { position = at or Vector3.new(0, 0, 20), inCombat = true })
		end
		return list
	end

	t.describe("CampSpawner nascimento e renascer", function()
		t.it("no primeiro passo todos os pontos nascem, mesmo com jogador em cima", function()
			local spawner = setup(4)
			local requests = spawner:step(0, { { position = Vector3.new(3, 0, 0), inCombat = false } })
			t.expect(#requests):toBe(4)
			t.expect(spawner:isAlive("c1#1")):toBe(true)
			t.expect(#spawner:step(1, {})):toBe(0)
		end)

		t.it("morto renasce em 15 s sem ninguém a 15 studs; antes disso não", function()
			local spawner = setup(1)
			spawner:step(0, {})
			spawner:markDead("c1#1", 10)
			t.expect(#spawner:step(24.9, {})):toBe(0)
			local again = spawner:step(25, {})
			t.expect(#again):toBe(1)
			t.expect(again[1].enemyType):toBe("capanga")
			t.expect(again[1].position):toBe(Vector3.new(3, 0, 0))
		end)

		t.it("jogador a 10 studs do ponto: espera; saiu, renasce", function()
			local spawner = setup(1)
			spawner:step(0, {})
			spawner:markDead("c1#1", 0)
			local near = { { position = Vector3.new(3, 0, 10), inCombat = false } }
			t.expect(#spawner:step(20, near)):toBe(0)
			t.expect(#spawner:step(21, {})):toBe(1)
		end)

		t.it("jogador exatamente a 15 studs não atrapalha", function()
			local spawner = setup(1)
			spawner:step(0, {})
			spawner:markDead("c1#1", 0)
			local edge = { { position = Vector3.new(3, 0, 15), inCombat = false } }
			t.expect(#spawner:step(15, edge)):toBe(1)
		end)

		t.it("a altura não conta na distância até o ponto", function()
			local spawner = setup(1)
			spawner:step(0, {})
			spawner:markDead("c1#1", 0)
			local above = { { position = Vector3.new(3, 40, 5), inCombat = false } }
			t.expect(#spawner:step(15, above)):toBe(0)
		end)

		t.it("queda do mapa: abaixo de killY conta como morte e renasce no ponto", function()
			t.expect(CampSpawner.fellOff(Vector3.new(0, -101, 0), Config)):toBe(true)
			t.expect(CampSpawner.fellOff(Vector3.new(0, -100, 0), Config)):toBe(false)
			local spawner = setup(1)
			spawner:step(0, {})
			spawner:markDead("c1#1", 5)
			local again = spawner:step(20, {})
			t.expect(again[1].position):toBe(Vector3.new(3, 0, 0))
		end)

		t.it("markDead de chave desconhecida não dá erro", function()
			local spawner = setup(1)
			spawner:markDead("nada", 0)
			t.expect(spawner:isAlive("nada")):toBe(false)
		end)
	end)

	t.describe("CampSpawner escala por jogadores", function()
		t.it("2 jogadores lutando: nenhum extra; 3 jogadores: 1 extra", function()
			local spawner = setup(4)
			t.expect(spawner:wantedExtras("c1", fighters(2))):toBe(0)
			t.expect(spawner:wantedExtras("c1", fighters(3))):toBe(1)
		end)

		t.it("5 jogadores em combate perto, acampamento de 4: depois de morrer tem 7 (4 + 3)", function()
			local spawner = setup(4)
			local players = fighters(5)
			local first = spawner:step(0, players)
			t.expect(#first):toBe(7)
			for _, request in first do
				spawner:markDead(request.slotKey, 0)
			end
			t.expect(#spawner:step(15, {})):toBe(4) -- sem luta, só os 4 fixos
			spawner = setup(4)
			spawner:step(0, {})
			for i = 1, 4 do
				spawner:markDead("c1#" .. i, 0)
			end
			t.expect(#spawner:step(15, players)):toBe(7)
		end)

		t.it("10 jogadores: o limite de extras é 3", function()
			local spawner = setup(4)
			t.expect(spawner:wantedExtras("c1", fighters(10))):toBe(3)
		end)

		t.it("jogador fora de combate ou longe (além de aggroRange) não conta", function()
			local spawner = setup(4)
			local players = fighters(2)
			table.insert(players, { position = Vector3.new(0, 0, 20), inCombat = false })
			table.insert(players, { position = Vector3.new(0, 0, 41), inCombat = true })
			t.expect(spawner:wantedExtras("c1", players)):toBe(0)
			table.insert(players, { position = Vector3.new(0, 0, 40), inCombat = true })
			t.expect(spawner:wantedExtras("c1", players)):toBe(1)
		end)

		t.it("com o limite de acordados cheio, extras não nascem mas os fixos sim", function()
			local spawner = setup(2, false)
			local requests = spawner:step(0, fighters(5))
			t.expect(#requests):toBe(2)
			for _, request in requests do
				t.expect(request.isExtra):toBe(false)
			end
		end)

		t.it("extras nascem quando abre espaço e usam o tipo e o ponto dos fixos em rodízio", function()
			local spawner, state = setup(2, false)
			spawner:step(0, fighters(4))
			state.room = true
			local extras = spawner:step(1, fighters(4))
			t.expect(#extras):toBe(2)
			t.expect(extras[1].isExtra):toBe(true)
			t.expect(extras[1].position):toBe(Vector3.new(3, 0, 0))
			t.expect(extras[2].position):toBe(Vector3.new(6, 0, 0))
		end)

		t.it("o extra que morreu não renasce depois que a luta acabou", function()
			local spawner = setup(2)
			local first = spawner:step(0, fighters(3))
			t.expect(#first):toBe(3)
			spawner:markDead("c1+1", 0)
			t.expect(#spawner:step(15, {})):toBe(0)
		end)

		t.it("acampamento sem pontos não gera nada e não dá erro", function()
			local spawner = CampSpawner.new({
				camps = { { id = "vazio", position = origin, slots = {} } },
				config = Config,
				hasRoom = function()
					return true
				end,
			})
			t.expect(#spawner:step(0, fighters(5))):toBe(0)
			t.expect(spawner:wantedExtras("nenhum", fighters(5))):toBe(0)
		end)
	end)
end
