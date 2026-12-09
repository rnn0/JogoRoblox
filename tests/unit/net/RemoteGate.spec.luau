--!strict
-- RemoteGate steps: rate and state (story rede-e-validacao/002), format and handler
-- call (story 001). ADR-0003 §3.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local NetSchema = require(Shared:WaitForChild("NetSchema"))
local MvpCatalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local RemoteGate = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Net"):WaitForChild("RemoteGate"))

local FORMAT_POINTS = 1
local PRESS_TIME = 100.5
local ORIGIN = Vector3.new(10, 3, 20)
local AIM = Vector3.new(0, 0, -1)

type SuspicionEvent = { player: any, points: number, reason: string }

local LIMITS = { formatInvalidPoints = FORMAT_POINTS, rateAbuseFactor = 3, rateAbuseWindow = 1, rateAbusePoints = 2 }

type GateOptions = {
	now: (() -> number)?,
	state: string?, -- "none" = the player has no session
	isAlive: ((player: Player) -> boolean)?,
}

type Denial = { player: any, kind: string, payload: any }

-- A gate whose player is Loaded. Unless a clock is given, the server time moves
-- 10 s per request, so buckets are always full in tests about other steps.
local function newGate(options: GateOptions?)
	local opts: GateOptions = options or {}
	local suspicion: { SuspicionEvent } = {}
	local logs: { string } = {}
	local denials: { Denial } = {}
	local time = 0
	local gate = RemoteGate.new({
		schema = NetSchema,
		suspicion = {
			add = function(_, player: Player, points: number, reason: string)
				table.insert(suspicion, { player = player, points = points, reason = reason })
			end,
		},
		limits = LIMITS,
		log = function(message: string)
			table.insert(logs, message)
		end,
		now = opts.now or function(): number
			time += 10
			return time
		end,
		getState = function(_player: Player): string?
			if opts.state == "none" then
				return nil
			end
			return opts.state or "Loaded"
		end,
		isAlive = opts.isAlive,
		sendResult = function(player: Player, kind: string, payload: any)
			table.insert(denials, { player = player, kind = kind, payload = payload })
		end,
	})
	local player = ({ Name = "Tester" } :: any) :: Player
	return gate, player, suspicion, logs, denials
end

-- Records how a handler was called: number of arguments and the values.
local function recorder()
	local calls: { { n: number, [number]: any } } = {}
	local function handler(_player: Player, ...: any)
		table.insert(calls, table.pack(...))
	end
	return handler, calls
end

-- True if root/[area/]name exists and is of class `className`.
local function isA(root: Instance, area: string?, name: string, className: string): boolean
	local parent: Instance? = if area then root:FindFirstChild(area) else root
	local child = parent and parent:FindFirstChild(name)
	return child ~= nil and child:IsA(className)
end

local function totalPoints(events: { SuspicionEvent }): number
	local total = 0
	for _, event in events do
		total += event.points
	end
	return total
end

return function(t: TestKit.Kit)
	t.describe("RemoteGate formato", function()
		t.it("Ability com slot X é descartado e a suspeita sobe 1", function()
			local gate, player, suspicion = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.Ability", handler)

			local outcome = gate:process(player, "Combat.Ability", table.pack("X", AIM, ORIGIN, PRESS_TIME))

			t.expect(outcome):toBe("format")
			t.expect(#calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(FORMAT_POINTS)
			t.expect(suspicion[1].player):toBe(player)
		end)

		t.it("aimDir com NaN é descartado antes do handler, +1 suspeita", function()
			local gate, player, suspicion = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(Vector3.new(0 / 0, 0, 0), ORIGIN, PRESS_TIME))

			t.expect(outcome):toBe("format")
			t.expect(#calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(FORMAT_POINTS)
		end)

		t.it("aimDir de tamanho 50 é descartado", function()
			local gate, player, suspicion = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(Vector3.new(50, 0, 0), ORIGIN, PRESS_TIME))

			t.expect(outcome):toBe("format")
			t.expect(#calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(FORMAT_POINTS)
		end)

		t.it("M1 com dano a mais: o extra é ignorado e o handler recebe só os 3 do esquema", function()
			local gate, player, suspicion = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME, 9999))

			t.expect(outcome):toBe("ok")
			t.expect(#calls):toBe(1)
			t.expect(calls[1].n):toBe(3)
			t.expect(calls[1][2]):toBe(ORIGIN)
			t.expect(calls[1][3]):toBe(PRESS_TIME)
			t.expect(#suspicion):toBe(0)
		end)

		t.it("o handler recebe a mira já normalizada", function()
			local gate, player = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			gate:process(player, "Combat.M1", table.pack(Vector3.new(0, 0, -1.05), ORIGIN, PRESS_TIME))

			t.expect(calls[1][1].Magnitude):toBeNear(1, 1e-6)
		end)

		t.it("argumento faltando é formato inválido", function()
			local gate, player, suspicion = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN))

			t.expect(outcome):toBe("format")
			t.expect(#calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(FORMAT_POINTS)
		end)

		t.it("nil no meio (Instance que só existe no cliente) é formato inválido", function()
			local gate, player = newGate()
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(AIM, nil, PRESS_TIME))

			t.expect(outcome):toBe("format")
			t.expect(#calls):toBe(0)
		end)

		t.it("Roll com tipo de Fragmento que não está no catálogo é descartado", function()
			local gate, player = newGate()
			local handler, calls = recorder()
			gate:handle("Roll.Roll", handler)

			t.expect(gate:process(player, "Roll.Roll", table.pack("mundo_inventado"))):toBe("format")
			t.expect(gate:process(player, "Roll.Roll", table.pack(MvpCatalog.fragmentTypes[1].id))):toBe("ok")
			t.expect(#calls):toBe(1)
		end)
	end)

	t.describe("RemoteGate handlers", function()
		t.it("erro no handler vira 'error' no log e não derruba o servidor", function()
			local gate, player, _, logs = newGate()
			gate:handle("Net.Ping", function()
				error("falha de propósito")
			end)

			local outcome = gate:process(player, "Net.Ping", table.pack(PRESS_TIME))

			t.expect(outcome):toBe("error")
			t.expect(#logs):toBe(1)
			t.expect(string.find(logs[1], "falha de propósito", 1, true) ~= nil):toBe(true)
		end)

		t.it("erro com valor que não é texto mantém o motivo no log", function()
			local gate, player, _, logs = newGate()
			gate:handle("Net.Ping", function()
				error({ motivo = "tabela" })
			end)

			local outcome = gate:process(player, "Net.Ping", table.pack(PRESS_TIME))

			t.expect(outcome):toBe("error")
			t.expect(string.find(logs[1], "error in error handling", 1, true) == nil):toBe(true)
			t.expect(string.find(logs[1], "table", 1, true) ~= nil):toBe(true)
		end)

		t.it("ação sem handler é descartada", function()
			local gate, player = newGate()
			t.expect(gate:process(player, "Net.Ping", table.pack(PRESS_TIME))):toBe("error")
		end)

		t.it("handle recusa ação fora do esquema e handler repetido", function()
			local gate = newGate()
			local handler = recorder()
			t.expect(function()
				gate:handle("Combat.Teleporte", handler)
			end):toThrow()
			gate:handle("Combat.M1", handler)
			t.expect(function()
				gate:handle("Combat.M1", handler)
			end):toThrow()
		end)
	end)

	t.describe("RemoteGate frequência", function()
		t.it("M1 (4 fichas, 5/s): de 100 pedidos em 1 s passam no máximo 9", function()
			local clock = 0
			local gate, player = newGate({
				now = function(): number
					return clock
				end,
			})
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			for i = 1, 100 do
				clock = i / 100
				gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))
			end

			-- 4 at once + 5/s refill: never more than 9 (GDD formula 1 example).
			t.expect(#calls <= 9):toBe(true)
			t.expect(#calls >= 8):toBe(true)
		end)

		t.it("pedido barrado pela frequência não responde nem soma suspeita de formato", function()
			local gate, player, suspicion, _, denials = newGate({
				now = function(): number
					return 0
				end,
			})
			gate:handle("Combat.Dodge", (recorder()))

			local outcomes = {}
			for i = 1, 3 do
				outcomes[i] = gate:process(player, "Combat.Dodge", table.pack(AIM, PRESS_TIME))
			end

			t.expect(outcomes):toEqual({ "ok", "ok", "rate" })
			t.expect(#denials):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(0)
		end)

		t.it("mais de 3x o refillRate em 1 s soma 2 de suspeita uma vez", function()
			local gate, player, suspicion = newGate({
				now = function(): number
					return 0
				end,
			})
			gate:handle("Combat.M1", (recorder()))

			for _ = 1, 40 do
				gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))
			end

			t.expect(totalPoints(suspicion)):toBe(LIMITS.rateAbusePoints)
		end)

		t.it("no limite de 3x o refillRate (15 M1 em 1 s) não há suspeita", function()
			local gate, player, suspicion = newGate({
				now = function(): number
					return 0
				end,
			})
			gate:handle("Combat.M1", (recorder()))

			for _ = 1, 15 do
				gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))
			end

			t.expect(totalPoints(suspicion)):toBe(0)
		end)

		t.it("relógio que volta não soma pedidos antigos na janela de abuso", function()
			local clock = 100
			local gate, player, suspicion = newGate({
				now = function(): number
					return clock
				end,
			})
			gate:handle("Combat.M1", (recorder()))

			for _ = 1, 10 do
				gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))
			end
			clock = 99.5
			for _ = 1, 10 do
				gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))
			end

			t.expect(totalPoints(suspicion)):toBe(0)
		end)

		t.it("cada jogador e cada ação têm o próprio balde; forget esvazia o jogador", function()
			local gate, player = newGate({
				now = function(): number
					return 0
				end,
			})
			local other = ({ Name = "Outro" } :: any) :: Player
			gate:handle("Combat.Dodge", (recorder()))
			gate:handle("Combat.M1", (recorder()))

			gate:process(player, "Combat.Dodge", table.pack(AIM, PRESS_TIME))
			gate:process(player, "Combat.Dodge", table.pack(AIM, PRESS_TIME))

			t.expect(gate:process(player, "Combat.Dodge", table.pack(AIM, PRESS_TIME))):toBe("rate")
			t.expect(gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))):toBe("ok")
			t.expect(gate:process(other, "Combat.Dodge", table.pack(AIM, PRESS_TIME))):toBe("ok")
			gate:forget(player)
			t.expect(gate:process(player, "Combat.Dodge", table.pack(AIM, PRESS_TIME))):toBe("ok")
		end)
	end)

	t.describe("RemoteGate estado", function()
		t.it("pedido antes de Carregado é descartado sem suspeita e responde Denied", function()
			local gate, player, suspicion, _, denials = newGate({ state = "Loading" })
			local handler, calls = recorder()
			gate:handle("Combat.M1", handler)

			local outcome = gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))

			t.expect(outcome):toBe("state")
			t.expect(#calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(0)
			t.expect(#denials):toBe(1)
			t.expect(denials[1].kind):toBe("Denied")
			t.expect(denials[1].payload.action):toBe("Combat.M1")
		end)

		t.it("Net.Ping passa durante o carregamento", function()
			local gate, player = newGate({ state = "Loading" })
			local handler, calls = recorder()
			gate:handle("Net.Ping", handler)

			t.expect(gate:process(player, "Net.Ping", table.pack(PRESS_TIME))):toBe("ok")
			t.expect(#calls):toBe(1)
		end)

		t.it("jogador sem sessão ou com falha no carregamento é negado sem suspeita", function()
			for _, state in { "Failed", "Leaving", "none" } do
				local gate, player, suspicion = newGate({ state = state })
				gate:handle("Net.Ping", (recorder()))
				t.expect(gate:process(player, "Net.Ping", table.pack(PRESS_TIME))):toBe("state")
				t.expect(totalPoints(suspicion)):toBe(0)
			end
		end)

		t.it("Somente leitura nega só ações que mudam dados", function()
			local gate, player = newGate({ state = "ReadOnly" })
			gate:handle("Roll.Roll", (recorder()))
			gate:handle("Combat.M1", (recorder()))

			t.expect(gate:process(player, "Roll.Roll", table.pack(MvpCatalog.fragmentTypes[1].id))):toBe("state")
			t.expect(gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))):toBe("ok")
		end)

		t.it("jogador morto com golpe a caminho: descartado; Roll ainda passa", function()
			local gate, player, suspicion = newGate({
				isAlive = function(_player: Player): boolean
					return false
				end,
			})
			local m1, m1Calls = recorder()
			gate:handle("Combat.M1", m1)
			gate:handle("Roll.Roll", (recorder()))

			t.expect(gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, PRESS_TIME))):toBe("state")
			t.expect(gate:process(player, "Roll.Roll", table.pack(MvpCatalog.fragmentTypes[1].id))):toBe("ok")
			t.expect(#m1Calls):toBe(0)
			t.expect(totalPoints(suspicion)):toBe(0)
		end)
	end)

	t.describe("RemoteGate canais só-servidor", function()
		t.it("FireServer em State, Result ou Fx soma 1 de suspeita", function()
			local gate, player, suspicion = newGate()

			gate:rejectServerOnly(player, "Result")

			t.expect(totalPoints(suspicion)):toBe(FORMAT_POINTS)
		end)
	end)

	t.describe("RemoteGate:start", function()
		t.it("cria Remotes/<Area>/<Acao> para cada ação e o Fx não confiável", function()
			local gate = newGate()
			local parent = Instance.new("Folder")

			local root = gate:start(parent)

			t.expect(root.Parent):toBe(parent)
			for action in NetSchema.actions do
				local area, name = NetSchema.split(action)
				t.expect(isA(root, area, name, "RemoteEvent")):toBe(true)
			end
			t.expect(isA(root, nil, "State", "RemoteEvent")):toBe(true)
			t.expect(isA(root, nil, "Result", "RemoteEvent")):toBe(true)
			t.expect(isA(root, nil, "Fx", "UnreliableRemoteEvent")):toBe(true)
			parent:Destroy()
		end)
	end)

	t.describe("NetSchema", function()
		t.it("todo nome de ação é Area.Acao e tem pelo menos um argumento", function()
			for action, spec in NetSchema.actions do
				local area, name = NetSchema.split(action)
				t.expect(#area > 0 and #name > 0):toBe(true)
				t.expect(#spec.args > 0):toBe(true)
			end
		end)
	end)
end
