--!strict
-- DefenderQueue: the defender's wait, dodge and perfect dodge (story combate/008,
-- ADR-0001 §3). Telegraph and the queue are tested together for the freeze case.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Combat = ServerScriptService:WaitForChild("Server"):WaitForChild("Combat")
local DefenderQueue = require(Combat:WaitForChild("DefenderQueue"))
local Telegraph = require(Combat:WaitForChild("Telegraph"))
local LagCompConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LagComp"))

local ENEMY = 100
local PLAYER = 1
local OTHER = 2
local GRACE = 0.1

type Setup = {
	queue: DefenderQueue.DefenderQueue,
	hits: { string },
	perfects: { number },
	dodges: { [number]: number },
	inArea: { [number]: boolean },
	victims: { number },
	--- A counter-attack swallows the strike.
	swallow: boolean,
	counters: { string },
}

local function setup(): Setup
	local s: Setup = {
		queue = nil :: any,
		hits = {},
		perfects = {},
		dodges = {},
		inArea = { [PLAYER] = true, [OTHER] = true },
		victims = { PLAYER },
		swallow = false,
		counters = {},
	}
	s.queue = DefenderQueue.new({
		config = LagCompConfig,
		victims = function(): { number }
			return s.victims
		end,
		grace = function(): number
			return GRACE
		end,
		dodgeTime = function(playerId: number): number?
			return s.dodges[playerId]
		end,
		inArea = function(_enemy: number, playerId: number): boolean
			return s.inArea[playerId] == true
		end,
		hit = function(enemy: number, playerId: number, strikeTime: number)
			table.insert(s.hits, `{enemy}>{playerId}@{strikeTime}`)
		end,
		counter = function(enemy: number, playerId: number, strikeTime: number): boolean
			table.insert(s.counters, `{enemy}>{playerId}@{strikeTime}`)
			return s.swallow
		end,
		perfectDodge = function(playerId: number)
			table.insert(s.perfects, playerId)
		end,
	})
	return s
end

return function(t: TestKit.Kit)
	t.describe("DefenderQueue decisão", function()
		t.it("o dano sai só em T + espera, nem antes nem duas vezes", function()
			local s = setup()
			s.queue:scheduleEnd(ENEMY, 10)

			s.queue:step(9.99)
			s.queue:step(10)
			s.queue:step(10.09)
			t.expect(#s.hits):toBe(0)
			s.queue:step(10.1)
			t.expect(#s.hits):toBe(1)
			s.queue:step(11)
			t.expect(#s.hits):toBe(1)
			t.expect(s.queue:pending()):toBe(0)
		end)

		t.it("esquiva 0,10 s antes do fim: sem dano e PERFEITA", function()
			local s = setup()
			s.dodges[PLAYER] = 9.9
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)

			t.expect(#s.hits):toBe(0)
			t.expect(#s.perfects):toBe(1)
			t.expect(s.perfects[1]):toBe(PLAYER)
		end)

		t.it("esquiva 0,30 s antes: sem dano, mas não é perfeita", function()
			local s = setup()
			s.dodges[PLAYER] = 9.7
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)

			t.expect(#s.hits):toBe(0)
			t.expect(#s.perfects):toBe(0)
		end)

		t.it("um golpe que não ia acertar não dá esquiva perfeita", function()
			local s = setup()
			s.dodges[PLAYER] = 9.9
			s.inArea[PLAYER] = false
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)

			t.expect(#s.hits):toBe(0)
			t.expect(#s.perfects):toBe(0)
		end)

		t.it("esquiva chegando até 0,03 s depois do fim ainda vale; 0,05 s depois não", function()
			local s = setup()
			s.dodges[PLAYER] = 10.02
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)
			t.expect(#s.hits):toBe(0)

			local late = setup()
			late.dodges[PLAYER] = 10.05
			late.queue:scheduleEnd(ENEMY, 10)
			late.queue:step(10.2)
			t.expect(#late.hits):toBe(1)
		end)

		t.it("esquiva que já acabou (mais de 0,4 s antes) não protege", function()
			local s = setup()
			s.dodges[PLAYER] = 9.5
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)
			t.expect(#s.hits):toBe(1)
		end)

		t.it("cada jogador tem a sua decisão; quem esquivou não impede o outro de levar o golpe", function()
			local s = setup()
			s.victims = { PLAYER, OTHER }
			s.dodges[PLAYER] = 9.9
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.2)

			t.expect(#s.hits):toBe(1)
			t.expect(s.hits[1]):toBe(`{ENEMY}>{OTHER}@10`)
			t.expect(#s.perfects):toBe(1)
		end)

		t.it("vários golpes vencidos no mesmo passo saem na ordem do tempo", function()
			local s = setup()
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:scheduleEnd(ENEMY + 1, 9)
			s.queue:step(11)

			t.expect(s.hits[1]):toBe(`{ENEMY + 1}>{PLAYER}@9`)
			t.expect(s.hits[2]):toBe(`{ENEMY}>{PLAYER}@10`)
		end)

		t.it("ninguém na área no fim do aviso: nada acontece", function()
			local s = setup()
			s.victims = {}
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(11)
			t.expect(#s.hits):toBe(0)
			t.expect(s.queue:pending()):toBe(0)
		end)
	end)

	t.describe("DefenderQueue reagendar", function()
		t.it("agendar o fim de novo troca o anterior", function()
			local s = setup()
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:scheduleEnd(ENEMY, 14)
			s.queue:step(11)
			t.expect(#s.hits):toBe(0)
			s.queue:step(14.1)
			t.expect(#s.hits):toBe(1)
		end)

		t.it("cancelEnd (aviso pausado) impede o golpe", function()
			local s = setup()
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:cancelEnd(ENEMY)
			s.queue:step(20)
			t.expect(#s.hits):toBe(0)
		end)

		t.it("uma decisão já na espera do defensor não é cancelada nem muda", function()
			local s = setup()
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.05) -- the end passed: the decision waits for 10.1
			s.queue:cancelEnd(ENEMY)
			s.queue:scheduleEnd(ENEMY, 30)
			s.queue:step(10.1)
			t.expect(#s.hits):toBe(1)
			t.expect(s.hits[1]):toBe(`{ENEMY}>{PLAYER}@10`)
		end)

		t.it("aviso a 50% congelado por 2 s: continua de 50% e o golpe sai no novo fim", function()
			local s = setup()
			local telegraph = Telegraph.new({
				write = function() end,
				reschedule = function(enemy: number, endsAt: number?)
					if endsAt == nil then
						s.queue:cancelEnd(enemy)
					else
						s.queue:scheduleEnd(enemy, endsAt)
					end
				end,
			})
			telegraph:start(
				ENEMY,
				{ shape = "caixa", cframe = CFrame.new(0, 0, 0), size = Vector3.new(1, 1, 1), duration = 2 },
				10
			)
			telegraph:setRate(ENEMY, 0, 11) -- 50%, frozen
			s.queue:step(12.5) -- the original end (12) passed without a strike
			t.expect(#s.hits):toBe(0)
			telegraph:setRate(ENEMY, 1, 13) -- thaws: 1 s left
			s.queue:step(13.9)
			t.expect(#s.hits):toBe(0)
			s.queue:step(14.1)
			t.expect(#s.hits):toBe(1)
			t.expect(s.hits[1]):toBe(`{ENEMY}>{PLAYER}@14`)
		end)

		t.it("contra-ataque ativo engole o golpe; sem ele o golpe acerta", function()
			local s = setup()
			s.swallow = true
			s.queue:scheduleEnd(ENEMY, 10)
			s.queue:step(10.1)
			t.expect(#s.counters):toBe(1)
			t.expect(#s.hits):toBe(0)
			local s2 = setup()
			s2.queue:scheduleEnd(ENEMY, 10)
			s2.queue:step(10.1)
			t.expect(#s2.hits):toBe(1)
		end)
	end)
end
