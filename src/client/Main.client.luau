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
local M1Input = require(script.Parent:WaitForChild("Input"):WaitForChild("M1Input"))
local CatalogConfig = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))

-- Camera limits, no Shift Lock, no reset button (personagem-e-controles/003).
task.spawn(CameraSetup.apply, Players.LocalPlayer, StarterGui, Controls, task.wait)

-- Echo of the server's Ping (combate/001, ADR-0001 §1): send the same number back
-- at once, so the server can measure this player's round trip.
local pingRemote = net:get("Net.Ping")
pingRemote.OnClientEvent:Connect(function(serverTime: number)
	pingRemote:FireServer(serverTime)
end)

-- Left click = M1 (personagem-e-controles). The area drawn is the first power's, provisional.
local m1Shape = CatalogConfig.powers[1].m1.shape
local m1Remote = net:get("Combat.M1")
M1Input.new({
	player = Players.LocalPlayer,
	mouse = Players.LocalPlayer:GetMouse(),
	input = game:GetService("UserInputService"),
	run = game:GetService("RunService"),
	camera = function()
		return workspace.CurrentCamera
	end,
	fire = function(aimDir: Vector3, origin: Vector3, pressTime: number)
		m1Remote:FireServer(aimDir, origin, pressTime)
	end,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	config = Controls,
	areaBox = if m1Shape.kind == "caixa" then { size = m1Shape.size, offset = m1Shape.offset } else nil,
}):start()
