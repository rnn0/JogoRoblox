--!strict
-- Telegraph: enemy warning with a rate (story combate/008, ADR-0001 §3, ADR-0007 §6).

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Telegraph = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("Telegraph"))

local ENEMY = 100
local SPEC: Telegraph.Spec = {
	shape = "caixa",
	cframe = CFrame.new(0, 0, 0),
	size = Vector3.new(6, 4, 6),
	duration = 2,
}

type Write = { enemy: number, attributes: { Telegraph.Attribute } }

local function setup()
	local writes: { Write } = {}
	local schedules: { number? } = {}
	local telegraph = Telegraph.new({
		write = function(enemy: number, attributes: { Telegraph.Attribute })
			table.insert(writes, { enemy = enemy, attributes = attributes })
		end,
		reschedule = function(_enemy: number, endsAt: number?)
			table.insert(schedules, endsAt or -1)
		end,
	})
	return telegraph, writes, schedules
end

local function attr(write: Write, name: string): any
	for _, a in write.attributes do
		if a.name == name then
			return a.value
		end
	end
	return nil
end

return function(t: TestKit.Kit)
	t.describe("Telegraph.progressAt", function()
		t.it("grows with the rate and stays inside 0 and 1", function()
			local state: Telegraph.State = { progress = 0.2, at = 10, rate = 0.5 }
			t.expect(Telegraph.progressAt(state, 10)):toBeNear(0.2, 1e-9)
			t.expect(Telegraph.progressAt(state, 11)):toBeNear(0.7, 1e-9)
			t.expect(Telegraph.progressAt(state, 20)):toBe(1)
			t.expect(Telegraph.progressAt(state, 0)):toBe(0)
		end)

		t.it("a paused warning stays at 40% however long it waits", function()
			local state: Telegraph.State = { progress = 0.4, at = 5, rate = 0 }
			t.expect(Telegraph.progressAt(state, 5)):toBeNear(0.4, 1e-9)
			t.expect(Telegraph.progressAt(state, 500)):toBeNear(0.4, 1e-9)
		end)
	end)

	t.describe("Telegraph.start", function()
		t.it("writes the attributes with TelegraphEndsAt last, and asks to schedule the end", function()
			local telegraph, writes, schedules = setup()
			telegraph:start(ENEMY, SPEC, 10)

			t.expect(#writes):toBe(1)
			local names: { string } = {}
			for _, a in writes[1].attributes do
				table.insert(names, a.name)
			end
			t.expect(names[#names]):toBe("TelegraphEndsAt")
			t.expect(#names):toBe(7)
			t.expect(attr(writes[1], "TelegraphEndsAt")):toBeNear(12, 1e-9)
			t.expect(attr(writes[1], "TelegraphProgress")):toBe(0)
			t.expect(attr(writes[1], "TelegraphRate")):toBeNear(0.5, 1e-9)
			t.expect(attr(writes[1], "TelegraphShape")):toBe("caixa")
			t.expect(schedules[1]):toBeNear(12, 1e-9)
		end)

		t.it("a duration that is zero, negative or NaN starts nothing", function()
			local telegraph, writes = setup()
			telegraph:start(ENEMY, table.clone(SPEC) :: any, 0)
			local bad = table.clone(SPEC)
			bad.duration = 0
			telegraph:start(ENEMY, bad, 0)
			bad.duration = 0 / 0
			telegraph:start(ENEMY, bad, 0)
			t.expect(#writes):toBe(1)
		end)
	end)

	t.describe("Telegraph.setRate", function()
		t.it("freezing at 50% pauses: EndsAt -1 and the decision is cancelled", function()
			local telegraph, writes, schedules = setup()
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:setRate(ENEMY, 0, 11)

			t.expect(attr(writes[2], "TelegraphProgress")):toBeNear(0.5, 1e-9)
			t.expect(attr(writes[2], "TelegraphRate")):toBe(0)
			t.expect(attr(writes[2], "TelegraphEndsAt")):toBe(-1)
			t.expect(schedules[2]):toBe(-1)
		end)

		t.it("unfreezing after 2 s continues from 50% and moves the end to the new time", function()
			local telegraph, writes, schedules = setup()
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:setRate(ENEMY, 0, 11)
			telegraph:setRate(ENEMY, 1, 13)

			t.expect(attr(writes[3], "TelegraphProgress")):toBeNear(0.5, 1e-9)
			t.expect(attr(writes[3], "TelegraphEndsAt")):toBeNear(14, 1e-9)
			t.expect(schedules[3]):toBeNear(14, 1e-9)
		end)

		t.it("a slow of 40% (factor 0.6) stretches what is left", function()
			local telegraph, writes = setup()
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:setRate(ENEMY, 0.6, 11)

			-- Half is left (1 s at normal rate): 1 / 0.6 s at the slow rate.
			t.expect(attr(writes[2], "TelegraphEndsAt")):toBeNear(11 + 1 / 0.6, 1e-6)
		end)

		t.it("a warning that already ended is not changed", function()
			local telegraph, writes = setup()
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:setRate(ENEMY, 0, 12.5)
			t.expect(#writes):toBe(1)
		end)

		t.it("unknown enemy, NaN and negative factors are ignored", function()
			local telegraph, writes = setup()
			telegraph:setRate(ENEMY, 0, 1)
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:setRate(ENEMY, 0 / 0, 11)
			telegraph:setRate(ENEMY, -1, 11)
			telegraph:setRate(ENEMY, math.huge, 11)
			t.expect(#writes):toBe(1)
		end)
	end)

	t.describe("Telegraph.stop", function()
		t.it("clears the warning and cancels the decision", function()
			local telegraph, writes, schedules = setup()
			telegraph:start(ENEMY, SPEC, 10)
			telegraph:stop(ENEMY)

			t.expect(attr(writes[2], "TelegraphEndsAt")):toBe(-1)
			t.expect(schedules[2]):toBe(-1)
			t.expect(telegraph:get(ENEMY)):toBe(nil)
			telegraph:stop(ENEMY)
			t.expect(#writes):toBe(2)
		end)
	end)
end
