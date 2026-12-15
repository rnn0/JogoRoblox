--!strict
-- CreditLedger: who earned kill credit (story combate/006, ADR-0007 §4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local CreditLedger =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("CreditLedger"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Combat"))

local ENEMY = 100

local function list(values: { number }): string
	return table.concat(values, ",")
end

return function(t: TestKit.Kit)
	t.describe("CreditLedger", function()
		t.it("9% earns no credit, 91% does", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 9)
			ledger:add(ENEMY, 2, 91)
			t.expect(list(ledger:creditList(ENEMY, 100, { 1, 2 }))):toBe("2")
		end)

		t.it("exactly 10% earns credit, and both players are listed", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 10)
			ledger:add(ENEMY, 2, 90)
			t.expect(list(ledger:creditList(ENEMY, 100, { 2, 1 }))):toBe("1,2")
		end)

		t.it("damage from several hits adds up, and the last hit's author is the killer", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 6)
			ledger:add(ENEMY, 2, 50)
			t.expect(ledger:lastAttacker(ENEMY)):toBe(2)
			ledger:add(ENEMY, 1, 6)
			t.expect(list(ledger:creditList(ENEMY, 100, { 1, 2 }))):toBe("1,2")
			t.expect(ledger:lastAttacker(ENEMY)):toBe(1)
		end)

		t.it("a player who left the server is not credited", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 50)
			ledger:add(ENEMY, 2, 50)
			t.expect(list(ledger:creditList(ENEMY, 100, { 2 }))):toBe("2")
		end)

		t.it("reset forgets the enemy; books are per enemy", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 50)
			ledger:add(ENEMY + 1, 1, 50)
			ledger:reset(ENEMY)
			t.expect(#ledger:creditList(ENEMY, 100, { 1 })):toBe(0)
			t.expect(ledger:lastAttacker(ENEMY)):toBe(nil)
			t.expect(list(ledger:creditList(ENEMY + 1, 100, { 1 }))):toBe("1")
		end)

		t.it("NaN and non-positive amounts are ignored; bad max HP gives no credit", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 0 / 0)
			ledger:add(ENEMY, 1, -5)
			ledger:add(ENEMY, 1, 0)
			t.expect(ledger:lastAttacker(ENEMY)):toBe(nil)
			ledger:add(ENEMY, 1, 50)
			t.expect(#ledger:creditList(ENEMY, 0, { 1 })):toBe(0)
			t.expect(#ledger:creditList(ENEMY, 0 / 0, { 1 })):toBe(0)
			t.expect(#ledger:creditList(999, 100, { 1 })):toBe(0)
		end)

		t.it("the 10% line uses the max HP at death", function()
			local ledger = CreditLedger.new({ config = Config })
			ledger:add(ENEMY, 1, 15)
			t.expect(#ledger:creditList(ENEMY, 100, { 1 })):toBe(1)
			t.expect(#ledger:creditList(ENEMY, 200, { 1 })):toBe(0)
		end)
	end)
end
