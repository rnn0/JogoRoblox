--!strict
-- PositionHistory: ring buffer with interpolated lookup (story combate/002).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local PositionHistory =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("PositionHistory"))

local SIZE = Vector3.new(2, 4, 2)

return function(t: TestKit.Kit)
	t.describe("PositionHistory", function()
		t.it("an empty history answers nil", function()
			local cframe, size = PositionHistory.new(4):sampleAt(1)
			t.expect(cframe):toBe(nil)
			t.expect(size):toBe(nil)
		end)

		t.it("interpolates between two samples", function()
			local history = PositionHistory.new(4)
			history:record(0, CFrame.new(0, 0, 0), SIZE)
			history:record(1, CFrame.new(10, 0, 0), SIZE)
			local cframe = history:sampleAt(0.25)
			t.expect((cframe :: CFrame).Position.X):toBeNear(2.5, 1e-4)
		end)

		t.it("outside the window it returns the nearest end", function()
			local history = PositionHistory.new(4)
			history:record(1, CFrame.new(1, 0, 0), SIZE)
			history:record(2, CFrame.new(2, 0, 0), SIZE)
			t.expect(((history:sampleAt(-5)) :: CFrame).Position.X):toBeNear(1, 1e-4)
			t.expect(((history:sampleAt(99)) :: CFrame).Position.X):toBeNear(2, 1e-4)
		end)

		t.it("a full buffer drops the oldest sample", function()
			local history = PositionHistory.new(3)
			for i = 1, 5 do
				history:record(i, CFrame.new(i * 10, 0, 0), SIZE)
			end
			t.expect(history.count):toBe(3)
			-- Oldest kept is t = 3 (x = 30): asking for t = 1 gives that end.
			t.expect(((history:sampleAt(1)) :: CFrame).Position.X):toBeNear(30, 1e-4)
			t.expect(((history:sampleAt(4.5)) :: CFrame).Position.X):toBeNear(45, 1e-4)
		end)

		t.it("the size is interpolated too", function()
			local history = PositionHistory.new(4)
			history:record(0, CFrame.new(0, 0, 0), Vector3.new(2, 2, 2))
			history:record(1, CFrame.new(0, 0, 0), Vector3.new(4, 4, 4))
			local _, size = history:sampleAt(0.5)
			t.expect((size :: Vector3).X):toBeNear(3, 1e-4)
		end)
	end)
end
