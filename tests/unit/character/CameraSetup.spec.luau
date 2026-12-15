--!strict
-- CameraSetup (story personagem-e-controles/003): zoom, Shift Lock and reset button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraSetup = require(Shared:WaitForChild("Camera"):WaitForChild("CameraSetup"))
local Controls = require(Shared:WaitForChild("Config"):WaitForChild("Controls"))

local function fakePlayer(): CameraSetup.PlayerLike
	return { CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128, DevEnableMouseLock = true }
end

return function(t: TestKit.Kit)
	t.describe("CameraSetup.apply", function()
		t.it("zoom entre 10 e 28 studs, sem Shift Lock e sem botão de reset", function()
			local player = fakePlayer()
			local calls: { any } = {}
			local starterGui = {
				SetCore = function(_self: any, name: string, value: any)
					table.insert(calls, { name, value })
				end,
			}
			CameraSetup.apply(player, starterGui, Controls, function() end)
			t.expect(player.CameraMinZoomDistance):toBe(10)
			t.expect(player.CameraMaxZoomDistance):toBe(28)
			t.expect(player.DevEnableMouseLock):toBe(false)
			t.expect(#calls):toBe(1)
			t.expect(calls[1][1]):toBe("ResetButtonCallback")
			t.expect(calls[1][2]):toBe(false)
		end)

		t.it("tenta de novo enquanto o SetCore ainda não está pronto", function()
			local player = fakePlayer()
			local attempts = 0
			local waited = 0
			local starterGui = {
				SetCore = function(_self: any, _name: string, _value: any)
					attempts += 1
					if attempts < 3 then
						error("core scripts not ready")
					end
				end,
			}
			CameraSetup.apply(player, starterGui, Controls, function(seconds: number)
				waited += seconds
			end)
			t.expect(attempts):toBe(3)
			t.expect(waited):toBe(1)
		end)

		t.it("desiste depois de 10 tentativas, sem derrubar o resto", function()
			local player = fakePlayer()
			local attempts = 0
			local starterGui = {
				SetCore = function()
					attempts += 1
					error("never ready")
				end,
			}
			CameraSetup.apply(player, starterGui, Controls, function() end)
			t.expect(attempts):toBe(10)
			t.expect(player.CameraMaxZoomDistance):toBe(28)
		end)
	end)
end
