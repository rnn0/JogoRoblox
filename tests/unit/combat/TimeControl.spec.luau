--!strict
-- TimeControl (story habilidades-qer/006): freeze, stored damage, immunity, boss slow.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local TimeControl =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("TimeControl"))

local function make()
	local scales: { { id: number, factor: number } } = {}
	local released: { { id: number, stored: number, owner: number? } } = {}
	local control = TimeControl.new({
		config = { freezeImmunity = 4, bossSlowFactor = 0.5 },
		onScale = function(id, factor)
			table.insert(scales, { id = id, factor = factor })
		end,
		onRelease = function(id, stored, owner)
			table.insert(released, { id = id, stored = stored, owner = owner })
		end,
	})
	return control, scales, released
end

return function(t: TestKit.Kit)
	t.describe("TimeControl.freeze", function()
		t.it("congela por 2 s, guarda o dano e o solta de uma vez; depois fica imune 4 s", function()
			local control, scales, released = make()
			t.expect(control:freeze(-1, 10, 2, 7, false)):toBe("frozen")
			t.expect(scales[1].factor):toBe(0)
			t.expect(control:store(-1, 30, 10.5)):toBe(true)
			t.expect(control:store(-1, 40, 11)):toBe(true)
			control:step(11.9)
			t.expect(#released):toBe(0)
			control:step(12)
			t.expect(#released):toBe(1)
			t.expect(released[1].stored):toBe(70)
			t.expect(released[1].owner):toBe(7)
			t.expect(scales[#scales].factor):toBe(1)
			t.expect(control:store(-1, 5, 12.1)):toBe(false)
			t.expect(control:freeze(-1, 13, 2, 7, false)):toBe("immune")
			t.expect(control:freeze(-1, 16, 2, 7, false)):toBe("frozen")
		end)

		t.it("segundo congelamento não acumula nem renova", function()
			local control = make()
			control:freeze(-1, 10, 2, 7, false)
			t.expect(control:freeze(-1, 11, 2, 8, false)):toBe("already")
			t.expect(control:isFrozen(-1, 11.9)):toBe(true)
			t.expect(control:isFrozen(-1, 12)):toBe(false)
		end)

		t.it("sem dano guardado, nada é aplicado ao soltar", function()
			local control, _, released = make()
			control:freeze(-1, 10, 2, 7, false)
			control:step(12)
			t.expect(#released):toBe(0)
		end)

		t.it("quem parou o tempo morre: o tempo volta na hora, só do que era dele", function()
			local control, _, released = make()
			control:freeze(-1, 10, 2, 7, false)
			control:freeze(-2, 10, 2, 8, false)
			control:store(-1, 20, 10.5)
			control:ownerGone(7, 10.6)
			t.expect(#released):toBe(1)
			t.expect(released[1].stored):toBe(20)
			t.expect(control:isFrozen(-1, 10.7)):toBe(false)
			t.expect(control:isFrozen(-2, 10.7)):toBe(true)
		end)

		t.it("chefe não congela: fica 50% mais lento pelo mesmo tempo e o dano entra na hora", function()
			local control, scales = make()
			t.expect(control:freeze(-3, 10, 2, 7, true)):toBe("slowed")
			t.expect(scales[1].factor):toBe(0.5)
			t.expect(control:store(-3, 10, 10.5)):toBe(false)
			control:step(12)
			t.expect(scales[#scales].factor):toBe(1)
		end)
	end)

	t.describe("TimeControl.slow", function()
		t.it("Lento 40% por 2 s e volta ao normal; um lento mais forte não é trocado por um fraco", function()
			local control, scales = make()
			control:slow(-1, 10, 2, 0.6)
			t.expect(scales[1].factor):toBe(0.6)
			control:slow(-1, 10.5, 2, 0.8)
			t.expect(#scales):toBe(1)
			control:step(12)
			t.expect(scales[#scales].factor):toBe(1)
		end)

		t.it("forget apaga o inimigo", function()
			local control = make()
			control:freeze(-1, 10, 2, 7, false)
			control:forget(-1)
			t.expect(control:isFrozen(-1, 10.5)):toBe(false)
		end)
	end)
end
