--!strict
-- RespawnQueue (story personagem-e-controles/003, ADR-0007 §5).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local RespawnQueue =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Character"):WaitForChild("RespawnQueue"))

type P = { UserId: number }

local function setup(failFor: { [P]: boolean }?)
	local log: { string } = {}
	local errors: { string } = {}
	local queue = RespawnQueue.new({
		loadCharacter = function(player: P)
			if failFor ~= nil and failFor[player] then
				error("o jogador saiu")
			end
			table.insert(log, `load{player.UserId}`)
		end,
		spawn = function(fn: () -> ())
			fn()
		end,
		resetMovement = function(player: P)
			table.insert(log, `move{player.UserId}`)
		end,
		onRespawn = function(player: P)
			table.insert(log, `reset{player.UserId}`)
		end,
		onError = function(player: P, message: string)
			table.insert(errors, `{player.UserId}:{message}`)
		end,
	})
	return queue, log, errors
end

return function(t: TestKit.Kit)
	t.describe("RespawnQueue", function()
		t.it("jogador morto às 100 renasce às 105 e não antes", function()
			local queue, log = setup()
			local player: P = { UserId = 1 }
			queue:schedule(player, 100 + 5)
			queue:step(104.9)
			t.expect(#log):toBe(0)
			t.expect(queue:isPending(player)):toBe(true)
			queue:step(105)
			t.expect(table.concat(log, ",")):toBe("move1,reset1,load1")
			t.expect(queue:isPending(player)):toBe(false)
			t.expect(queue:count()):toBe(0)
		end)

		t.it("só renasce uma vez", function()
			local queue, log = setup()
			local player: P = { UserId = 1 }
			queue:schedule(player, 5)
			queue:step(6)
			queue:step(7)
			t.expect(#log):toBe(3)
		end)

		t.it("vários vencidos saem em ordem de hora e depois de chegada", function()
			local queue, log = setup()
			local a: P, b: P, c: P = { UserId = 1 }, { UserId = 2 }, { UserId = 3 }
			queue:schedule(a, 10)
			queue:schedule(b, 8)
			queue:schedule(c, 8)
			queue:step(20)
			local loads: { string } = {}
			for _, entry in log do
				if string.sub(entry, 1, 4) == "load" then
					table.insert(loads, entry)
				end
			end
			t.expect(table.concat(loads, ",")):toBe("load2,load3,load1")
		end)

		t.it("agendar de novo troca a hora, sem duplicar", function()
			local queue, log = setup()
			local player: P = { UserId = 1 }
			queue:schedule(player, 5)
			queue:schedule(player, 50)
			t.expect(queue:count()):toBe(1)
			queue:step(10)
			t.expect(#log):toBe(0)
			queue:step(50)
			t.expect(#log):toBe(3)
		end)

		t.it("quem saiu do jogo não renasce", function()
			local queue, log = setup()
			local player: P = { UserId = 1 }
			queue:schedule(player, 5)
			queue:forget(player)
			queue:step(10)
			t.expect(#log):toBe(0)
			queue:forget(player) -- twice: no error
		end)

		t.it("falha ao carregar não derruba a fila e é avisada", function()
			local bad: P = { UserId = 1 }
			local good: P = { UserId = 2 }
			local queue, log, errors = setup({ [bad] = true })
			queue:schedule(bad, 5)
			queue:schedule(good, 6)
			queue:step(10)
			t.expect(#errors):toBe(1)
			t.expect(string.find(errors[1], "o jogador saiu", 1, true) ~= nil):toBe(true)
			t.expect(table.concat(log, ","):find("load2", 1, true) ~= nil):toBe(true)
		end)

		t.it("funciona sem as funções opcionais", function()
			local loaded = 0
			local queue = RespawnQueue.new({
				loadCharacter = function(_player: P)
					loaded += 1
				end,
				spawn = function(fn: () -> ())
					fn()
				end,
			})
			queue:schedule({ UserId = 1 }, 0)
			queue:step(1)
			t.expect(loaded):toBe(1)
		end)
	end)
end
