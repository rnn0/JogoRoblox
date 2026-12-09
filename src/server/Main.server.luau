--!strict
--[[
	The only server Script (ADR-0006): the composition root.
	Builds every system with `X.new(deps)`, registers remote handlers and
	connects one Heartbeat that runs the systems inside PerfMonitor:measure
	(ADR-0005). Systems are added here story by story.
]]

local ServerScriptService = game:GetService("ServerScriptService")

-- In the test place (test.project.json) the game must not start.
if ServerScriptService:GetAttribute("TestMode") then
	return
end
