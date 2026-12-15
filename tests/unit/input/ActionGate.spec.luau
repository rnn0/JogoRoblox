--!strict
-- ActionGate and DodgeDirection (story personagem-e-controles/004 and 005).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Input = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Input")
local ActionGate = require(Input:WaitForChild("ActionGate"))
local DodgeDirection = require(Input:WaitForChild("DodgeDirection"))

local WALK = { stunWalkFactor = 0.3, m1WalkFactor = 0.5 }

local function free(): ActionGate.Snapshot
	return { combatState = "Free", stunEndsAt = 0, menuOpen = false, windupEndsAt = nil, m1Active = false }
end

return function(t: TestKit.Kit)
	t.describe("ActionGate.can", function()
		t.it("livre: tudo sai", function()
			t.expect(ActionGate.can("m1", free(), 10)):toBe(true)
			t.expect(ActionGate.can("ability", free(), 10)):toBe(true)
			t.expect(ActionGate.can("dodge", free(), 10)):toBe(true)
		end)

		t.it("atordoado até StunEndsAt: nada sai; depois, volta", function()
			local s = free()
			s.stunEndsAt = 10.3
			t.expect(ActionGate.can("m1", s, 10)):toBe(false)
			t.expect(ActionGate.can("dodge", s, 10.2)):toBe(false)
			t.expect(ActionGate.can("m1", s, 10.3)):toBe(true)
		end)

		t.it("estado Stunned bloqueia mesmo sem StunEndsAt; Dead bloqueia tudo", function()
			local s = free()
			s.combatState = "Stunned"
			t.expect(ActionGate.can("ability", s, 10)):toBe(false)
			s.combatState = "Dead"
			t.expect(ActionGate.can("m1", s, 10)):toBe(false)
		end)

		t.it("menu aberto bloqueia a luta", function()
			local s = free()
			s.menuOpen = true
			t.expect(ActionGate.can("m1", s, 10)):toBe(false)
			t.expect(ActionGate.can("ability", s, 10)):toBe(false)
		end)

		t.it(
			"habilidade em preparo bloqueia M1 e outra habilidade, mas a esquiva a cancela; no fim de um M1 a esquiva sai",
			function()
				local s = free()
				s.windupEndsAt = 10.5
				t.expect(ActionGate.can("ability", s, 10.2)):toBe(false)
				t.expect(ActionGate.can("m1", s, 10.2)):toBe(false)
				t.expect(ActionGate.can("dodge", s, 10.2)):toBe(true)
				t.expect(ActionGate.can("ability", s, 10.5)):toBe(true)
				local m1 = free()
				m1.m1Active = true
				t.expect(ActionGate.can("dodge", m1, 10)):toBe(true)
			end
		)
	end)

	t.describe("ActionGate.walkFactor", function()
		t.it("30% atordoado, 50% batendo, 100% livre, 0 morto", function()
			local s = free()
			t.expect(ActionGate.walkFactor(s, 10, WALK)):toBe(1)
			s.m1Active = true
			t.expect(ActionGate.walkFactor(s, 10, WALK)):toBe(0.5)
			s.stunEndsAt = 11
			t.expect(ActionGate.walkFactor(s, 10, WALK)):toBe(0.3)
			t.expect(ActionGate.walkFactor(s, 11, WALK)):toBe(0.5)
			s.combatState = "Dead"
			t.expect(ActionGate.walkFactor(s, 10, WALK)):toBe(0)
		end)

		t.it("menu aberto não mexe na velocidade", function()
			local s = free()
			s.menuOpen = true
			t.expect(ActionGate.walkFactor(s, 10, WALK)):toBe(1)
		end)
	end)

	t.describe("DodgeDirection.pick", function()
		t.it("segue as teclas (horizontal, unitário); sem tecla, para trás", function()
			local d = DodgeDirection.pick(Vector3.new(0, 0, -2), Vector3.new(1, 0, 0))
			t.expect(d.Z):toBeNear(-1, 1e-6)
			t.expect(d.Y):toBe(0)
			local back = DodgeDirection.pick(Vector3.zero, Vector3.new(0, 0.5, -1))
			t.expect(back.Z):toBeNear(1, 1e-6)
			t.expect(back.Y):toBe(0)
		end)

		t.it("sem tecla e olhando reto para cima/baixo: nunca vetor zero", function()
			local d = DodgeDirection.pick(Vector3.zero, Vector3.new(0, 1, 0))
			t.expect(d.Magnitude):toBeNear(1, 1e-6)
		end)
	end)
end
