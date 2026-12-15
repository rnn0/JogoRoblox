--!strict
--[[
	The only client LocalScript (ADR-0006): builds input, HUD, effects and
	camera controllers with `X.new(deps)`. Controllers are added story by story.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- In the test place the game must not start. ServerScriptService is not
-- replicated, so the test project also marks ReplicatedStorage for the client.
if ReplicatedStorage:GetAttribute("TestMode") then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NetSchema = require(Shared:WaitForChild("NetSchema"))
local NetClient = require(script.Parent:WaitForChild("Net"):WaitForChild("NetClient"))

local CameraSetup = require(Shared:WaitForChild("Camera"):WaitForChild("CameraSetup"))
local Controls = require(Shared:WaitForChild("Config"):WaitForChild("Controls"))

local net = NetClient.new(NetSchema)

-- Camera limits, no Shift Lock, no reset button (personagem-e-controles/003).
task.spawn(CameraSetup.apply, Players.LocalPlayer, StarterGui, Controls, task.wait)

-- Echo of the server's Ping (combate/001, ADR-0001 §1): send the same number back
-- at once, so the server can measure this player's round trip.
local pingRemote = net:get("Net.Ping")
pingRemote.OnClientEvent:Connect(function(serverTime: number)
	pingRemote:FireServer(serverTime)
end)
