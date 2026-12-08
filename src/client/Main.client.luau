--!strict
--[[
	The only client LocalScript (ADR-0006): builds input, HUD, effects and
	camera controllers with `X.new(deps)`. Controllers are added story by story.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- In the test place the game must not start. ServerScriptService is not
-- replicated, so the test project also marks ReplicatedStorage for the client.
if ReplicatedStorage:GetAttribute("TestMode") then
	return
end
