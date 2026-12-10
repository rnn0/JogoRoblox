--!strict
-- RttEstimator and PingService (story combate/001, ADR-0001 §1). Clock, sending and
-- the engine ping are injected.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Combat = ServerScriptService:WaitForChild("Server"):WaitForChild("Combat")
local RttEstimator = require(Combat:WaitForChild("RttEstimator"))
local PingService = require(Combat:WaitForChild("PingService"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LagComp"))

local EPS = 1e-9

type Sent = { player: any, serverTime: number }

-- A PingService whose clock is `clock.now`, recording what it sends.
local function newService(networkPing: number?)
	local clock = { now = 0 }
	local sent: { Sent } = {}
	local player = ({ Name = "Tester" } :: any) :: Player
	local service = PingService.new({
		config = Config,
		now = function(): number
			return clock.now
		end,
		getPlayers = function(): { Player }
			return { player }
		end,
		send = function(target: Player, serverTime: number)
			table.insert(sent, { player = target, serverTime = serverTime })
		end,
		networkPing = function(_player: Player): number?
			return networkPing
		end,
	})
	return service, player, clock, sent
end

-- Pings once at `at` and echoes back `rtt` seconds later.
local function roundTrip(service: any, player: Player, clock: { now: number }, at: number, rtt: number)
	clock.now = at
	service:step()
	clock.now = at + rtt
	service:onEcho(player, at)
end

return function(t: TestKit.Kit)
	t.describe("RttEstimator", function()
		t.it("sem amostra vale 0; a primeira amostra vira o valor", function()
			local estimator = RttEstimator.new(Config.rttAlpha, Config.rttMaxSample)
			t.expect(estimator:get()):toBe(0)
			estimator:addSample(0.1)
			t.expect(estimator:get()):toBeNear(0.1, EPS)
		end)

		t.it("média móvel com peso 0,2", function()
			local estimator = RttEstimator.new(Config.rttAlpha, Config.rttMaxSample)
			estimator:addSample(0.1)
			estimator:addSample(0.2)
			t.expect(estimator:get()):toBeNear(0.12, EPS)
		end)

		t.it("ignora amostra negativa, NaN ou acima do máximo", function()
			local estimator = RttEstimator.new(Config.rttAlpha, Config.rttMaxSample)
			estimator:addSample(0.1)
			estimator:addSample(-1)
			estimator:addSample(0 / 0)
			estimator:addSample(Config.rttMaxSample + 1)
			t.expect(estimator:get()):toBeNear(0.1, EPS)
		end)
	end)

	t.describe("PingService", function()
		t.it("manda Ping a cada pingInterval, não a cada quadro", function()
			local service, _player, clock, sent = newService(nil)
			clock.now = 100
			service:step()
			clock.now = 101
			service:step()
			clock.now = 100 + Config.pingInterval
			service:step()
			t.expect(#sent):toBe(2)
			t.expect(sent[1].serverTime):toBe(100)
		end)

		t.it("eco de 0,6 s no servidor publicado com GetNetworkPing 0,05: rtt usado ≤ 0,15", function()
			local service, player, clock = newService(0.05)
			roundTrip(service, player, clock, 0, 0) -- first ping only starts the warm-up
			roundTrip(service, player, clock, Config.rttWarmup + 1, 0.6)
			t.expect(service:getRtt(player) <= 0.15 + EPS):toBe(true)
		end)

		t.it("no Studio (ping 0) o eco conta inteiro", function()
			local service, player, clock = newService(0)
			roundTrip(service, player, clock, 0, 0)
			roundTrip(service, player, clock, Config.rttWarmup + 1, 0.2)
			t.expect(service:getRtt(player)):toBeNear(0.2, EPS)
		end)

		t.it("eco durante o aquecimento depois de entrar é ignorado", function()
			local service, player, clock = newService(nil)
			roundTrip(service, player, clock, 0, 3)
			t.expect(service:getRtt(player)):toBe(0)
		end)

		t.it("só vale o eco do último serverTime mandado, e uma vez só", function()
			local service, player, clock = newService(nil)
			roundTrip(service, player, clock, 0, 0)
			local at = Config.rttWarmup + 1
			clock.now = at
			service:step()
			clock.now = at + 0.1
			service:onEcho(player, at - 1) -- invented time
			t.expect(service:getRtt(player)):toBe(0)
			service:onEcho(player, at)
			clock.now = at + 0.5
			service:onEcho(player, at) -- repeated echo, later: must not count
			t.expect(service:getRtt(player)):toBeNear(0.1, EPS)
		end)

		t.it("forget apaga o jogador", function()
			local service, player, clock = newService(nil)
			roundTrip(service, player, clock, 0, 0)
			roundTrip(service, player, clock, Config.rttWarmup + 1, 0.2)
			service:forget(player)
			t.expect(service:getRtt(player)):toBe(0)
		end)
		t.it("depois do forget, o jogador que ainda aparece na lista não recebe Ping", function()
			local service, player, clock, sent = newService(nil)
			clock.now = 0
			service:step()
			service:forget(player)
			clock.now = Config.pingInterval
			service:step()
			t.expect(#sent):toBe(1)
			t.expect(service:getRtt(player)):toBe(0)
		end)
	end)
end
