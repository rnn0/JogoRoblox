--!strict
-- EnemyScheduler: sleeping, the awake limit and the spread turns (story
-- inimigos-e-ia/002, ADR-0005 §3).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local EnemyScheduler = require(Server:WaitForChild("Enemy"):WaitForChild("EnemyScheduler"))
local PerfConfig = require(Server:WaitForChild("Config"):WaitForChild("EnemyPerf"))

local SIM_RANGE = 120
local FRAME = 1 / 60

type Fake = EnemyScheduler.Handle & { thinks: number, wakes: number, sleeps: number, at: Vector3 }

local function fake(at: Vector3, isBoss: boolean?): Fake
	local enemy: any = { thinks = 0, wakes = 0, sleeps = 0, at = at, isBoss = isBoss == true }
	function enemy.position(self: Fake): Vector3
		return self.at
	end
	function enemy.wake(self: Fake)
		self.wakes += 1
	end
	function enemy.sleep(self: Fake)
		self.sleeps += 1
	end
	function enemy.think(self: Fake)
		self.thinks += 1
	end
	return enemy :: Fake
end

local function newScheduler(now: { value: number }?): EnemyScheduler.EnemyScheduler
	local clock = now or { value = 0 }
	return EnemyScheduler.new({
		config = PerfConfig,
		simRange = SIM_RANGE,
		clock = function(): number
			return clock.value
		end,
	})
end

local NEAR = { Vector3.new(0, 0, 0) }

return function(t: TestKit.Kit)
	t.describe("EnemyScheduler dormir", function()
		t.it("nenhum jogador a 120 studs: em 1 s o inimigo não decide nada", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(500, 0, 0))
			scheduler:register(enemy)
			for _ = 1, 60 do
				scheduler:step(FRAME, NEAR)
			end
			t.expect(enemy.thinks):toBe(0)
			t.expect(enemy.wakes):toBe(0)
			t.expect(scheduler:isAwake(enemy)):toBe(false)
		end)

		t.it("sem nenhum jogador no servidor todos dormem", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(1, 0, 0))
			scheduler:register(enemy)
			scheduler:step(FRAME, {})
			t.expect(scheduler:awakeCount()):toBe(0)
		end)

		t.it("acorda quando um jogador chega e dorme de novo quando sai, uma chamada por mudança", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(100, 0, 0))
			scheduler:register(enemy)
			scheduler:step(FRAME, NEAR)
			scheduler:step(FRAME, NEAR)
			t.expect(enemy.wakes):toBe(1)
			scheduler:step(FRAME, { Vector3.new(-100, 0, 0) })
			scheduler:step(FRAME, { Vector3.new(-100, 0, 0) })
			t.expect(enemy.sleeps):toBe(1)
			t.expect(scheduler:awakeCount()):toBe(0)
		end)

		t.it("conta a distância do jogador mais perto", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(100, 0, 0))
			scheduler:register(enemy)
			scheduler:step(FRAME, { Vector3.new(60, 0, 0), Vector3.new(-500, 0, 0) })
			t.expect(scheduler:isAwake(enemy)):toBe(true)
		end)
	end)

	t.describe("EnemyScheduler limite de acordados", function()
		t.it("70 inimigos com jogador perto: 60 acordados e os 10 mais longe dormem", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 70 do
				local enemy = fake(Vector3.new(i, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			scheduler:step(FRAME, NEAR)

			t.expect(scheduler:awakeCount()):toBe(60)
			t.expect(scheduler:isAwake(enemies[60])):toBe(true)
			t.expect(scheduler:isAwake(enemies[61])):toBe(false)
			t.expect(scheduler:isAwake(enemies[70])):toBe(false)
		end)

		t.it("o chefe acorda além do limite", function()
			local scheduler = newScheduler()
			for i = 1, 60 do
				scheduler:register(fake(Vector3.new(i, 0, 0)))
			end
			local boss = fake(Vector3.new(100, 0, 0), true)
			scheduler:register(boss)
			scheduler:step(FRAME, NEAR)

			t.expect(scheduler:awakeCount()):toBe(61)
			t.expect(scheduler:isAwake(boss)):toBe(true)
		end)
	end)

	t.describe("EnemyScheduler turnos", function()
		t.it("60 acordados em 12 quadros a 60 Hz: ~5 por quadro e cada um pensa uma vez", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 60 do
				local enemy = fake(Vector3.new(i % 50, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			local perFrame: { number } = {}
			for _ = 1, 12 do
				local before = 0
				for _, enemy in enemies do
					before += enemy.thinks
				end
				scheduler:step(FRAME, NEAR)
				local after = 0
				for _, enemy in enemies do
					after += enemy.thinks
				end
				table.insert(perFrame, after - before)
			end

			for _, count in perFrame do
				t.expect(count):toBe(5)
			end
			for _, enemy in enemies do
				t.expect(enemy.thinks):toBe(1)
			end
		end)

		t.it("cada inimigo pensa a cada 0,2 s: em 1 s, 5 vezes", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(5, 0, 0))
			scheduler:register(enemy)
			for _ = 1, 60 do
				scheduler:step(FRAME, NEAR)
			end
			t.expect(enemy.thinks >= 4 and enemy.thinks <= 5):toBe(true)
		end)

		t.it("os turnos se espalham: 24 inimigos ficam 2 por turno", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 24 do
				local enemy = fake(Vector3.new(i, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			scheduler:step(FRAME, NEAR)
			local thinking = 0
			for _, enemy in enemies do
				thinking += enemy.thinks
			end
			t.expect(thinking):toBe(2)
		end)

		t.it("servidor atrasado: no máximo 2 turnos por quadro e a fila não cresce sem fim", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 12 do
				local enemy = fake(Vector3.new(i, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			scheduler:step(5, NEAR) -- a 5 s frame
			local thinking = 0
			for _, enemy in enemies do
				thinking += enemy.thinks
			end
			t.expect(thinking):toBe(2)
		end)

		t.it("depois de um quadro muito atrasado o atraso não vira uma enxurrada de turnos", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 12 do
				local enemy = fake(Vector3.new(i, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			scheduler:step(5, NEAR)
			for _ = 1, 30 do
				scheduler:step(FRAME, NEAR)
			end
			local thinking = 0
			for _, enemy in enemies do
				thinking += enemy.thinks
			end
			-- 2 turns of the late frame, then at most one round of backlog (12) and the
			-- 30 normal frames: about 42, never the 60 that an unbounded backlog gives.
			t.expect(thinking >= 40 and thinking <= 44):toBe(true)
		end)

		t.it("o turno de quem saiu fica livre para o próximo que chegar", function()
			local scheduler = newScheduler()
			local enemies: { Fake } = {}
			for i = 1, 12 do
				local enemy = fake(Vector3.new(i, 0, 0))
				table.insert(enemies, enemy)
				scheduler:register(enemy)
			end
			scheduler:unregister(enemies[5])
			local newcomer = fake(Vector3.new(3, 0, 0))
			scheduler:register(newcomer)
			for _ = 1, 4 do
				scheduler:step(FRAME, NEAR)
			end
			t.expect(newcomer.thinks):toBe(0)
			scheduler:step(FRAME, NEAR)
			t.expect(newcomer.thinks):toBe(1)
		end)

		t.it("o pensar recebe a hora do relógio injetado", function()
			local now = { value = 42 }
			local scheduler = newScheduler(now)
			local seen: { number } = {}
			local enemy = fake(Vector3.new(5, 0, 0))
			local loose: any = enemy
			loose.think = function(_self: any, at: number)
				table.insert(seen, at)
			end
			scheduler:register(enemy)
			for _ = 1, 12 do
				scheduler:step(FRAME, NEAR)
			end
			t.expect(seen[1]):toBe(42)
		end)

		t.it("inimigo retirado não pensa mais", function()
			local scheduler = newScheduler()
			local enemy = fake(Vector3.new(5, 0, 0))
			scheduler:register(enemy)
			scheduler:unregister(enemy)
			for _ = 1, 24 do
				scheduler:step(FRAME, NEAR)
			end
			t.expect(enemy.thinks):toBe(0)
		end)
	end)
end
