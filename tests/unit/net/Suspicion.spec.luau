--!strict
-- Suspicion and Log (story net-003, GDD rede-e-validacao formula 4, ADR-0003).
-- Clock, kick and log are injected.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Net = ServerScriptService:WaitForChild("Server"):WaitForChild("Net")
local Suspicion = require(Net:WaitForChild("Suspicion"))
local Log = require(Net:WaitForChild("Log"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Net"))

local EPS = 1e-9

type Kick = { player: any, message: string }

local function newSuspicion(isStudio: boolean?)
	local clock = { now = 1000 }
	local kicks: { Kick } = {}
	local logs: { string } = {}
	local suspicion = Suspicion.new({
		config = Config,
		clock = function(): number
			return clock.now
		end,
		kick = function(player: Player, message: string)
			table.insert(kicks, { player = player, message = message })
		end,
		log = function(message: string)
			table.insert(logs, message)
		end,
		isStudio = isStudio == true,
	})
	local player = ({ Name = "Tester" } :: any) :: Player
	return suspicion, player, clock, kicks, logs
end

return function(t: TestKit.Kit)
	t.describe("Suspicion", function()
		t.it("suspeita 19 com +3: desconecta com a mensagem e o log registra o motivo", function()
			local suspicion, player, _clock, kicks, logs = newSuspicion()
			suspicion:add(player, 19, "inicio")
			suspicion:add(player, 3, "movimento impossível")
			t.expect(#kicks):toBe(1)
			t.expect(kicks[1].message):toBe("Conexão instável detectada")
			t.expect(string.find(logs[#logs], "movimento impossível", 1, true) ~= nil):toBe(true)
		end)

		t.it("suspeita 12 depois de 120 s sem eventos vai a 0", function()
			local suspicion, player, clock = newSuspicion()
			suspicion:add(player, 12, "teste")
			clock.now += 120
			t.expect(suspicion:get(player)):toBeNear(0, EPS)
		end)

		t.it("a queda é proporcional ao tempo: 30 s tira 3", function()
			local suspicion, player, clock = newSuspicion()
			suspicion:add(player, 12, "teste")
			clock.now += 30
			t.expect(suspicion:get(player)):toBeNear(9, EPS)
		end)

		t.it("exatamente 20 não desconecta; 20,5 desconecta", function()
			local suspicion, player, _clock, kicks = newSuspicion()
			suspicion:add(player, 20, "limite")
			t.expect(#kicks):toBe(0)
			suspicion:add(player, 0.5, "passou")
			t.expect(#kicks):toBe(1)
		end)

		t.it("desconecta uma vez só, mesmo com mais eventos", function()
			local suspicion, player, _clock, kicks = newSuspicion()
			suspicion:add(player, 25, "a")
			suspicion:add(player, 5, "b")
			t.expect(#kicks):toBe(1)
		end)

		t.it("no Studio passar do limite só escreve no log", function()
			local suspicion, player, _clock, kicks, logs = newSuspicion(true)
			suspicion:add(player, 25, "teste")
			t.expect(#kicks):toBe(0)
			t.expect(#logs):toBe(1)
		end)

		t.it("acima da metade do limite registra em detalhe; abaixo não escreve", function()
			local suspicion, player, _clock, _kicks, logs = newSuspicion()
			suspicion:add(player, 10, "metade")
			t.expect(#logs):toBe(0)
			suspicion:add(player, 1, "acima da metade")
			t.expect(#logs):toBe(1)
		end)

		t.it("pontos inválidos (NaN, 0, negativos) são ignorados; forget zera", function()
			local suspicion, player = newSuspicion()
			suspicion:add(player, 10, "base")
			suspicion:add(player, 0 / 0, "nan")
			suspicion:add(player, -5, "negativo")
			t.expect(suspicion:get(player)):toBeNear(10, EPS)
			suspicion:add(player, 21, "depois dos inválidos")
			t.expect(suspicion:get(player)):toBeNear(31, EPS)
			suspicion:forget(player)
			suspicion:add(player, 5, "x")
			suspicion:forget(player)
			t.expect(suspicion:get(player)):toBe(0)
		end)
	end)

	t.describe("Log", function()
		t.it("guarda só os últimos eventos, do mais antigo ao mais novo", function()
			local written: { string } = {}
			local log = Log.new({
				capacity = 3,
				write = function(message: string)
					table.insert(written, message)
				end,
			})
			for i = 1, 5 do
				log:add("e" .. i)
			end
			t.expect(log:recent()):toEqual({ "e3", "e4", "e5" })
			t.expect(#written):toBe(5)
		end)

		t.it("antes de encher devolve na ordem e não repete", function()
			local log = Log.new({ capacity = 200, write = function() end })
			log:add("a")
			log:add("b")
			t.expect(log:recent()):toEqual({ "a", "b" })
		end)
	end)
end
