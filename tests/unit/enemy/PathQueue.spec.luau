--!strict
-- PathQueue: limits on path calculations (story inimigos-e-ia/003, ADR-0005 §3).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local PathQueue = require(Server:WaitForChild("Enemy"):WaitForChild("PathQueue"))
local PerfConfig = require(Server:WaitForChild("Config"):WaitForChild("EnemyPerf"))

local GOAL = Vector3.new(50, 0, 0)

type Enemy = PathQueue.Requester & { answers: { string }, waypoints: { { Vector3 }? } }

local function newEnemy(): Enemy
	local enemy: any = { answers = {}, waypoints = {} }
	function enemy.position(): Vector3
		return Vector3.new(0, 0, 0)
	end
	function enemy.onPath(self: Enemy, waypoints: { Vector3 }?, status: string)
		table.insert(self.answers, status)
		table.insert(self.waypoints, waypoints)
	end
	return enemy :: Enemy
end

-- A queue whose tasks do not run until the test lets them finish, like a real
-- calculation that takes time. `finish()` completes every task that is running.
local function setup(compute: ((from: Vector3, goal: Vector3) -> ({ Vector3 }?, string))?)
	local tasks: { () -> () } = {}
	local started = 0
	local maxRunning = 0
	local queue: PathQueue.PathQueue
	queue = PathQueue.new({
		config = PerfConfig,
		compute = compute or function(): ({ Vector3 }?, string)
			started += 1
			return { Vector3.new(1, 0, 0), GOAL }, "Success"
		end,
		spawn = function(task: () -> ())
			maxRunning = math.max(maxRunning, queue:inFlight())
			table.insert(tasks, task)
		end,
	})
	return {
		queue = queue,
		finish = function()
			local running = tasks
			tasks = {}
			for _, task in running do
				task()
			end
		end,
		started = function(): number
			return started
		end,
		maxRunning = function(): number
			return maxRunning
		end,
	}
end

return function(t: TestKit.Kit)
	t.describe("PathQueue limites", function()
		t.it("30 pedidos no mesmo segundo: no máximo 8 começam e nunca mais de 4 ao mesmo tempo", function()
			local s = setup()
			for _ = 1, 30 do
				s.queue:request(newEnemy(), GOAL, 0)
			end
			t.expect(s.queue:pending()):toBe(16) -- the rest did not fit

			-- Every 0.1 s: step, then let the running ones finish.
			for tick = 0, 9 do
				s.queue:step(tick * 0.1)
				t.expect(s.queue:inFlight() <= 4):toBe(true)
				s.finish()
			end
			t.expect(s.started()):toBe(8)
			t.expect(s.maxRunning()):toBe(4)
		end)

		t.it("a janela de 1 s anda: passado 1 s, mais cálculos podem começar", function()
			local s = setup()
			for _ = 1, 16 do
				s.queue:request(newEnemy(), GOAL, 0)
			end
			for tick = 0, 9 do
				s.queue:step(tick * 0.1)
				s.finish()
			end
			t.expect(s.started()):toBe(8)
			-- The window slides: the 4 started at t = 0 are older than 1 s now, so 4 more fit.
			s.queue:step(1.0)
			s.finish()
			t.expect(s.started()):toBe(12)
			s.queue:step(1.1)
			s.finish()
			t.expect(s.started()):toBe(16)
		end)

		t.it("no máximo 4 em voo: com 4 rodando, o quinto espera", function()
			local s = setup()
			for _ = 1, 6 do
				s.queue:request(newEnemy(), GOAL, 0)
			end
			s.queue:step(0)
			t.expect(s.queue:inFlight()):toBe(4)
			t.expect(s.queue:pending()):toBe(2)
			s.finish()
			t.expect(s.queue:inFlight()):toBe(0)
			s.queue:step(0.1)
			t.expect(s.queue:inFlight()):toBe(2)
		end)
	end)

	t.describe("PathQueue por inimigo", function()
		t.it("um inimigo que pediu há 0,5 s e pede de novo é ignorado; passado 1 s é aceito", function()
			local s = setup()
			local enemy = newEnemy()
			t.expect(s.queue:request(enemy, GOAL, 0)):toBe("queued")
			t.expect(s.queue:request(enemy, GOAL, 0.5)):toBe("ignored")
			t.expect(s.queue:request(enemy, GOAL, 1.0)):toBe("queued")
		end)

		t.it("pedido que ainda espera pega o destino mais novo e não duplica", function()
			local goals: { Vector3 } = {}
			local s = setup(function(_from: Vector3, goal: Vector3): ({ Vector3 }?, string)
				table.insert(goals, goal)
				return { goal }, "Success"
			end)
			local enemy = newEnemy()
			s.queue:request(enemy, Vector3.new(1, 0, 0), 0)
			s.queue:request(enemy, Vector3.new(9, 0, 0), 1.2)
			t.expect(s.queue:pending()):toBe(1)
			s.queue:step(1.2)
			s.finish()
			t.expect(#goals):toBe(1)
			t.expect(goals[1].X):toBe(9)
		end)

		t.it("a fila cheia recusa com 'full'", function()
			local s = setup()
			for _ = 1, 16 do
				s.queue:request(newEnemy(), GOAL, 0)
			end
			t.expect(s.queue:request(newEnemy(), GOAL, 0)):toBe("full")
		end)

		t.it("forget tira o pedido que esperava", function()
			local s = setup()
			local enemy = newEnemy()
			s.queue:request(enemy, GOAL, 0)
			s.queue:forget(enemy)
			t.expect(s.queue:pending()):toBe(0)
			s.queue:step(0)
			t.expect(s.queue:inFlight()):toBe(0)
		end)
	end)

	t.describe("PathQueue resultados", function()
		t.it("sucesso devolve os pontos ao inimigo", function()
			local s = setup()
			local enemy = newEnemy()
			s.queue:request(enemy, GOAL, 0)
			s.queue:step(0)
			s.finish()
			t.expect(enemy.answers[1]):toBe("Success")
			t.expect(#(enemy.waypoints[1] :: { Vector3 })):toBe(2)
		end)

		t.it("NoPath: sem pontos (linha reta) e nada quebra", function()
			local s = setup(function(): ({ Vector3 }?, string)
				return nil, "NoPath"
			end)
			local enemy = newEnemy()
			s.queue:request(enemy, GOAL, 0)
			s.queue:step(0)
			s.finish()
			t.expect(enemy.answers[1]):toBe("NoPath")
			t.expect(enemy.waypoints[1]):toBe(nil)
			t.expect(s.queue:inFlight()):toBe(0)
		end)

		t.it("um cálculo que dá erro: sem pontos, a vaga é liberada e a fila segue", function()
			local calls = 0
			local s = setup(function(): ({ Vector3 }?, string)
				calls += 1
				if calls == 1 then
					error("serviço fora do ar")
				end
				return { GOAL }, "Success"
			end)
			local first, second = newEnemy(), newEnemy()
			s.queue:request(first, GOAL, 0)
			s.queue:request(second, GOAL, 0)
			s.queue:step(0)
			s.finish()

			t.expect(first.answers[1]):toBe("Error")
			t.expect(first.waypoints[1]):toBe(nil)
			t.expect(second.answers[1]):toBe("Success")
			t.expect(s.queue:inFlight()):toBe(0)
		end)

		t.it("pedido que esperou demais é descartado com 'Stale'", function()
			local s = setup()
			local blocker = newEnemy()
			for _ = 1, 4 do
				s.queue:request(newEnemy(), GOAL, 0)
			end
			s.queue:request(blocker, GOAL, 0)
			s.queue:step(0) -- 4 running, the blocker waits
			s.queue:step(3.5) -- nothing finished: it is stale now
			t.expect(blocker.answers[1]):toBe("Stale")
			t.expect(s.queue:pending()):toBe(0)
		end)
	end)
end
