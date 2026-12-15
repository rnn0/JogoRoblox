--!strict
--[[
	The only server Script (ADR-0006): the composition root.
	Builds every system with `X.new(deps)`, registers remote handlers and
	connects one Heartbeat that runs the systems inside PerfMonitor:measure
	(ADR-0005). Systems are added here story by story.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

-- In the test place (test.project.json) the game must not start.
if ServerScriptService:GetAttribute("TestMode") then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local CatalogStore = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogStore"))
local NetConfig = require(Shared:WaitForChild("Config"):WaitForChild("Net"))
local NetSchema = require(Shared:WaitForChild("NetSchema"))
local Suspicion = require(script.Parent:WaitForChild("Net"):WaitForChild("Suspicion"))
local NetLog = require(script.Parent:WaitForChild("Net"):WaitForChild("Log"))
local RemoteGate = require(script.Parent:WaitForChild("Net"):WaitForChild("RemoteGate"))
local PlayerDataConfig = require(Shared:WaitForChild("Config"):WaitForChild("PlayerData"))
local PlayerData = require(script.Parent:WaitForChild("Data"):WaitForChild("PlayerData"))
local Schema = require(script.Parent:WaitForChild("Data"):WaitForChild("Schema"))
local LagCompConfig = require(Shared:WaitForChild("Config"):WaitForChild("LagComp"))
local PingService = require(script.Parent:WaitForChild("Combat"):WaitForChild("PingService"))
local CombatConfig = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local Health = require(script.Parent:WaitForChild("Combat"):WaitForChild("Health"))
local CombatState = require(script.Parent:WaitForChild("Combat"):WaitForChild("CombatState"))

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

-- Player data (dados-do-jogador/001). PlayerData is the only module that touches
-- ProfileStore (ADR-0002); the store name is picked in PlayerDataConfig.
local ProfileStore = require(ServerStorage:WaitForChild("Packages"):WaitForChild("ProfileStore"))
ProfileStore.SetConstant("AUTO_SAVE_PERIOD", PlayerDataConfig.autosaveInterval)

local function catalogHas(listName: string, id: string): boolean
	local catalog = catalogStore:get()
	if catalog == nil then
		return false
	end
	for _, entry in (catalog :: any)[listName] do
		if entry.id == id then
			return true
		end
	end
	return false
end

local playerData = PlayerData.new({
	-- Cast: ProfileStore's own type lists only `Steal` in StartSessionAsync params,
	-- but the code also takes `Cancel`, which PlayerData passes (ADR-0002 §3).
	store = ProfileStore.New(PlayerDataConfig.storeNameFor(RunService:IsStudio()), Schema.template()) :: any,
	catalog = {
		isKnownPower = function(powerId: string): boolean
			return catalogHas("powers", powerId)
		end,
		isKnownRarity = function(rarityId: string): boolean
			return catalogHas("rarities", rarityId)
		end,
	},
	clock = os.clock,
	config = PlayerDataConfig,
	log = function(message: string)
		warn(message)
	end,
	kick = function(player: Player, message: string)
		player:Kick(message)
	end,
})

-- Model of each combat entity (player character, enemy). Whoever registers an
-- entity in Health/CombatState also puts its model here, so the mirrors never mix
-- an enemy id with a player's UserId.
local entityModels: { [number]: Model } = {}

-- Server-side combat state (combate/004, ADR-0007 §2): the gate asks it whether a
-- player is alive or stunned; the client only reads the attributes.
local combatState = CombatState.new({
	config = CombatConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	attrWriter = function(id: number, state: string, stunEndsAt: number)
		local model: Model? = entityModels[id]
		if model ~= nil then
			model:SetAttribute("CombatState", state)
			model:SetAttribute("StunEndsAt", stunEndsAt)
		end
	end,
})

-- Network log and suspicion (rede-e-validacao/003): every event goes to the Output
-- and to a buffer of the last 200; above the limit the player is kicked (only logged
-- in Studio).
local netLog = NetLog.new({
	capacity = NetConfig.logCapacity,
	write = function(message: string)
		warn(message)
	end,
})
local suspicion = Suspicion.new({
	config = NetConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	kick = function(player: Player, message: string)
		player:Kick(message)
	end,
	log = function(message: string)
		netLog:add(message)
	end,
	isStudio = RunService:IsStudio(),
})

-- Remotes and the request gate (rede-e-validacao/001-003): rate, format, state.
local remoteGate = RemoteGate.new({
	schema = NetSchema,
	suspicion = suspicion,
	limits = NetConfig,
	log = function(message: string)
		netLog:add(message)
	end,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	getState = function(player: Player): string?
		return playerData:getState(player)
	end,
	isAlive = function(player: Player): boolean
		return combatState:isAlive(player)
	end,
	isStunned = function(player: Player): boolean
		return combatState:isStunned(player)
	end,
})
local remotes = remoteGate:start(ReplicatedStorage)

-- Each player's round trip (combate/001, ADR-0001 §1). The server pings through
-- the Net.Ping remote; the echo comes back through the gate (allowed while Loading).
local pingRemote = remotes:WaitForChild("Net"):WaitForChild("Ping") :: RemoteEvent
local pingService = PingService.new({
	config = LagCompConfig,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	getPlayers = function(): { Player }
		return Players:GetPlayers()
	end,
	send = function(player: Player, serverTime: number)
		pingRemote:FireClient(player, serverTime)
	end,
	networkPing = function(player: Player): number?
		-- In Studio the engine ignores simulated latency, so no cap there (ADR-0001 §1).
		if RunService:IsStudio() then
			return nil
		end
		return player:GetNetworkPing()
	end,
})
remoteGate:handle("Net.Ping", function(player: Player, serverTime: number)
	pingService:onEcho(player, serverTime)
end)

-- HP of every combat entity (combate/003, ADR-0007 §1). Players are registered
-- when their character spawns (personagem/003); enemies by their own stories.
local health = Health.new({
	config = CombatConfig,
	clock = function(): number
		return workspace:GetServerTimeNow()
	end,
	mirror = function(id: number, hp: number, maxHp: number)
		local model: Model? = entityModels[id]
		if model ~= nil then
			Health.writeMirror(model, model:FindFirstChildOfClass("Humanoid"), hp, maxHp)
		end
	end,
})

-- The single server loop (ADR-0005). PerfMonitor:measure wraps it in a later story.
RunService.Heartbeat:Connect(function()
	pingService:step()
	local now = workspace:GetServerTimeNow()
	health:stepRegen(now)
	combatState:step(now)
end)

local function onPlayerAdded(player: Player)
	playerData:loadAsync(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player: Player)
	remoteGate:forget(player)
	pingService:forget(player)
	suspicion:forget(player)
	health:remove(player.UserId)
	combatState:remove(player.UserId)
	entityModels[player.UserId] = nil
	playerData:release(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
