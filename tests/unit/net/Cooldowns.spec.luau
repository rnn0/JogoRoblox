--!strict
-- Cooldowns on the server clock (story rede-e-validacao/002, GDD formula 2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Cooldowns = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Net"):WaitForChild("Cooldowns"))
local NetConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Net"))

-- The GDD example: Soco Distante, cooldown 4 s, used at 10.00 s.
local KEY = "espirito_punho.E"
local COOLDOWN = 4
local USED_AT = 10

local function player(name: string): any
	return { Name = name }
end

return function(t: TestKit.Kit)
	t.describe("Cooldowns", function()
		t.it("recarga de 4 s usada em 10,00: aceita em 13,95", function()
			local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
			local p = player("A")
			cooldowns:tryUse(p, KEY, COOLDOWN, USED_AT)

			local ok, endsAt = cooldowns:tryUse(p, KEY, COOLDOWN, 13.95)

			t.expect(ok):toBe(true)
			t.expect(endsAt):toBeNear(13.95 + COOLDOWN, 1e-9)
		end)

		t.it("recarga de 4 s usada em 10,00: negada em 13,90 e diz quando acaba", function()
			local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
			local p = player("A")
			cooldowns:tryUse(p, KEY, COOLDOWN, USED_AT)

			local ok, endsAt = cooldowns:tryUse(p, KEY, COOLDOWN, 13.90)

			t.expect(ok):toBe(false)
			t.expect(endsAt):toBe(USED_AT + COOLDOWN)
		end)

		t.it("uso negado não reinicia a recarga", function()
			local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
			local p = player("A")
			cooldowns:tryUse(p, KEY, COOLDOWN, USED_AT)
			cooldowns:tryUse(p, KEY, COOLDOWN, 12)

			t.expect((cooldowns:tryUse(p, KEY, COOLDOWN, 13.95))):toBe(true)
		end)

		t.it("primeiro uso é sempre aceito; jogadores e chaves são separados", function()
			local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
			local a, b = player("A"), player("B")
			cooldowns:tryUse(a, KEY, COOLDOWN, USED_AT)

			t.expect((cooldowns:tryUse(b, KEY, COOLDOWN, USED_AT))):toBe(true)
			t.expect((cooldowns:tryUse(a, "outra", COOLDOWN, USED_AT))):toBe(true)
		end)

		t.it("forget apaga as recargas do jogador", function()
			local cooldowns = Cooldowns.new(NetConfig.cooldownGrace)
			local p = player("A")
			cooldowns:tryUse(p, KEY, COOLDOWN, USED_AT)
			cooldowns:forget(p)

			t.expect((cooldowns:tryUse(p, KEY, COOLDOWN, USED_AT + 0.1))):toBe(true)
		end)

		t.it("cooldownGrace fica abaixo do menor cooldown (0,3 s do M1)", function()
			t.expect(NetConfig.cooldownGrace < 0.3):toBe(true)
		end)
	end)
end
