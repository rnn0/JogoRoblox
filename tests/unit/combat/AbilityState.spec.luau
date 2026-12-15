--!strict
-- AbilityState (story habilidades-qer/001): one ability at a time, dodge cancels before the first hit.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local AbilityState =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("AbilityState"))

return function(t: TestKit.Kit)
	t.describe("AbilityState", function()
		t.it("ocupado do uso até o último golpe; antes do primeiro ainda dá para cancelar", function()
			local state = AbilityState.new()
			state:start(1, 10.5, 11.5)
			t.expect(state:busy(1, 10)):toBe(true)
			t.expect(state:preparing(1, 10.4)):toBe(true)
			t.expect(state:preparing(1, 10.5)):toBe(false)
			t.expect(state:busy(1, 11.4)):toBe(true)
			t.expect(state:busy(1, 11.5)):toBe(false)
		end)

		t.it("cancelar libera na hora; outro jogador não é afetado", function()
			local state = AbilityState.new()
			state:start(1, 10.5, 11.5)
			state:start(2, 10.5, 11.5)
			state:cancel(1)
			t.expect(state:busy(1, 10)):toBe(false)
			t.expect(state:busy(2, 10)):toBe(true)
			state:forget(2)
			t.expect(state:busy(2, 10)):toBe(false)
		end)

		t.it("jogador que nunca usou nada não está ocupado", function()
			local state = AbilityState.new()
			t.expect(state:busy(9, 1)):toBe(false)
			t.expect(state:preparing(9, 1)):toBe(false)
		end)
	end)
end
