--!strict
-- StrikeQueue: the single queue of strikes waiting for their windup (story combate/007).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local StrikeQueue =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("StrikeQueue"))

return function(t: TestKit.Kit)
	t.describe("StrikeQueue", function()
		t.it("devolve só o que venceu, na ordem do vencimento", function()
			local queue = StrikeQueue.new() :: StrikeQueue.StrikeQueue<string>
			queue:push(1, 5, "c", 9)
			queue:push(1, 2, "a", 9)
			queue:push(2, 3, "b", 9)
			local due = queue:popDue(4)
			t.expect(#due):toBe(2)
			t.expect(due[1].item):toBe("a")
			t.expect(due[2].item):toBe("b")
			t.expect(due[2].owner):toBe(2)
			t.expect(queue:count()):toBe(1)
			t.expect(#queue:popDue(4)):toBe(0)
			t.expect(queue:popDue(5)[1].item):toBe("c")
		end)

		t.it("vencimentos iguais saem na ordem de chegada", function()
			local queue = StrikeQueue.new() :: StrikeQueue.StrikeQueue<string>
			queue:push(1, 1, "first", 9)
			queue:push(2, 1, "second", 9)
			local due = queue:popDue(1)
			t.expect(due[1].item):toBe("first")
			t.expect(due[2].item):toBe("second")
		end)

		t.it("limite por dono recusa o excesso; clearOwner limpa só aquele dono", function()
			local queue = StrikeQueue.new() :: StrikeQueue.StrikeQueue<string>
			t.expect(queue:push(1, 1, "a", 1)):toBe(true)
			t.expect(queue:push(1, 2, "b", 1)):toBe(false)
			t.expect(queue:push(2, 2, "c", 1)):toBe(true)
			t.expect(queue:pending(1)):toBe(1)
			queue:clearOwner(1)
			t.expect(queue:pending(1)):toBe(0)
			t.expect(queue:count()):toBe(1)
		end)
	end)
end
