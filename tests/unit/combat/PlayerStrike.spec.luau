--!strict
-- PlayerStrike: from the request to the damage (story combate/007, ADR-0001 §2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Combat = ServerScriptService:WaitForChild("Server"):WaitForChild("Combat")
local PlayerStrike = require(Combat:WaitForChild("PlayerStrike"))
local LagConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LagComp"))

local EAST = Vector3.new(1, 0, 0)
local SHAPE = { kind = "caixa" :: "caixa", size = Vector3.new(5, 5, 6), offset = 7 }

type Call = {
	attacker: number?,
	target: number,
	base: number,
	reaction: "leve" | "pesado" | "nenhuma",
	hitTime: number,
	fromPlayer: boolean,
}
type Query = { viewTime: number, origin: Vector3, aimDir: Vector3 }

type Rig = {
	strike: PlayerStrike.PlayerStrike,
	calls: { Call },
	queries: { Query },
	hits: { PlayerStrike.HitInfo },
	effects: { string },
	alive: { [number]: boolean },
	rtt: { value: number },
	targets: { number },
	blocked: { [number]: boolean },
}

local function move(windup: number, reaction: ("leve" | "pesado" | "nenhuma")?): PlayerStrike.Move
	return { abilityId = nil, shape = SHAPE, baseAmount = 5, reaction = reaction or "leve", windup = windup }
end

local function setup(maxPending: number?): Rig
	local rig: Rig = {
		strike = nil :: any,
		calls = {},
		queries = {},
		hits = {},
		effects = {},
		alive = { [1] = true },
		rtt = { value = 0 },
		targets = { -1 },
		blocked = {},
	}
	rig.strike = PlayerStrike.new({
		lag = LagConfig,
		maxPending = maxPending or 3,
		hitQuery = {
			query = function(_self, area, origin, viewTime, _candidates)
				table.insert(rig.queries, { viewTime = viewTime, origin = origin, aimDir = area.aimDir })
				return rig.targets
			end,
		},
		damage = {
			apply = function(_self, hit)
				table.insert(rig.calls, {
					attacker = hit.attacker,
					target = hit.target,
					base = hit.baseAmount,
					reaction = hit.reaction,
					hitTime = hit.hitTime,
					fromPlayer = hit.fromPlayer,
				})
				local blocked: "dead"? = if rig.blocked[hit.target] then "dead" else nil
				return {
					applied = if blocked then 0 else hit.baseAmount,
					isCrit = false,
					blocked = blocked,
					killed = false,
				}
			end,
		},
		rtt = function(_id: number): number
			return rig.rtt.value
		end,
		isAlive = function(id: number): boolean
			return rig.alive[id] == true
		end,
		candidates = function()
			return { -1, -2 }
		end,
		onEffect = function(attackerId, effect, targets)
			table.insert(rig.effects, `{attackerId}:{effect.kind}:{#targets}`)
			table.insert(rig.effects, `calls={#rig.calls}`)
		end,
		onHit = function(info: PlayerStrike.HitInfo)
			table.insert(rig.hits, info)
		end,
	})
	return rig
end

local ME = { id = 1, position = Vector3.new(0, 0, 0) }

return function(t: TestKit.Kit)
	t.describe("PlayerStrike M1 (sem preparo)", function()
		t.it("resolve na hora: Damage.apply do jogador com o hitTime aceito", function()
			local rig = setup()
			local result, ok = rig.strike:submit(ME, move(0), EAST, Vector3.zero, 99.95, 100)
			t.expect(result):toBe("resolved")
			t.expect(ok):toBe(true)
			t.expect(#rig.calls):toBe(1)
			t.expect(rig.calls[1].attacker):toBe(1)
			t.expect(rig.calls[1].target):toBe(-1)
			t.expect(rig.calls[1].base):toBe(5)
			t.expect(rig.calls[1].fromPlayer):toBe(true)
			t.expect(rig.calls[1].hitTime):toBeNear(99.95, 1e-9) -- sem ping: o próprio tempo do clique
			t.expect(#rig.hits):toBe(1)
			t.expect(rig.hits[1].aimDir):toBe(EAST)
		end)

		t.it("golpe com efeito de controle: avisa quem a área tocou antes do dano", function()
			local rig = setup()
			local seen = rig.effects
			local frozen = move(0)
			frozen.effect = { kind = "freeze", duration = 2, factor = 0 }
			rig.strike:submit(ME, frozen, EAST, Vector3.zero, 99.95, 100)
			t.expect(seen[1]):toBe("1:freeze:1")
			t.expect(seen[2]):toBe("calls=0") -- ainda sem dano: o congelamento vem primeiro
			t.expect(#rig.calls):toBe(1)
		end)

		t.it("com ping, os inimigos são vistos no passado (viewTime < agora), nunca no futuro", function()
			local rig = setup()
			rig.rtt.value = 0.2
			rig.strike:submit(ME, move(0), EAST, Vector3.zero, 100, 100.1)
			t.expect(rig.queries[1].viewTime < 100.1):toBe(true)
			t.expect(rig.queries[1].viewTime >= 100.1 - LagConfig.maxRewind - 1e-9):toBe(true)
		end)

		t.it("o tempo do clique anda no máximo o rewind do ping para trás", function()
			local rig = setup()
			rig.rtt.value = 0.1
			rig.strike:submit(ME, move(0), EAST, Vector3.zero, 99.9, 100) -- pede 0,1 s atrás
			t.expect(rig.calls[1].hitTime >= 100 - LagConfig.maxRewind - 1e-9):toBe(true)
			local late = setup()
			late.strike:submit(ME, move(0), EAST, Vector3.zero, 90, 100) -- 10 s atrás: formato inválido
			t.expect(late.calls[1].hitTime):toBe(100)
		end)

		t.it("pressTime fora do formato: usa o agora e avisa o chamador (suspeita)", function()
			local rig = setup()
			local _, ok = rig.strike:submit(ME, move(0), EAST, Vector3.zero, 500, 100)
			t.expect(ok):toBe(false)
			t.expect(rig.calls[1].hitTime):toBe(100)
		end)

		t.it("origem a até 6 studs do servidor vale; mais longe usa a posição do servidor", function()
			local near = setup()
			near.strike:submit(ME, move(0), EAST, Vector3.new(5, 0, 0), 100, 100)
			t.expect(near.queries[1].origin.X):toBe(5)
			local edge = setup()
			edge.strike:submit(ME, move(0), EAST, Vector3.new(6, 0, 0), 100, 100) -- exatamente 6: vale
			t.expect(edge.queries[1].origin.X):toBe(6)
			local far = setup()
			far.strike:submit(ME, move(0), EAST, Vector3.new(7, 0, 0), 100, 100)
			t.expect(far.queries[1].origin.X):toBe(0)
		end)

		t.it("cada alvo apanha uma vez; alvo bloqueado não vira reação", function()
			local rig = setup()
			rig.targets = { -1, -2 }
			rig.blocked[-2] = true
			rig.strike:submit(ME, move(0, "pesado"), EAST, Vector3.zero, 100, 100)
			t.expect(#rig.calls):toBe(2)
			t.expect(#rig.hits):toBe(1)
			t.expect(rig.hits[1].target):toBe(-1)
			t.expect(rig.hits[1].reaction):toBe("pesado")
		end)

		t.it("sem ninguém na área não chama dano nem reação", function()
			local rig = setup()
			rig.targets = {}
			t.expect((rig.strike:submit(ME, move(0), EAST, Vector3.zero, 100, 100))):toBe("resolved")
			t.expect(#rig.calls):toBe(0)
		end)
	end)

	t.describe("PlayerStrike com preparo (habilidade)", function()
		t.it("espera na fila e só confere quando o preparo acaba, com as posições de agora", function()
			local rig = setup()
			local result = rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100)
			t.expect(result):toBe("queued")
			t.expect(rig.strike:pending()):toBe(1)
			rig.strike:step(100.2)
			t.expect(#rig.calls):toBe(0)
			rig.strike:step(100.26)
			t.expect(#rig.calls):toBe(1)
			t.expect(rig.calls[1].hitTime):toBeNear(100.25, 1e-9)
			t.expect(rig.queries[1].viewTime):toBe(100.26)
			t.expect(rig.strike:pending()):toBe(0)
			rig.strike:step(101) -- nada sobra
			t.expect(#rig.calls):toBe(1)
		end)

		t.it("preparo já vencido pelo ping resolve na hora", function()
			local rig = setup()
			rig.rtt.value = 0.3
			local result = rig.strike:submit(ME, move(0.1), EAST, Vector3.zero, 99.9, 100.2)
			t.expect(result):toBe("resolved") -- clique aceito 0,15 s atrás + 0,1 de preparo < agora
		end)

		t.it("o atacante que morreu antes do fim do preparo perde o golpe", function()
			local rig = setup()
			rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100)
			rig.alive[1] = false
			rig.strike:step(101)
			t.expect(#rig.calls):toBe(0)
			t.expect(rig.strike:pending()):toBe(0)
		end)

		t.it("forget (saiu ou morreu) descarta os golpes na fila", function()
			local rig = setup()
			rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100)
			rig.strike:forget(1)
			rig.strike:step(101)
			t.expect(#rig.calls):toBe(0)
		end)

		t.it("o limite por jogador recusa o excesso, sem afetar outro jogador", function()
			local rig = setup(2)
			t.expect((rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100))):toBe("queued")
			t.expect((rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100))):toBe("queued")
			t.expect((rig.strike:submit(ME, move(0.25), EAST, Vector3.zero, 100, 100))):toBe("refused")
			local other = { id = 2, position = Vector3.zero }
			t.expect((rig.strike:submit(other, move(0.25), EAST, Vector3.zero, 100, 100))):toBe("queued")
			t.expect(rig.strike:pending()):toBe(3)
		end)
	end)
end
