--!strict
-- Signal: in-memory event, ordered, no yield (story combate/006, ADR-0007 §4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Signal"))

return function(t: TestKit.Kit)
	t.describe("Signal", function()
		t.it("calls the listeners in connection order", function()
			local signal = Signal.new() :: Signal.Signal<number>
			local seen: { string } = {}
			signal:Connect(function(v)
				table.insert(seen, "a" .. v)
			end)
			signal:Connect(function(v)
				table.insert(seen, "b" .. v)
			end)
			signal:Fire(7)
			t.expect(table.concat(seen, ",")):toBe("a7,b7")
		end)

		t.it("Disconnect removes only that listener", function()
			local signal = Signal.new() :: Signal.Signal<number>
			local count = 0
			local first = signal:Connect(function()
				count += 1
			end)
			signal:Connect(function()
				count += 10
			end)
			first:Disconnect()
			signal:Fire(1)
			t.expect(count):toBe(10)
		end)

		t.it("a listener that errors does not stop the others, and the error is reported", function()
			local errors: { string } = {}
			local signal = Signal.new(function(message)
				table.insert(errors, message)
			end) :: Signal.Signal<number>
			local reached = false
			signal:Connect(function()
				error("boom")
			end)
			signal:Connect(function()
				reached = true
			end)
			signal:Fire(1)
			t.expect(reached):toBe(true)
			t.expect(#errors):toBe(1)
		end)

		t.it("a listener removed during Fire is skipped; one added during Fire waits for the next", function()
			local signal = Signal.new() :: Signal.Signal<number>
			local log: { string } = {}
			local second: Signal.Connection
			signal:Connect(function()
				table.insert(log, "first")
				second:Disconnect()
				signal:Connect(function()
					table.insert(log, "late")
				end)
			end)
			second = signal:Connect(function()
				table.insert(log, "second")
			end)
			signal:Fire(1)
			t.expect(table.concat(log, ",")):toBe("first")
			signal:Fire(2)
			t.expect(table.concat(log, ",")):toBe("first,first,late")
		end)

		t.it("DisconnectAll silences the signal", function()
			local signal = Signal.new() :: Signal.Signal<number>
			local count = 0
			signal:Connect(function()
				count += 1
			end)
			signal:DisconnectAll()
			signal:Fire(1)
			t.expect(count):toBe(0)
		end)
	end)
end
