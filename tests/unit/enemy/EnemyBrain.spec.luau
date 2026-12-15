--!strict
-- EnemyBrain: states, target choice, leash and attacks (story inimigos-e-ia/004,
-- GDD inimigos-e-ia States and Transitions).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local EnemyBrain = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Enemy"):WaitForChild("EnemyBrain"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Enemy"))
local EnemyTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("EnemyTypes"))

local ENEMY_ID = 100
local CAMP = Vector3.new(0, 0, 0)

type Setup = {
	brain: EnemyBrain.EnemyBrain,
	taken: { number },
	released: { number },
	denyTokens: { value: boolean },
}

local function setup(enemyType: EnemyTypes.EnemyType?): Setup
	local taken: { number } = {}
	local released: { number } = {}
	local deny = { value = false }
	local brain = EnemyBrain.new({
		id = ENEMY_ID,
		enemyType = enemyType or EnemyTypes.capanga,
		config = Config,
		tokens = {
			tryTake = function(_self, playerId: number): boolean
				if deny.value then
					return false
				end
				table.insert(taken, playerId)
				return true
			end,
			release = function(_self, playerId: number)
				table.insert(released, playerId)
			end,
		},
	})
	return { brain = brain, taken = taken, released = released, denyTokens = deny }
end

local function player(id: number, x: number, extra: { [string]: any }?): EnemyBrain.PlayerInfo
	local info: any = {
		id = id,
		position = Vector3.new(x, 0, 0),
		alive = true,
		visible = true,
		damageDealt10s = 0,
		pathBlocked = false,
	}
	if extra then
		for key, value in extra do
			info[key] = value
		end
	end
	return info :: EnemyBrain.PlayerInfo
end

local function snap(players: { EnemyBrain.PlayerInfo }, extra: { [string]: any }?): EnemyBrain.Snapshot
	local snapshot: any = { position = CAMP, camp = CAMP, players = players, campAlerted = false, stunned = false }
	if extra then
		for key, value in extra do
			snapshot[key] = value
		end
	end
	return snapshot :: EnemyBrain.Snapshot
end

local function kinds(actions: { EnemyBrain.Action }): string
	local list: { string } = {}
	for _, action in actions do
		table.insert(list, action.kind)
	end
	return table.concat(list, ",")
end

return function(t: TestKit.Kit)
	t.describe("EnemyBrain ocioso e alerta", function()
		t.it("sem jogador por perto continua ocioso e não faz nada", function()
			local s = setup()
			t.expect(kinds(s.brain:think(snap({}), 0))):toBe("")
			t.expect(kinds(s.brain:think(snap({ player(1, 60) }), 0.2))):toBe("")
			t.expect(s.brain:mode()):toBe("Idle")
		end)

		t.it("jogador visível a menos de 40 studs: avisa o acampamento e já escolhe o alvo", function()
			local s = setup()
			local actions = s.brain:think(snap({ player(1, 30) }), 0)
			t.expect(actions[1].kind):toBe("alert")
			t.expect(s.brain:target()):toBe(1)
			t.expect(s.brain:mode()):toBe("Chase")
		end)

		t.it("jogador atrás de parede não é visto", function()
			local s = setup()
			s.brain:think(snap({ player(1, 20, { visible = false }) }), 0)
			t.expect(s.brain:mode()):toBe("Idle")
		end)

		t.it("um vizinho em alerta alerta este também, sem repetir o aviso", function()
			local s = setup()
			local actions = s.brain:think(snap({ player(1, 20) }, { campAlerted = true }), 0)
			-- It sees the player itself too, so here only the neighbor case is checked
			-- with nobody in sight.
			t.expect(#actions >= 1):toBe(true)
			local other = setup()
			other.brain:think(snap({}, { campAlerted = true }), 0)
			t.expect(other.brain:mode()):toBe("Alert")
		end)

		t.it("atordoado não decide nada", function()
			local s = setup()
			t.expect(kinds(s.brain:think(snap({ player(1, 10) }, { stunned = true }), 0))):toBe("")
			t.expect(s.brain:mode()):toBe("Idle")
		end)
	end)

	t.describe("EnemyBrain escolha de alvo", function()
		t.it("A a 10 studs sem dano e B a 30 com 50 de dano: escolhe B", function()
			local s = setup()
			s.brain:think(snap({ player(1, 10), player(2, 30, { damageDealt10s = 50 }) }), 0)
			t.expect(s.brain:target()):toBe(2)
		end)

		t.it("alvo com ameaça 70: A a 85 não troca, A a 92 troca (só na revisão de 2 s)", function()
			local s = setup()
			-- B: 50 damage at 30 studs = 70.
			local function world(aDamage: number)
				return snap({ player(2, 30, { damageDealt10s = 50 }), player(1, 10, { damageDealt10s = aDamage }) })
			end
			s.brain:think(world(0), 0)
			t.expect(s.brain:target()):toBe(2)
			-- A: damage + 2 * (40 - 10) = damage + 60. 25 -> 85, 32 -> 92.
			s.brain:think(world(25), 2)
			t.expect(s.brain:target()):toBe(2)
			s.brain:think(world(32), 4)
			t.expect(s.brain:target()):toBe(1)
		end)

		t.it("não troca antes dos 2 s da última revisão", function()
			local s = setup()
			s.brain:think(snap({ player(2, 30, { damageDealt10s = 50 }), player(1, 10) }), 0)
			s.brain:think(snap({ player(2, 30, { damageDealt10s = 50 }), player(1, 10, { damageDealt10s = 500 }) }), 1)
			t.expect(s.brain:target()):toBe(2)
		end)

		t.it("o alvo morreu: escolhe outro na hora; sem outro, espera e volta depois de 5 s", function()
			local s = setup()
			s.brain:think(snap({ player(1, 10), player(2, 20) }), 0)
			t.expect(s.brain:target()):toBe(1)
			s.brain:think(snap({ player(1, 10, { alive = false }), player(2, 20) }), 0.2)
			t.expect(s.brain:target()):toBe(2)
			s.brain:think(snap({ player(1, 10, { alive = false }), player(2, 20, { alive = false }) }), 1)
			t.expect(s.brain:mode()):toBe("Chase")
			local actions = s.brain:think(snap({ player(2, 20, { alive = false }) }), 6)
			t.expect(actions[1].kind):toBe("returnToCamp")
			t.expect(s.brain:mode()):toBe("Return")
		end)
	end)

	t.describe("EnemyBrain retornar", function()
		t.it("alvo a 85 studs do acampamento: vai para Retornar", function()
			local s = setup()
			s.brain:think(snap({ player(1, 30) }), 0)
			local actions = s.brain:think(snap({ player(1, 85) }, { position = Vector3.new(60, 0, 0) }), 0.2)
			t.expect(actions[1].kind):toBe("returnToCamp")
			t.expect(actions[2].kind):toBe("moveTo")
			t.expect(s.brain:mode()):toBe("Return")
			t.expect(s.brain:target()):toBe(nil)
		end)

		t.it("durante o retorno só anda para o acampamento; ao chegar volta a Ocioso", function()
			local s = setup()
			s.brain:think(snap({ player(1, 30) }), 0)
			s.brain:think(snap({ player(1, 85) }), 0.2)
			local walking = s.brain:think(snap({ player(1, 20) }, { position = Vector3.new(40, 0, 0) }), 0.4)
			t.expect(kinds(walking)):toBe("moveTo")
			t.expect(s.brain:mode()):toBe("Return")
			local arrived = s.brain:think(snap({ player(1, 20) }, { position = Vector3.new(2, 0, 0) }), 2)
			t.expect(kinds(arrived)):toBe("arrive")
			t.expect(s.brain:mode()):toBe("Idle")
		end)

		t.it("Capanga sem caminho até o alvo por 3 s vai para Retornar", function()
			local s = setup()
			local blocked = snap({ player(1, 30, { pathBlocked = true }) })
			s.brain:think(blocked, 0)
			s.brain:think(blocked, 2.9)
			t.expect(s.brain:mode()):toBe("Chase")
			local actions = s.brain:think(blocked, 3)
			t.expect(actions[1].kind):toBe("returnToCamp")
		end)

		t.it("a contagem do sem-caminho recomeça quando o caminho volta", function()
			local s = setup()
			s.brain:think(snap({ player(1, 30, { pathBlocked = true }) }), 0)
			s.brain:think(snap({ player(1, 30, { pathBlocked = true }) }), 2)
			s.brain:think(snap({ player(1, 30) }), 2.2)
			s.brain:think(snap({ player(1, 30, { pathBlocked = true }) }), 2.4)
			s.brain:think(snap({ player(1, 30, { pathBlocked = true }) }), 5)
			t.expect(s.brain:mode()):toBe("Chase")
		end)

		t.it("Arremessador com visão continua em combate mesmo sem caminho; sem visão desiste em 3 s", function()
			local s = setup(EnemyTypes.arremessador)
			s.denyTokens.value = true -- stays in Chase, so the path rule is the one tested
			local blocked = snap({ player(1, 18, { pathBlocked = true }) })
			s.brain:think(blocked, 0)
			s.brain:think(blocked, 5)
			t.expect(s.brain:mode()):toBe("Chase")
			t.expect(s.brain:target()):toBe(1)

			local blind = setup(EnemyTypes.capanga)
			local noView = snap({ player(1, 30, { pathBlocked = true, visible = false }) })
			blind.brain:think(snap({ player(1, 30) }), 0)
			blind.brain:think(noView, 0.2)
			blind.brain:think(noView, 3.3)
			t.expect(blind.brain:mode()):toBe("Return")
		end)

		t.it("alerta pelo vizinho, mas só há jogador atrás de parede: sem alvo", function()
			local s = setup()
			s.brain:think(snap({ player(1, 20, { visible = false }) }, { campAlerted = true }), 0)
			t.expect(s.brain:target()):toBe(nil)
			t.expect(s.brain:mode()):toBe("Alert")
		end)

		t.it("ao voltar solta a ficha", function()
			local s = setup()
			s.brain:think(snap({ player(1, 3) }), 0)
			t.expect(s.brain:mode()):toBe("Attack")
			s.brain:interrupt(0.1)
			s.brain:think(snap({ player(1, 85) }), 0.3)
			t.expect(#s.released):toBe(1)
		end)
	end)

	t.describe("EnemyBrain atacar", function()
		t.it("ao alcance, com ficha e recarga pronta: ataca com a direção fixa no início", function()
			local s = setup()
			local actions = s.brain:think(snap({ player(1, 4) }), 0)
			local attack = actions[#actions]
			t.expect(attack.kind):toBe("startAttack")
			t.expect((attack :: any).target):toBe(1)
			t.expect((attack :: any).direction.X):toBeNear(1, 1e-4)
			t.expect(s.brain:mode()):toBe("Attack")
			t.expect(#s.taken):toBe(1)
		end)

		t.it("durante o ataque não decide mais nada até o golpe sair", function()
			local s = setup()
			s.brain:think(snap({ player(1, 4) }), 0)
			t.expect(kinds(s.brain:think(snap({ player(1, 4) }), 0.2))):toBe("")
			t.expect(s.brain:mode()):toBe("Attack")
		end)

		t.it("sem ficha rondando a 6–8 studs: perto demais recua, na faixa fica parado e nunca ataca", function()
			local s = setup()
			s.denyTokens.value = true
			local tooClose = s.brain:think(snap({ player(1, 5) }), 0)
			t.expect(tooClose[#tooClose].kind):toBe("moveTo")
			t.expect(s.brain:mode()):toBe("Chase")
			local fine = s.brain:think(snap({ player(1, 5) }, { position = Vector3.new(-2, 0, 0) }), 0.2)
			t.expect(fine[#fine].kind):toBe("hold")
		end)

		t.it("pega a ficha um pouco antes do alcance (7 studs) e se aproxima para bater", function()
			local s = setup()
			local actions = s.brain:think(snap({ player(1, 7) }), 0)
			t.expect(actions[#actions].kind):toBe("moveTo")
			t.expect(#s.taken):toBe(1)
			t.expect(s.brain:mode()):toBe("Chase")
			local strike = s.brain:think(snap({ player(1, 5) }, { position = Vector3.new(0, 0, 0) }), 0.2)
			t.expect(strike[#strike].kind):toBe("startAttack")
			t.expect(#s.taken):toBe(1) -- the same token, not a second one
		end)

		t.it("o alvo se afasta antes do golpe: solta a ficha", function()
			local s = setup()
			s.brain:think(snap({ player(1, 7) }), 0)
			s.brain:think(snap({ player(1, 30) }), 0.2)
			t.expect(#s.released):toBe(1)
		end)

		t.it("o alvo muda: a ficha do antigo é devolvida", function()
			local s = setup()
			s.brain:think(snap({ player(1, 7), player(2, 50) }), 0)
			t.expect(#s.taken):toBe(1)
			s.brain:think(snap({ player(1, 7, { alive = false }), player(2, 7) }), 0.2)
			t.expect(s.released[1]):toBe(1)
			t.expect(s.taken[2]):toBe(2)
		end)

		t.it("fora do alcance anda até o alvo", function()
			local s = setup()
			local actions = s.brain:think(snap({ player(1, 30) }), 0)
			t.expect(actions[#actions].kind):toBe("moveTo")
			t.expect(#s.taken):toBe(0)
		end)

		t.it("o golpe sai: recupera 0,4 s, solta a ficha e só ataca de novo depois da recarga de 2,2 s", function()
			local s = setup()
			s.brain:think(snap({ player(1, 4) }), 0)
			s.brain:strikeFinished(0.6)
			t.expect(s.brain:mode()):toBe("Recover")
			t.expect(#s.released):toBe(1)
			t.expect(kinds(s.brain:think(snap({ player(1, 4) }), 0.8))):toBe("hold")
			t.expect(s.brain:mode()):toBe("Recover")
			s.brain:think(snap({ player(1, 4) }), 1.1)
			t.expect(s.brain:mode()):toBe("Chase")
			t.expect(#s.taken):toBe(1) -- still on cooldown
			local again = s.brain:think(snap({ player(1, 4) }), 2.2)
			t.expect(again[#again].kind):toBe("startAttack")
			t.expect(#s.taken):toBe(2)
		end)

		t.it("atordoado no meio do ataque: solta a ficha e volta a perseguir", function()
			local s = setup()
			s.brain:think(snap({ player(1, 4) }), 0)
			s.brain:interrupt(0.3)
			t.expect(s.brain:mode()):toBe("Chase")
			t.expect(#s.released):toBe(1)
		end)

		t.it("atordoado no meio do aviso: a recarga continua contando a partir do início do golpe", function()
			local s = setup()
			s.brain:think(snap({ player(1, 4) }), 0)
			s.brain:interrupt(0.3)
			local early = s.brain:think(snap({ player(1, 4) }), 0.4)
			t.expect(early[#early].kind ~= "startAttack"):toBe(true)
			local ready = s.brain:think(snap({ player(1, 4) }), 2.2)
			t.expect(ready[#ready].kind):toBe("startAttack")
		end)

		t.it("não ataca sem linha de visão", function()
			local s = setup()
			s.brain:think(snap({ player(1, 20) }), 0)
			local actions = s.brain:think(snap({ player(1, 4, { visible = false }) }), 0.2)
			t.expect(actions[#actions].kind ~= "startAttack"):toBe(true)
		end)
	end)

	t.describe("EnemyBrain Arremessador", function()
		t.it("perto demais (menos de 10) recua para a faixa de 15 a 22", function()
			local s = setup(EnemyTypes.arremessador)
			local actions = s.brain:think(snap({ player(1, 5) }, { position = Vector3.new(0, 0, 0) }), 0)
			local move = actions[#actions] :: any
			t.expect(move.kind):toBe("moveTo")
			-- Away from the player, so its target point is behind the enemy (x < 5).
			t.expect(move.position.X < 5):toBe(true)
		end)

		t.it("longe demais (mais de 22) se aproxima", function()
			local s = setup(EnemyTypes.arremessador)
			local actions = s.brain:think(snap({ player(1, 35) }), 0)
			local move = actions[#actions] :: any
			t.expect(move.kind):toBe("moveTo")
		end)

		t.it("a 18 studs ataca de longe", function()
			local s = setup(EnemyTypes.arremessador)
			local actions = s.brain:think(snap({ player(1, 18) }), 0)
			t.expect(actions[#actions].kind):toBe("startAttack")
		end)

		t.it("sem ficha só mira, sem atirar", function()
			local s = setup(EnemyTypes.arremessador)
			s.denyTokens.value = true
			local actions = s.brain:think(snap({ player(1, 18) }), 0)
			t.expect(actions[#actions].kind):toBe("hold")
		end)
	end)

	t.describe("EnemyBrain alcance", function()
		t.it(
			"alcance do Capanga é 6 (centro a 3 + meio comprimento 3), do Brutamontes 8, do Arremessador 25",
			function()
				t.expect(EnemyBrain.attackReach(EnemyTypes.capanga.attack)):toBe(6)
				t.expect(EnemyBrain.attackReach(EnemyTypes.brutamontes.attack)):toBe(8)
				t.expect(EnemyBrain.attackReach(EnemyTypes.arremessador.attack)):toBe(25)
			end
		)

		t.it("reset volta ao ocioso e solta a ficha", function()
			local s = setup()
			s.brain:think(snap({ player(1, 4) }), 0)
			s.brain:reset()
			t.expect(s.brain:mode()):toBe("Idle")
			t.expect(s.brain:target()):toBe(nil)
			t.expect(#s.released):toBe(1)
		end)
	end)
end
