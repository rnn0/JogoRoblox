--!strict
-- EnemyWorld: births, fights, deaths and falls with fake bodies (story inimigos-e-ia/007).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyWorld = require(Server:WaitForChild("Enemy"):WaitForChild("EnemyWorld"))
local EnemyHandle = require(Server:WaitForChild("Enemy"):WaitForChild("EnemyHandle"))
local CampSpawner = require(Server:WaitForChild("Enemy"):WaitForChild("CampSpawner"))
local Health = require(Server:WaitForChild("Combat"):WaitForChild("Health"))
local CombatState = require(Server:WaitForChild("Combat"):WaitForChild("CombatState"))
local Damage = require(Server:WaitForChild("Combat"):WaitForChild("Damage"))
local CreditLedger = require(Server:WaitForChild("Combat"):WaitForChild("CreditLedger"))
local CombatEvents = require(Server:WaitForChild("Combat"):WaitForChild("CombatEvents"))
local EnemyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Enemy"))
local CombatConfig = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local LagComp = require(Shared:WaitForChild("Config"):WaitForChild("LagComp"))
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))
local Perf = require(Server:WaitForChild("Config"):WaitForChild("EnemyPerf"))

type FakeBody = {
	position: Vector3,
	target: Vector3?,
	awake: boolean,
	speed: number,
	destroyed: boolean,
}

type Rig = {
	world: EnemyWorld.EnemyWorld,
	clock: { now: number },
	players: { EnemyWorld.PlayerView },
	bodies: { FakeBody },
	health: Health.Health,
	combatState: CombatState.CombatState,
	damage: Damage.Damage,
	kills: { any },
	attributes: { { name: string, value: any } },
	bound: { [number]: boolean },
	bindCalls: { [number]: number },
	los: { value: boolean },
	graceHook: { fn: (() -> ())? },
	advance: (seconds: number) -> (),
}

local function setup(slots: { string }, playerAt: Vector3?): Rig
	local clock = { now = 1000 }
	local players: { EnemyWorld.PlayerView } = {}
	local bodies: { FakeBody } = {}
	local kills: { any } = {}
	local attributes: { { name: string, value: any } } = {}
	local bound: { [number]: boolean } = {}
	local bindCalls: { [number]: number } = {}
	local los = { value = true }
	local graceHook: { fn: (() -> ())? } = { fn = nil }
	local campSlots: { CampSpawner.Slot } = {}
	for index, enemyType in slots do
		table.insert(campSlots, { enemyType = enemyType, position = Vector3.new(index * 4, 0, 0) })
	end
	local getClock = function(): number
		return clock.now
	end
	local health = Health.new({ config = CombatConfig, clock = getClock, mirror = function() end })
	local combatState = CombatState.new({ config = CombatConfig, clock = getClock, attrWriter = function() end })
	local ledger = CreditLedger.new({ config = CombatConfig })
	local events = CombatEvents.new()
	events.Killed:Connect(function(info)
		table.insert(kills, info)
	end)
	local worldRef: { value: EnemyWorld.EnemyWorld? } = { value = nil }
	local damage = Damage.new({
		config = CombatConfig,
		health = health :: any,
		state = combatState :: any,
		credit = ledger :: any,
		rng = function()
			return 0.99
		end,
		onKilled = function(target: number, attacker: number?)
			if target < 0 and worldRef.value ~= nil then
				worldRef.value:onKilled(target, attacker)
			end
		end,
	})
	local world = EnemyWorld.new({
		config = EnemyConfig,
		perf = Perf,
		lag = LagComp,
		camps = { { id = "c1", position = Vector3.new(0, 0, 0), slots = campSlots } },
		clock = getClock,
		health = health,
		combatState = combatState,
		damage = damage,
		creditLedger = ledger,
		events = events,
		players = function()
			return players
		end,
		lineOfSight = function()
			return los.value
		end,
		createBody = function(request, _id, enemyType)
			local fake: FakeBody =
				{ position = request.position, target = nil, awake = false, speed = enemyType.speed, destroyed = false }
			table.insert(bodies, fake)
			local body: EnemyHandle.Body = {
				position = function(_self)
					return fake.position
				end,
				cframe = function(_self)
					return CFrame.new(fake.position)
				end,
				size = function(_self)
					return Vector3.new(3, 5, 2)
				end,
				moveTo = function(_self, target: Vector3)
					fake.target = target
				end,
				stop = function(_self)
					fake.target = nil
				end,
				face = function() end,
				setAwake = function(_self, awake: boolean)
					fake.awake = awake
				end,
				push = function() end,
			}
			return {
				body = body,
				model = nil,
				destroy = function()
					fake.destroyed = true
				end,
			}
		end,
		bindModel = function(id: number, _model: Instance?)
			bound[id] = true
			bindCalls[id] = (bindCalls[id] or 0) + 1
		end,
		writeAttributes = function(_id: number, list)
			for _, attribute in list do
				table.insert(attributes, attribute)
			end
		end,
		grace = function()
			if graceHook.fn ~= nil then
				graceHook.fn()
			end
			return 0.05
		end,
		dodgeTime = function()
			return nil
		end,
		perfectDodge = function() end,
		playerSize = Vector3.new(2, 5, 2),
		areaScale = 1,
	})
	worldRef.value = world
	if playerAt ~= nil then
		table.insert(players, { id = 1, position = playerAt, alive = true, inCombat = false })
		health:register(1, 100, true)
		combatState:register(1)
	end
	local rig: Rig
	rig = {
		world = world,
		clock = clock,
		players = players,
		bodies = bodies,
		health = health,
		combatState = combatState,
		damage = damage,
		kills = kills,
		attributes = attributes,
		bound = bound,
		bindCalls = bindCalls,
		los = los,
		graceHook = graceHook,
		advance = function(seconds: number)
			local dt = 0.05
			local steps = math.floor(seconds / dt + 0.5)
			for _ = 1, steps do
				clock.now += dt
				for _, fake in bodies do
					if fake.awake and fake.target ~= nil and not fake.destroyed then
						local delta = fake.target - fake.position
						local flat = Vector3.new(delta.X, 0, delta.Z)
						local move = fake.speed * dt
						if flat.Magnitude <= move then
							fake.position = Vector3.new(fake.target.X, fake.position.Y, fake.target.Z)
						else
							fake.position = fake.position + flat.Unit * move
						end
					end
				end
				world:step(dt)
			end
		end,
	}
	return rig
end

return function(t: TestKit.Kit)
	t.describe("EnemyWorld nascimento", function()
		t.it("no primeiro passo nascem os inimigos do acampamento com vida, estado e histórico", function()
			local rig = setup({ "capanga", "capanga", "arremessador" })
			rig.advance(0.05)
			t.expect(rig.world:count()):toBe(3)
			local handle = rig.world:handle(-1)
			t.expect(handle ~= nil):toBe(true)
			local hp, maxHp = rig.health:get(-1)
			t.expect(hp):toBe(120)
			t.expect(maxHp):toBe(120)
			t.expect((rig.health:get(-3))):toBe(80)
			t.expect(rig.world:history(-1) ~= nil):toBe(true)
			t.expect(rig.bound[-1]):toBe(true)
			t.expect((rig.combatState:effect(-1, "spawnProtect"))):toBe(true)
		end)

		t.it("sem jogador por perto dormem; com jogador a menos de 120 studs acordam", function()
			local rig = setup({ "capanga" })
			rig.advance(0.1)
			t.expect(rig.world.scheduler:awakeCount()):toBe(0)
			table.insert(rig.players, { id = 1, position = Vector3.new(100, 0, 0), alive = true, inCombat = false })
			rig.advance(0.1)
			t.expect(rig.world.scheduler:awakeCount()):toBe(1)
			t.expect(rig.bodies[1].awake):toBe(true)
		end)

		t.it("grava a posição no histórico só enquanto acordado, a 20 Hz", function()
			local rig = setup({ "capanga" })
			rig.advance(0.5)
			local history = rig.world:history(-1) :: any
			t.expect(history.count):toBe(0)
			table.insert(rig.players, { id = 1, position = Vector3.new(100, 0, 0), alive = true, inCombat = false })
			rig.advance(1)
			t.expect(history.count >= 19 and history.count <= 21):toBeTruthy()
		end)
	end)

	t.describe("EnemyWorld luta", function()
		t.it("Capanga perto do jogador: aviso de 0,6 s e o jogador leva 12", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			rig.advance(4)
			local hp = rig.health:get(1)
			t.expect(hp <= 88):toBeTruthy()
			local shape: string? = nil
			for _, attribute in rig.attributes do
				if attribute.name == "TelegraphShape" then
					shape = attribute.value
				end
			end
			t.expect(shape):toBe("caixa")
		end)

		t.it("jogador que sai da área durante o aviso não leva dano", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			local startedAt = -1.0
			for step = 1, 80 do
				rig.advance(0.05)
				local handle = rig.world:handle(-1)
				if handle ~= nil and handle:mode() == "Attack" and startedAt < 0 then
					startedAt = step * 0.05
					rig.players[1].position = Vector3.new(7, 0, 30) -- leaves before the strike
				end
			end
			t.expect(startedAt > 0):toBe(true)
			t.expect((rig.health:get(1))):toBe(100)
		end)

		t.it("jogador que morre durante o aviso não leva o golpe", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			for _ = 1, 80 do
				rig.advance(0.05)
				local handle = rig.world:handle(-1)
				if handle ~= nil and handle:mode() == "Attack" then
					rig.players[1].alive = false
				end
			end
			t.expect((rig.health:get(1))):toBe(100)
		end)

		t.it("sem linha de visão o inimigo não ataca", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			rig.los.value = false
			rig.advance(4)
			t.expect((rig.health:get(1))):toBe(100)
			t.expect(#rig.attributes):toBe(0)
		end)

		t.it("uma parede aparece durante o aviso: o golpe não passa", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			for _ = 1, 80 do
				rig.advance(0.05)
				local handle = rig.world:handle(-1)
				if handle ~= nil and handle:mode() == "Attack" then
					rig.los.value = false
				end
			end
			t.expect((rig.health:get(1))):toBe(100)
		end)

		t.it("jogador que morre durante a espera do defensor não leva o golpe", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			rig.graceHook.fn = function()
				rig.players[1].alive = false
			end
			rig.advance(4)
			t.expect((rig.health:get(1))):toBe(100)
		end)

		t.it("inimigo atordoado não ataca", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			rig.advance(0.05)
			rig.combatState:applyStun(-1, 3)
			rig.advance(2.5)
			t.expect((rig.health:get(1))):toBe(100)
		end)

		t.it("jogador morto não acorda nem conta para o nascimento", function()
			local rig = setup({ "capanga" })
			table.insert(rig.players, { id = 1, position = Vector3.new(100, 0, 0), alive = false, inCombat = true })
			rig.advance(0.5)
			t.expect(rig.world.scheduler:awakeCount()):toBe(0)
		end)

		t.it("inimigo que morre durante o aviso não machuca e solta a ficha", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			local died = false
			for _ = 1, 80 do
				rig.advance(0.05)
				local handle = rig.world:handle(-1)
				if handle ~= nil and handle:mode() == "Attack" and not died then
					died = true
					rig.world:onKilled(-1, 1)
				end
			end
			t.expect(died):toBe(true)
			t.expect((rig.health:get(1))):toBe(100)
			t.expect(rig.world.tokens:held(1)):toBe(0)
		end)

		t.it("alvo longe demais: o inimigo volta, fica invencível e chega com a vida cheia", function()
			local rig = setup({ "capanga" }, Vector3.new(30, 0, 0))
			rig.advance(1.1)
			rig.damage:apply({
				attacker = 1,
				target = -1,
				abilityId = nil,
				baseAmount = 60,
				reaction = "nenhuma",
				hitTime = rig.clock.now,
				fromPlayer = true,
			})
			t.expect((rig.health:get(-1))):toBe(60)
			rig.players[1].position = Vector3.new(100, 0, 0)
			for _ = 1, 40 do
				if rig.combatState:get(-1) == "Returning" then
					break
				end
				rig.advance(0.05)
			end
			t.expect(rig.combatState:get(-1)):toBe("Returning")
			local outcome = rig.damage:apply({
				attacker = 1,
				target = -1,
				abilityId = nil,
				baseAmount = 10,
				reaction = "nenhuma",
				hitTime = rig.clock.now,
				fromPlayer = true,
			})
			t.expect(outcome.blocked):toBe("dead")
			rig.advance(8)
			t.expect(rig.combatState:get(-1)):toBe("Free")
			t.expect((rig.health:get(-1))):toBe(120)
		end)

		t.it("o jogador morto não é atacado", function()
			local rig = setup({ "capanga" }, Vector3.new(7, 0, 0))
			rig.players[1].alive = false
			rig.advance(4)
			t.expect((rig.health:get(1))):toBe(100)
		end)
	end)

	t.describe("EnemyWorld morte e queda", function()
		t.it("morte: sai Killed com crédito, o corpo some em 1 s e renasce em 15 s", function()
			local rig = setup({ "capanga" }, Vector3.new(60, 0, 0))
			rig.advance(1.1) -- past the birth protection
			rig.damage:apply({
				attacker = 1,
				target = -1,
				abilityId = nil,
				baseAmount = 500,
				reaction = "leve",
				hitTime = rig.clock.now,
				fromPlayer = true,
			})
			t.expect(#rig.kills):toBe(1)
			local info = rig.kills[1]
			t.expect(info.targetId):toBe(-1)
			t.expect(info.kind):toBe("enemy")
			t.expect(info.killerUserId):toBe(1)
			t.expect(#info.creditUserIds):toBe(1)
			t.expect(rig.world:count()):toBe(0)
			t.expect(rig.bodies[1].destroyed):toBe(false)
			rig.advance(0.5)
			t.expect(rig.bodies[1].destroyed):toBe(false)
			t.expect(rig.combatState:get(-1)):toBe("Dead")
			t.expect(select(2, rig.health:get(-1))):toBe(120)
			rig.advance(0.6)
			t.expect(rig.bodies[1].destroyed):toBe(true)
			t.expect((rig.health:get(-1))):toBe(0)
			t.expect(select(2, rig.health:get(-1))):toBe(0)
			t.expect(rig.combatState:get(-1)):toBe("Free")
			t.expect(rig.bindCalls[-1]):toBe(2)
			rig.advance(14)
			t.expect(rig.world:count()):toBe(1)
			t.expect(rig.world:handle(-2) ~= nil):toBe(true)
		end)

		t.it("morte com jogador a 10 studs do ponto: só renasce quando ele sai", function()
			local rig = setup({ "capanga" }, Vector3.new(6, 0, 10))
			rig.advance(1.1) -- past the birth protection
			rig.damage:apply({
				attacker = 1,
				target = -1,
				abilityId = nil,
				baseAmount = 500,
				reaction = "leve",
				hitTime = rig.clock.now,
				fromPlayer = true,
			})
			rig.advance(20)
			t.expect(rig.world:count()):toBe(0)
			rig.players[1].position = Vector3.new(100, 0, 100)
			rig.advance(0.2)
			t.expect(rig.world:count()):toBe(1)
		end)

		t.it("queda abaixo de killY: morre sem Killed e renasce no ponto", function()
			local rig = setup({ "capanga" })
			rig.advance(0.1)
			rig.bodies[1].position = Vector3.new(4, -200, 0)
			rig.advance(0.1)
			t.expect(#rig.kills):toBe(0)
			t.expect(rig.world:count()):toBe(0)
			rig.advance(15)
			t.expect(rig.world:count()):toBe(1)
			t.expect(rig.bodies[2].position):toBe(Vector3.new(4, 0, 0))
		end)
	end)

	t.describe("EnemyWorld equipe", function()
		t.it("com vários Capangas só 2 mostram aviso ao mesmo tempo", function()
			local rig = setup({ "capanga", "capanga", "capanga", "capanga" }, Vector3.new(6, 0, 0))
			local maxAtOnce = 0
			for _ = 1, 80 do
				rig.advance(0.05)
				local count = 0
				for id = -1, -8, -1 do
					if rig.world.telegraph:get(id) ~= nil then
						count += 1
					end
				end
				maxAtOnce = math.max(maxAtOnce, count)
			end
			t.expect(maxAtOnce >= 1):toBe(true)
			t.expect(maxAtOnce <= EnemyConfig.attackTokens):toBe(true)
		end)

		t.it("o tipo desconhecido não derruba o mundo", function()
			local rig = setup({ "fantasma" })
			rig.advance(0.1)
			t.expect(rig.world:count()):toBe(0)
			t.expect(EnemyTypes.fantasma == nil):toBe(true)
		end)
	end)

	t.describe("EnemyWorld consulta e reação a golpe", function()
		t.it("ids lista os vivos e current dá onde e o tamanho; id desconhecido dá nil", function()
			local rig = setup({ "capanga", "arremessador" })
			rig.advance(0.05)
			local ids = rig.world:ids()
			table.sort(ids)
			t.expect(#ids):toBe(2)
			t.expect(ids[1]):toBe(-2)
			t.expect(ids[2]):toBe(-1)
			local cframe, size = rig.world:current(-1)
			t.expect(cframe ~= nil):toBe(true)
			t.expect(size ~= nil):toBe(true)
			local none = rig.world:current(-99)
			t.expect(none):toBe(nil)
		end)

		t.it("onHit de id desconhecido não faz nada", function()
			local rig = setup({ "capanga" })
			rig.advance(0.05)
			rig.world:onHit(-99, "pesado", 0, Vector3.new(1, 0, 0))
			t.expect(rig.world:count()):toBe(1)
		end)
	end)
end
