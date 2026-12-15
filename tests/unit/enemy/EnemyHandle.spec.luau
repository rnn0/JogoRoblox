--!strict
-- EnemyHandle: executes what the brain decides (story inimigos-e-ia/007).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local EnemyHandle = require(Server:WaitForChild("Enemy"):WaitForChild("EnemyHandle"))
local EnemyBrain = require(Server:WaitForChild("Enemy"):WaitForChild("EnemyBrain"))
local AttackTokens = require(Server:WaitForChild("Enemy"):WaitForChild("AttackTokens"))
local Telegraph = require(Server:WaitForChild("Combat"):WaitForChild("Telegraph"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Enemy"))
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))

local CAMP = Vector3.new(0, 0, 0)
local ID = -1

type World = {
	handle: EnemyHandle.EnemyHandle,
	brain: EnemyBrain.EnemyBrain,
	tokens: AttackTokens.AttackTokens,
	telegraph: Telegraph.Telegraph,
	calls: { string },
	moves: { Vector3 },
	players: { EnemyBrain.PlayerInfo },
	flags: { stunned: boolean, campAlerted: boolean },
	faces: { Vector3 },
	reschedules: { number? },
	pushes: { { direction: Vector3, horizontal: number, up: number } },
}

local function player(id: number, x: number): EnemyBrain.PlayerInfo
	return {
		id = id,
		position = Vector3.new(x, 0, 0),
		alive = true,
		visible = true,
		damageDealt10s = 0,
		pathBlocked = false,
	}
end

local function setup(enemyType: EnemyTypes.EnemyType?, at: Vector3?): World
	local calls: { string } = {}
	local moves: { Vector3 } = {}
	local faces: { Vector3 } = {}
	local reschedules: { number? } = {}
	local pushes: { { direction: Vector3, horizontal: number, up: number } } = {}
	local position = at or CAMP
	local tokens = AttackTokens.new({ config = Config })
	local etype = enemyType or EnemyTypes.capanga
	local brain = EnemyBrain.new({ id = ID, enemyType = etype, config = Config, tokens = tokens })
	local telegraph = Telegraph.new({
		write = function() end,
		reschedule = function(_enemy: number, endsAt: number?)
			table.insert(reschedules, endsAt)
		end,
	})
	local world: World = {
		handle = nil :: any,
		brain = brain,
		tokens = tokens,
		telegraph = telegraph,
		calls = calls,
		moves = moves,
		players = {},
		flags = { stunned = false, campAlerted = false },
		faces = faces,
		reschedules = reschedules,
		pushes = pushes,
	}
	local body: EnemyHandle.Body = {
		position = function(_self)
			return position
		end,
		cframe = function(_self)
			return CFrame.new(position)
		end,
		size = function(_self)
			return Vector3.new(3, 5, 2)
		end,
		moveTo = function(_self, target: Vector3)
			table.insert(moves, target)
			table.insert(calls, "moveTo")
		end,
		stop = function(_self)
			table.insert(calls, "stop")
		end,
		face = function(_self, direction: Vector3)
			table.insert(faces, direction)
		end,
		setAwake = function(_self, awake: boolean)
			table.insert(calls, if awake then "awake" else "asleep")
		end,
		push = function(_self, direction: Vector3, horizontal: number, up: number)
			table.insert(pushes, { direction = direction, horizontal = horizontal, up = up })
		end,
	}
	world.handle = EnemyHandle.new({
		id = ID,
		slotKey = "c1#1",
		campId = "c1",
		campPoint = CAMP,
		enemyType = etype,
		brain = brain :: any,
		body = body,
		telegraph = telegraph,
		config = Config,
		lineHeight = 6,
		perceive = function()
			return { players = world.players, campAlerted = world.flags.campAlerted, stunned = world.flags.stunned }
		end,
		onReturnStart = function()
			table.insert(calls, "returnStart")
		end,
		onArrive = function()
			table.insert(calls, "arrive")
		end,
	})
	return world
end

return function(t: TestKit.Kit)
	t.describe("EnemyHandle.areaFor", function()
		t.it("caixa: centro a `offset` à frente; esfera: diâmetro; linha: começa na origem", function()
			local origin = Vector3.new(10, 0, 0)
			local forward = Vector3.new(1, 0, 0)
			local cf, size = EnemyHandle.areaFor(EnemyTypes.capanga.attack.shape, origin, forward, 6)
			t.expect(size):toBe(Vector3.new(8, 6, 6))
			t.expect((cf.Position - Vector3.new(13, 0, 0)).Magnitude < 1e-4):toBeTruthy()
			local cf2, size2 = EnemyHandle.areaFor(EnemyTypes.brutamontes.attack.shape, origin, forward, 6)
			t.expect(size2):toBe(Vector3.new(16, 16, 16))
			t.expect(cf2.Position):toBe(origin)
			local cf3, size3 = EnemyHandle.areaFor(EnemyTypes.arremessador.attack.shape, origin, forward, 6)
			t.expect(size3):toBe(Vector3.new(3, 6, 25))
			t.expect((cf3.Position - Vector3.new(22.5, 0, 0)).Magnitude < 1e-4):toBeTruthy()
		end)
	end)

	t.describe("EnemyHandle", function()
		t.it("acordar e dormir passam para o corpo", function()
			local w = setup()
			w.handle:wake()
			w.handle:sleep()
			t.expect(table.concat(w.calls, ",")):toBe("awake,asleep")
		end)

		t.it("bodyCFrame devolve a posição e o tamanho do corpo", function()
			local w = setup(nil, Vector3.new(4, 0, 0))
			local cf, size = w.handle:bodyCFrame()
			t.expect(cf.Position):toBe(Vector3.new(4, 0, 0))
			t.expect(size):toBe(Vector3.new(3, 5, 2))
		end)

		t.it("sem ninguém por perto não faz nada", function()
			local w = setup()
			w.handle:think(0)
			t.expect(#w.calls):toBe(0)
		end)

		t.it("jogador longe do alcance: anda até ele", function()
			local w = setup()
			w.players = { player(1, 30) }
			w.handle:think(0)
			t.expect(w.calls[#w.calls]):toBe("moveTo")
			t.expect(w.moves[#w.moves]):toBe(Vector3.new(30, 0, 0))
		end)

		t.it("ao alcance com ficha: começa o aviso de 0,6 s e guarda o golpe", function()
			local w = setup(nil, Vector3.new(0, 0, 0))
			w.players = { player(1, 7) }
			w.handle:think(0)
			-- 7 studs: inside prowl range, so the first turn walks in; second turn attacks.
			w.players = { player(1, 5) }
			w.handle:think(0.2)
			local strike = w.handle:strike()
			t.expect(strike ~= nil):toBe(true)
			t.expect((strike :: EnemyHandle.Strike).damage):toBe(12)
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
			t.expect(w.brain:mode()):toBe("Attack")
			t.expect(#w.faces):toBe(1)
			t.expect(w.reschedules[#w.reschedules]):toBeNear(0.8, 1e-6)
		end)

		t.it("durante o aviso não pensa de novo; a margem depois do fim fecha o golpe", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			t.expect(w.brain:mode()):toBe("Attack")
			local count = #w.calls
			w.handle:think(0.4)
			t.expect(#w.calls):toBe(count)
			w.handle:think(0.65) -- warning ends at 0.6; margin 0.1 not yet over
			t.expect(w.brain:mode()):toBe("Attack")
			w.handle:think(0.7)
			t.expect(w.brain:mode()):toBe("Recover")
			t.expect(w.telegraph:get(ID)):toBe(nil)
			t.expect(w.tokens:held(1)):toBe(0)
			t.expect(w.handle:strike() ~= nil):toBe(true) -- defenders may still judge it
		end)

		t.it("aviso pausado (congelado) espera sem fechar o golpe", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			w.telegraph:setRate(ID, 0, 0.2)
			w.handle:think(5)
			t.expect(w.brain:mode()):toBe("Attack")
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
		end)

		t.it("tempo parado: não pensa nem anda e o aviso pausa; ao voltar, continua do mesmo ponto", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			w.handle:setTimeScale(0, 0.3) -- aviso em 50% (0,3 de 0,6)
			local count = #w.calls
			w.handle:think(5)
			t.expect(#w.calls):toBe(count)
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
			w.handle:setTimeScale(1, 5)
			local state = w.telegraph:get(ID)
			t.expect(Telegraph.progressAt(state :: Telegraph.State, 5)):toBeNear(0.5, 1e-6)
			t.expect(Telegraph.progressAt(state :: Telegraph.State, 5.3)):toBeNear(1, 1e-6)
		end)

		t.it("lento 40%: o aviso enche mais devagar", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			w.handle:setTimeScale(0.6, 0)
			local state = w.telegraph:get(ID) :: Telegraph.State
			t.expect(Telegraph.progressAt(state, 0.6)):toBeNear(0.6, 1e-6)
		end)

		t.it("atordoado no meio do aviso: cancela, solta a ficha e volta a perseguir", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			t.expect(w.tokens:held(1)):toBe(1)
			w.flags.stunned = true
			w.handle:onHit("leve", 0.1, Vector3.new(1, 0, 0))
			w.handle:think(0.3)
			t.expect(w.telegraph:get(ID)):toBe(nil)
			t.expect(w.tokens:held(1)):toBe(0)
			t.expect(w.brain:mode()):toBe("Chase")
			w.handle:think(0.5) -- still stunned: nothing happens
			t.expect(w.brain:mode()):toBe("Chase")
		end)

		t.it("aviso apagado de fora conta como golpe cortado, não como golpe feito", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			w.telegraph:stop(ID)
			w.handle:think(0.3)
			t.expect(w.brain:mode()):toBe("Chase")
		end)

		t.it("alvo além de 80 studs: avisa que voltou e, ao chegar, avisa a chegada", function()
			local w = setup(nil, Vector3.new(20, 0, 0))
			w.players = { player(1, 30) }
			w.handle:think(0)
			w.players = { player(1, 150) }
			w.handle:think(0.2)
			local joined = table.concat(w.calls, ",")
			t.expect(string.find(joined, "returnStart", 1, true) ~= nil):toBe(true)
			local near = setup(nil, Vector3.new(1, 0, 0))
			near.players = { player(1, 30) }
			near.handle:think(0)
			near.players = { player(1, 150) }
			near.handle:think(0.2)
			near.handle:think(0.4)
			t.expect(near.calls[#near.calls]):toBe("arrive")
		end)

		t.it("cleanup encerra o aviso e zera o cérebro", function()
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			w.handle:cleanup()
			t.expect(w.telegraph:get(ID)):toBe(nil)
			t.expect(w.brain:mode()):toBe("Idle")
			t.expect(w.tokens:held(1)):toBe(0)
		end)
	end)

	t.describe("EnemyHandle.onHit (cancelamento e empurrão)", function()
		-- capanga: janela de aviso longa o bastante para pegar 40% e 60%.
		local function winding(): World
			local w = setup()
			w.players = { player(1, 5) }
			w.handle:think(0)
			return w
		end
		local windup = EnemyTypes.capanga.attack.windup

		t.it("golpe leve a 40% do aviso cancela o ataque", function()
			local w = winding()
			w.flags.stunned = true
			w.handle:onHit("leve", windup * 0.4, Vector3.new(1, 0, 0))
			t.expect(w.telegraph:get(ID)):toBe(nil)
			t.expect(w.tokens:held(1)):toBe(0)
		end)

		t.it("golpe leve a 60% do aviso não cancela: o ataque sai mesmo assim", function()
			local w = winding()
			w.flags.stunned = true
			w.handle:onHit("leve", windup * 0.6, Vector3.new(1, 0, 0))
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
			w.handle:think(windup * 0.7) -- atordoado: não anda nem ataca de novo, o aviso segue
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
			w.handle:think(windup + 0.2)
			t.expect(w.telegraph:get(ID)):toBe(nil) -- o golpe terminou
			t.expect(w.tokens:held(1)):toBe(0)
		end)

		t.it("golpe pesado cancela o aviso mesmo a 90%", function()
			local w = winding()
			w.flags.stunned = true
			w.handle:onHit("pesado", windup * 0.9, Vector3.new(1, 0, 0))
			t.expect(w.telegraph:get(ID)):toBe(nil)
		end)

		t.it("leve empurra 6 para trás sem subir; pesado 90 para trás e 40 para cima", function()
			local w = winding()
			w.handle:onHit("leve", 0, Vector3.new(0, 3, -1)) -- inclinação vertical é ignorada
			t.expect(w.pushes[1].horizontal):toBe(6)
			t.expect(w.pushes[1].up):toBe(0)
			t.expect(w.pushes[1].direction.Z):toBeNear(-1, 1e-6)
			t.expect(w.pushes[1].direction.Y):toBe(0)
			w.handle:onHit("pesado", 0, Vector3.new(1, 0, 0))
			t.expect(w.pushes[2].horizontal):toBe(90)
			t.expect(w.pushes[2].up):toBe(40)
		end)

		t.it("sem reação não faz nada; direção vertical pura não empurra", function()
			local w = winding()
			w.handle:onHit("nenhuma", 0, Vector3.new(1, 0, 0))
			t.expect(#w.pushes):toBe(0)
			t.expect(w.telegraph:get(ID) ~= nil):toBe(true)
			w.handle:onHit("leve", 0, Vector3.new(0, 1, 0))
			t.expect(#w.pushes):toBe(0)
		end)

		t.it("golpe leve fora de um aviso só empurra", function()
			local w = setup()
			w.handle:onHit("leve", 0, Vector3.new(1, 0, 0))
			t.expect(#w.pushes):toBe(1)
		end)
	end)
end
