--!strict
-- CombatState: stun, in-combat window, effects and the gate's stun refusal
-- (story combate/004, ADR-0007 §2). Clock and attribute writer are injected.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local CombatState = require(Server:WaitForChild("Combat"):WaitForChild("CombatState"))
local RemoteGate = require(Server:WaitForChild("Net"):WaitForChild("RemoteGate"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local NetConfig = require(Shared:WaitForChild("Config"):WaitForChild("Net"))
local NetSchema = require(Shared:WaitForChild("NetSchema"))

local ID = 7
local EPS = 1e-9
local AIM = Vector3.new(1, 0, 0)
local ORIGIN = Vector3.new(0, 5, 0)

type Written = { state: string, stunEndsAt: number }

-- A CombatState at server time `clock.now`, with ID registered; `written` holds
-- the last attributes sent.
local function newState()
	local clock = { now = 100 }
	local written: Written = { state = "", stunEndsAt = -1 }
	local state = CombatState.new({
		config = Config,
		clock = function(): number
			return clock.now
		end,
		attrWriter = function(_id: number, value: string, stunEndsAt: number)
			written.state = value
			written.stunEndsAt = stunEndsAt
		end,
	})
	state:register(ID)
	return state, clock, written
end

return function(t: TestKit.Kit)
	t.describe("CombatState.applyStun", function()
		t.it("0,3 e 0,6 no mesmo quadro: StunEndsAt = agora + 0,6 (o maior, sem somar)", function()
			local state, clock, written = newState()
			state:applyStun(ID, 0.3)
			state:applyStun(ID, 0.6)
			t.expect(written.state):toBe("Stunned")
			t.expect(written.stunEndsAt):toBeNear(clock.now + 0.6, EPS)
		end)

		t.it("um atordoamento menor depois de um maior não encurta o maior", function()
			local state, clock, written = newState()
			state:applyStun(ID, 0.6)
			clock.now += 0.1
			state:applyStun(ID, 0.3)
			t.expect(written.stunEndsAt):toBeNear(100.6, EPS)
		end)

		t.it("acabado o tempo volta a Free, e o step atualiza o atributo", function()
			local state, clock, written = newState()
			state:applyStun(ID, 0.3)
			clock.now += 0.3
			state:step(clock.now)
			t.expect(written.state):toBe("Free")
			t.expect(state:get(ID)):toBe("Free")
		end)

		t.it("quem está Dead não fica atordoado", function()
			local state = newState()
			state:setState(ID, "Dead")
			state:applyStun(ID, 0.6)
			t.expect(state:get(ID)):toBe("Dead")
		end)
	end)

	t.describe("CombatState.inCombat", function()
		t.it("dano há 4,9 s: em combate; 5,1 s: fora; exatamente 5,0 s: fora", function()
			local state, clock = newState()
			state:noteDamage(ID, nil, 100)
			clock.now = 104.9
			t.expect(state:inCombat(ID)):toBe(true)
			clock.now = 105.1
			t.expect(state:inCombat(ID)):toBe(false)
			clock.now = 105
			t.expect(state:inCombat(ID)):toBe(false)
		end)

		t.it("causar dano também conta; sem dano nenhum está fora", function()
			local state, clock = newState()
			state:register(8)
			t.expect(state:inCombat(8)):toBe(false)
			state:noteDamage(99, 8, 100)
			clock.now = 102
			t.expect(state:inCombat(8)):toBe(true)
		end)
	end)

	t.describe("CombatState efeitos", function()
		t.it("efeito vale até o fim marcado, com o valor", function()
			local state, clock = newState()
			state:setEffect(ID, "shield", 101, 0.5)
			local active, value = state:effect(ID, "shield")
			t.expect(active):toBe(true)
			t.expect(value):toBe(0.5)
			clock.now = 101
			t.expect((state:effect(ID, "shield"))):toBe(false)
		end)
	end)

	t.describe("RemoteGate com CombatState", function()
		t.it("Stunned mandando Combat.M1 ou Combat.Dodge: Denied e o handler não roda", function()
			local state = newState()
			local player = ({ Name = "Tester", UserId = ID } :: any) :: Player
			local denials: { any } = {}
			local time = 0
			local gate = RemoteGate.new({
				schema = NetSchema,
				suspicion = { add = function() end },
				limits = NetConfig,
				log = function() end,
				now = function(): number
					time += 10
					return time
				end,
				getState = function(): string?
					return "Loaded"
				end,
				isAlive = function(p: Player): boolean
					return state:isAlive(p)
				end,
				isStunned = function(p: Player): boolean
					return state:isStunned(p)
				end,
				sendResult = function(_p: Player, kind: string, payload: any)
					table.insert(denials, { kind = kind, reason = payload.reason })
				end,
			})
			local calls = 0
			gate:handle("Combat.M1", function()
				calls += 1
			end)
			gate:handle("Combat.Dodge", function()
				calls += 1
			end)
			gate:handle("Loadout.SetActive", function()
				calls += 1
			end)

			state:applyStun(ID, 0.6)
			t.expect(gate:process(player, "Combat.M1", table.pack(AIM, ORIGIN, 100))):toBe("state")
			t.expect(gate:process(player, "Combat.Dodge", table.pack(AIM, 100))):toBe("state")
			t.expect(calls):toBe(0)
			t.expect(#denials):toBe(2)
			t.expect(denials[1].kind):toBe("Denied")
			t.expect(denials[1].reason):toBe("stunned")
			-- interface actions still pass while stunned
			t.expect(gate:process(player, "Loadout.SetActive", table.pack(1))):toBe("ok")
		end)

		t.it("morto: isAlive falso", function()
			local state = newState()
			local player = ({ Name = "Tester", UserId = ID } :: any) :: Player
			t.expect(state:isAlive(player)):toBe(true)
			state:setState(ID, "Dead")
			t.expect(state:isAlive(player)):toBe(false)
		end)
	end)
end
