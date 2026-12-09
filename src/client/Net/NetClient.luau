--!strict
--[[
	Client side of the remotes (ADR-0003 §1). Looks a remote up by its schema
	name ("Combat.M1") and listens to the server→client channels.
	The server creates every remote; the client never does.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NetConfig = require(Shared:WaitForChild("Config"):WaitForChild("Net"))
-- Used only for its type (`typeof(NetSchema)`); selene does not see type uses.
-- selene: allow(unused_variable)
local NetSchema = require(Shared:WaitForChild("NetSchema"))

export type Channel = "State" | "Result" | "Fx"

export type NetClient = {
	get: (self: NetClient, action: string) -> RemoteEvent,
	on: (self: NetClient, channel: Channel, fn: (...any) -> ()) -> RBXScriptConnection,
}

type Internal = NetClient & {
	schema: typeof(NetSchema),
	remotes: Instance,
}

local NetClient = {}
NetClient.__index = NetClient

-- WaitForChild with no short limit, warning once if it takes long (ADR-0003 §1).
local function waitFor(parent: Instance, name: string): Instance
	local child = parent:WaitForChild(name, NetConfig.remoteWaitWarningSeconds)
	if child == nil then
		warn(`[Rede] esperando {parent:GetFullName()}.{name} há {NetConfig.remoteWaitWarningSeconds} s`)
		child = parent:WaitForChild(name)
	end
	return child :: Instance
end

--- Builds a client over `ReplicatedStorage.Remotes` (or `remotes`, in tests).
function NetClient.new(schema: typeof(NetSchema), remotes: Instance?): NetClient
	local self = setmetatable({
		schema = schema,
		remotes = remotes or waitFor(ReplicatedStorage, "Remotes"),
	}, NetClient)
	return (self :: any) :: NetClient
end

--- The remote of an action. Errors if the action is not in the NetSchema.
function NetClient.get(self: Internal, action: string): RemoteEvent
	if self.schema.actions[action] == nil then
		error(`NetClient: a ação "{action}" não está no NetSchema`)
	end
	local areaName, actionName = self.schema.split(action)
	return waitFor(waitFor(self.remotes, areaName), actionName) :: RemoteEvent
end

--- Listens to a server→client channel.
function NetClient.on(self: Internal, channel: Channel, fn: (...any) -> ()): RBXScriptConnection
	local remote = waitFor(self.remotes, channel)
	if remote:IsA("UnreliableRemoteEvent") then
		return remote.OnClientEvent:Connect(fn)
	end
	return (remote :: RemoteEvent).OnClientEvent:Connect(fn)
end

return NetClient
