--!strict
-- DodgeHandler: accepted time, cooldown, invincibility, memory for the defenders (personagem 005).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local DodgeHandler =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("DodgeHandler"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LagConfig = require(Shared:WaitForChild("Config"):WaitForChild("LagComp"))
local Cooldowns = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Net"):WaitForChild("Cooldowns"))

local function setup(rtt: number?)
	local cooldowns = Cooldowns.new(0.08)
	local iframes: { [number]: number } = {}
	local handler = DodgeHandler.new({
		lag = LagConfig,
		cooldown = 1.2,
		rtt = function()
			return rtt or 0
		end,
		tryUse = function(playerId: number, key: string, cooldown: number, now: number)
			return cooldowns:tryUse(playerId, key, cooldown, now)
		end,
		setIFrames = function(playerId: number, untilTime: number)
			iframes[playerId] = untilTime
		end,
	})
	return handler, iframes
end

return function(t: TestKit.Kit)
	t.describe("DodgeHandler", function()
		t.it("aceita: invencível do tempo aceito até +0,4 s e lembra para os defensores", function()
			local handler, iframes = setup()
			local result = handler:handle(1, 99.95, 100)
			t.expect(result.accepted):toBe(true)
			t.expect(result.formatOk):toBe(true)
			t.expect(iframes[1]):toBeNear(99.95 + LagConfig.dodgeIFrames, 1e-9)
			t.expect(handler:dodgeTime(1)):toBeNear(99.95, 1e-9)
		end)

		t.it("dentro da recarga: recusa, diz quando volta e não muda nada", function()
			local handler, iframes = setup()
			handler:handle(1, 100, 100)
			local before = iframes[1]
			local second = handler:handle(1, 100.5, 100.5)
			t.expect(second.accepted):toBe(false)
			t.expect(second.cooldownEndsAt):toBeNear(101.2, 1e-9)
			t.expect(iframes[1]):toBe(before)
			t.expect(handler:dodgeTime(1)):toBeNear(100, 1e-9)
			t.expect(handler:handle(1, 101.2, 101.2).accepted):toBe(true)
		end)

		t.it("cada jogador tem a sua recarga", function()
			local handler = setup()
			handler:handle(1, 100, 100)
			t.expect(handler:handle(2, 100, 100).accepted):toBe(true)
		end)

		t.it("pressTime fora do formato usa o agora e avisa", function()
			local handler = setup()
			local result = handler:handle(1, 500, 100)
			t.expect(result.formatOk):toBe(false)
			t.expect(handler:dodgeTime(1)):toBe(100)
		end)

		t.it("o clique não volta mais que o rewind do ping; forget esquece", function()
			local handler = setup(0.1)
			handler:handle(1, 99.5, 100) -- pede 0,5 s atrás: o rewind do ping é menor que isso
			local accepted = handler:dodgeTime(1) :: number
			t.expect(accepted > 99.5):toBe(true)
			t.expect(accepted >= 100 - LagConfig.maxRewind - 1e-9):toBe(true)
			handler:forget(1)
			t.expect(handler:dodgeTime(1)):toBe(nil)
		end)
	end)
end
