--!strict
--[[
	The only server Script (ADR-0006): the composition root.
	Builds every system with `X.new(deps)`, registers remote handlers and
	connects one Heartbeat that runs the systems inside PerfMonitor:measure
	(ADR-0005). Systems are added here story by story.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- In the test place (test.project.json) the game must not start.
if ServerScriptService:GetAttribute("TestMode") then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local CatalogStore = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogStore"))

-- Power catalog (catalogo-de-poderes/001). A refused catalog shows in red in the
-- Output; with no previous valid catalog the server cannot run.
local catalogStore = CatalogStore.new({
	reportError = function(message: string)
		task.spawn(error, `[Catalogo] {message}`)
	end,
	reportWarning = function(message: string)
		warn(`[Catalogo] {message}`)
	end,
})
if not catalogStore:load(Catalog) then
	error("[Catalogo] o catálogo de poderes é inválido e não há versão anterior: o servidor não pode ligar")
end
