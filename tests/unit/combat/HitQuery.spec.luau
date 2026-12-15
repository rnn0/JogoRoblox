--!strict
-- HitQuery: who an area hits, rewound or current, with line of sight (story combate/002).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Combat = ServerScriptService:WaitForChild("Server"):WaitForChild("Combat")
local HitQuery = require(Combat:WaitForChild("HitQuery"))
local PositionHistory = require(Combat:WaitForChild("PositionHistory"))
local LagComp = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LagComp"))

local BODY = Vector3.new(2, 4, 2)
local ORIGIN = Vector3.new(0, 0, 0)
local EAST = Vector3.new(1, 0, 0)
-- A box 6 long and 6 wide, centered 5 in front: it covers x in [2, 8].
local AREA = { shape = { kind = "caixa" :: "caixa", size = Vector3.new(6, 6, 6), offset = 5 }, aimDir = EAST }

type Setup = { [number]: { now: Vector3, before: Vector3? } }

-- Builds a query for enemies described by `setup` (id → current position, and where
-- they were at t = 0). `blocked` says which targets sit behind a wall.
local function build(setup: Setup, blocked: { [number]: boolean }?)
	local histories: { [number]: any } = {}
	local currents: { [number]: Vector3 } = {}
	local walls: { [number]: boolean } = blocked or {}
	for id, spec in setup do
		currents[id] = spec.now
		if spec.before ~= nil then
			local history = PositionHistory.new(4)
			history:record(0, CFrame.new(spec.before), BODY)
			history:record(1, CFrame.new(spec.before), BODY)
			histories[id] = history
		end
	end
	return HitQuery.new({
		histories = histories,
		current = function(id: number): (CFrame?, Vector3?)
			local position: Vector3? = currents[id]
			if position == nil then
				return nil, nil
			end
			return CFrame.new(position), BODY
		end,
		lineOfSight = function(_from: Vector3, to: Vector3): boolean
			for id, position in currents do
				if walls[id] and position.X == to.X and position.Z == to.Z then
					return false
				end
			end
			return true
		end,
		config = {
			hitTolerance = LagComp.hitTolerance,
			requireLineOfSight = LagComp.requireLineOfSight,
			lineHeight = LagComp.lineHeight,
		},
	})
end

local function ids(list: { number }): string
	return table.concat(list, ",")
end

return function(t: TestKit.Kit)
	t.describe("HitQuery.query", function()
		t.it("a one-hit area with 3 enemies inside returns the 3, each once", function()
			local query = build({
				[1] = { now = Vector3.new(4, 0, 0) },
				[2] = { now = Vector3.new(5, 0, 1) },
				[3] = { now = Vector3.new(6, 0, -1) },
			})
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1, 2, 3, 2, 1 }))):toBe("1,2,3")
		end)

		t.it("an enemy outside the area is not hit", function()
			local query = build({ [1] = { now = Vector3.new(30, 0, 0) }, [2] = { now = Vector3.new(4, 0, 0) } })
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1, 2 }))):toBe("2")
		end)

		t.it("an enemy behind a Map wall is not hit", function()
			local query = build(
				{ [1] = { now = Vector3.new(4, 0, 0) }, [2] = { now = Vector3.new(5, 0, 0) } },
				{ [1] = true }
			)
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1, 2 }))):toBe("2")
		end)

		t.it("the wall is ignored when line of sight is not required", function()
			local query = build({ [1] = { now = Vector3.new(4, 0, 0) } }, { [1] = true })
			-- A fresh query with the check turned off.
			local open = HitQuery.new({
				histories = {},
				current = function(_id: number): (CFrame?, Vector3?)
					return CFrame.new(4, 0, 0), BODY
				end,
				lineOfSight = function(): boolean
					return false
				end,
				config = { hitTolerance = 1, requireLineOfSight = false, lineHeight = 6 },
			})
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1 }))):toBe("")
			t.expect(ids(open:query(AREA, ORIGIN, 0.5, { 1 }))):toBe("1")
		end)

		t.it("two positions: hit if the area touches the rewound one, even if the enemy left", function()
			local query = build({ [1] = { now = Vector3.new(40, 0, 0), before = Vector3.new(4, 0, 0) } })
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1 }))):toBe("1")
		end)

		t.it("two positions: hit if the area touches only the current one", function()
			local query = build({ [1] = { now = Vector3.new(4, 0, 0), before = Vector3.new(40, 0, 0) } })
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 1 }))):toBe("1")
		end)

		t.it("an enemy with no position anywhere is skipped", function()
			local query = build({ [1] = { now = Vector3.new(4, 0, 0) } })
			t.expect(ids(query:query(AREA, ORIGIN, 0.5, { 99, 1 }))):toBe("1")
		end)
	end)
end
