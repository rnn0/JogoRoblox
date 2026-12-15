--!strict
-- Damage.apply: crit, protection, multi-hit and death (story combate/005, ADR-0007 §3).
-- Real Health and CombatState with an injected clock; the random source is a fixed
-- sequence or a seeded generator.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Combat = ServerScriptService:WaitForChild("Server"):WaitForChild("Combat")
local Damage = require(Combat:WaitForChild("Damage"))
local Health = require(Combat:WaitForChild("Health"))
local CombatState = require(Combat:WaitForChild("CombatState"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Combat"))

local PLAYER = 1
local ENEMY = 100
local OTHER = 101

type Credit = { target: number, attacker: number, amount: number }

-- A deterministic generator in [0, 1) (Park-Miller, exact in doubles): the "fixed
-- seed" of the specs.
local function seeded(seed: number): () -> number
	local value = seed
	return function(): number
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
end

-- A Damage over real Health/CombatState; the enemy ids have `enemyHp` HP.
local function setup(rng: () -> number, enemyHp: number?, extra: { [string]: any }?)
	local clock = { now = 100 }
	local now = function(): number
		return clock.now
	end
	local health = Health.new({
		config = Config,
		clock = now,
		mirror = function() end,
	})
	local state = CombatState.new({
		config = Config,
		clock = now,
		attrWriter = function() end,
	})
	for _, id in { ENEMY, OTHER } do
		health:register(id, enemyHp or 120)
		state:register(id)
	end
	health:register(PLAYER, 172, true)
	state:register(PLAYER)
	local credits: { Credit } = {}
	local deps: any = {
		config = Config,
		health = health,
		state = state,
		credit = {
			add = function(_self: any, target: number, attacker: number, amount: number)
				table.insert(credits, { target = target, attacker = attacker, amount = amount })
			end,
		},
		rng = rng,
	}
	for key, value in (extra or {}) :: { [string]: any } do
		deps[key] = value
	end
	return Damage.new(deps), health, state, clock, credits
end

local function playerHit(target: number, amount: number, attacker: number?): any
	return {
		attacker = attacker or PLAYER,
		target = target,
		abilityId = "m1",
		baseAmount = amount,
		reaction = "leve",
		hitTime = 100,
		fromPlayer = true,
	}
end

return function(t: TestKit.Kit)
	t.describe("Damage crítico", function()
		t.it("sorteio verdadeiro com dano 25 dá 38; falso dá 25", function()
			local crit = setup(function()
				return 0
			end)
			local normal = setup(function()
				return 0.99
			end)
			local hit = crit:apply(playerHit(ENEMY, 25))
			t.expect(hit.applied):toBe(38)
			t.expect(hit.isCrit):toBe(true)
			local plain = normal:apply(playerHit(ENEMY, 25))
			t.expect(plain.applied):toBe(25)
			t.expect(plain.isCrit):toBe(false)
		end)

		t.it("noCrit (dano guardado do tempo parado) não sorteia crítico de novo", function()
			local always = setup(function()
				return 0
			end)
			local hit = playerHit(ENEMY, 25)
			hit.noCrit = true
			local outcome = always:apply(hit)
			t.expect(outcome.applied):toBe(25)
			t.expect(outcome.isCrit):toBe(false)
		end)

		t.it("100.000 acertos com semente fixa: entre 4,8% e 5,2% de críticos", function()
			local rng = seeded(20261209)
			local crits = 0
			local total = 100000
			local damage = setup(rng, 1e9)
			for _ = 1, total do
				if damage:apply(playerHit(ENEMY, 1)).isCrit then
					crits += 1
				end
			end
			local rate = crits / total
			t.expect(rate >= 0.048 and rate <= 0.052):toBe(true)
		end)

		t.it("golpe de inimigo em jogador nunca é crítico e não gasta sorteio", function()
			local draws = 0
			local damage = setup(function()
				draws += 1
				return 0
			end)
			local hit: any = playerHit(PLAYER, 20, ENEMY)
			hit.fromPlayer = false
			t.expect(damage:apply(hit).isCrit):toBe(false)
			t.expect(draws):toBe(0)
		end)
	end)

	t.describe("Damage multi-golpe e morte", function()
		t.it("hits = 5 com o inimigo morrendo no 3º: só 3 aplicados, nenhum dano no outro alvo", function()
			local damage, health = setup(function()
				return 0.99
			end, 60)
			local applied = 0
			local blockedDead = 0
			for _ = 1, 5 do
				local outcome = damage:apply(playerHit(ENEMY, 25))
				if outcome.blocked == nil then
					applied += 1
				elseif outcome.blocked == "dead" then
					blockedDead += 1
				end
			end
			t.expect(applied):toBe(3)
			t.expect(blockedDead):toBe(2)
			t.expect((health:get(ENEMY))):toBe(0)
			t.expect((health:get(OTHER))):toBe(60)
		end)

		t.it("o golpe que mata avisa uma vez e põe o alvo em Dead", function()
			local kills: { number } = {}
			local damage, _health, state = setup(
				function()
					return 0.99
				end,
				20,
				{
					onKilled = function(target: number, _attacker: number?)
						table.insert(kills, target)
					end,
				}
			)
			local outcome = damage:apply(playerHit(ENEMY, 25))
			damage:apply(playerHit(ENEMY, 25))
			t.expect(outcome.killed):toBe(true)
			t.expect(#kills):toBe(1)
			t.expect(state:get(ENEMY)):toBe("Dead")
		end)

		t.it("dois jogadores no mesmo quadro matando o alvo: os dois entram no crédito", function()
			local damage, _health, _state, _clock, credits = setup(function()
				return 0.99
			end, 40)
			damage:apply(playerHit(ENEMY, 25, 1))
			damage:apply(playerHit(ENEMY, 25, 2))
			t.expect(#credits):toBe(2)
			t.expect(credits[1].attacker):toBe(1)
			t.expect(credits[2].attacker):toBe(2)
			t.expect(credits[2].amount):toBe(25)
		end)
	end)

	t.describe("Damage proteções", function()
		t.it("inimigo voltando ao acampamento (Returning) não leva dano", function()
			local damage, health, state = setup(function()
				return 0.99
			end)
			state:setState(ENEMY, "Returning")
			t.expect(damage:apply(playerHit(ENEMY, 25)).blocked):toBe("dead")
			t.expect((health:get(ENEMY))):toBe(120)
		end)

		t.it("inimigo que acabou de renascer: sem dano antes de 1 s, e a 1,0 s já leva", function()
			local damage, health, state, clock = setup(function()
				return 0.99
			end)
			state:setEffect(ENEMY, "spawnProtect", clock.now + Config.spawnProtect)
			clock.now += 0.9
			local early = damage:apply(playerHit(ENEMY, 25))
			t.expect(early.blocked):toBe("protected")
			t.expect((health:get(ENEMY))):toBe(120)
			clock.now += 0.1
			t.expect(damage:apply(playerHit(ENEMY, 25)).blocked):toBe(nil)
			t.expect((health:get(ENEMY))):toBe(95)
		end)

		t.it("praça segura, esquiva e contra-ataque: nada de dano", function()
			local safe = true
			local damage, health, state, clock = setup(
				function()
					return 0.99
				end,
				nil,
				{
					isProtected = function(_target: number): boolean
						return safe
					end,
				}
			)
			t.expect(damage:apply(playerHit(ENEMY, 25)).blocked):toBe("protected")
			safe = false
			state:setEffect(ENEMY, "iframes", clock.now + 0.4)
			t.expect(damage:apply(playerHit(ENEMY, 25)).blocked):toBe("iframes")
			state:setEffect(ENEMY, "iframes", 0)
			state:setEffect(ENEMY, "counter", clock.now + 1)
			t.expect(damage:apply(playerHit(ENEMY, 25)).blocked):toBe("counter")
			t.expect((health:get(ENEMY))):toBe(120)
		end)

		t.it("escudo reduz o dano antes de arredondar; congelado guarda e para", function()
			local damage, health, state, clock = setup(
				function()
					return 0.99
				end,
				nil,
				{
					onFrozen = function(target: number, _amount: number): boolean
						return target == OTHER
					end,
				}
			)
			state:setEffect(ENEMY, "shield", clock.now + 5, 0.5)
			t.expect(damage:apply(playerHit(ENEMY, 25)).applied):toBe(13) -- 12,5 arredonda para 13
			t.expect(damage:apply(playerHit(OTHER, 25)).blocked):toBe("frozen")
			t.expect((health:get(OTHER))):toBe(120)
		end)
	end)

	t.describe("Damage reação", function()
		t.it("golpe leve e pesado em inimigo atordoam 0,3 e 0,6 s; o maior vale", function()
			local damage, _health, state, clock = setup(function()
				return 0.99
			end)
			local heavy: any = playerHit(ENEMY, 5)
			heavy.reaction = "pesado"
			damage:apply(playerHit(ENEMY, 5))
			damage:apply(heavy)
			t.expect(state:get(ENEMY)):toBe("Stunned")
			clock.now += 0.5
			t.expect(state:get(ENEMY)):toBe("Stunned")
			clock.now += 0.1
			t.expect(state:get(ENEMY)):toBe("Free")
		end)

		t.it("golpe pesado de inimigo em jogador atordoa o jogador pelo stunPlayerHeavy", function()
			local damage, _health, state, clock = setup(function()
				return 0.99
			end)
			local hit: any = playerHit(PLAYER, 10, ENEMY)
			hit.fromPlayer = false
			hit.reaction = "pesado"
			damage:apply(hit)
			t.expect(state:get(PLAYER)):toBe("Stunned")
			clock.now += Config.stunPlayerHeavy
			t.expect(state:get(PLAYER)):toBe("Free")
		end)
	end)
end
