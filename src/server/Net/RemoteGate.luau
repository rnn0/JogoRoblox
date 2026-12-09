--!strict
--[[
	Every client request goes through here (ADR-0003 §3, GDD rede-e-validacao
	rules 5–9). Order: rate → format → state → handler.

	Story net-001 builds the format step and the handler call. The rate and
	state steps are added by story net-002; real suspicion and the kick by
	story net-003 (here `suspicion` is whatever the composition root injects).

	`process` is the pure core the tests drive; `start` creates the remotes from
	the NetSchema and feeds `process` from OnServerEvent.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Used only for its type (`typeof(NetSchema)`); selene does not see type uses.
-- selene: allow(unused_variable)
local NetSchema = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NetSchema"))

export type ProcessOutcome = "ok" | "rate" | "format" | "state" | "error"
export type Handler = (player: Player, ...any) -> ()

--- Receives suspicion points (story net-003 provides the real one).
export type SuspicionSink = {
	add: (self: any, player: Player, points: number, reason: string) -> (),
}

export type Deps = {
	schema: typeof(NetSchema),
	suspicion: SuspicionSink,
	formatInvalidPoints: number,
	log: (message: string) -> (),
}

--- Raw arguments as table.pack gives them: `n` counts trailing nils too.
export type PackedArgs = { n: number, [number]: any }

export type RemoteGate = {
	handle: (self: RemoteGate, action: string, handler: Handler) -> (),
	process: (self: RemoteGate, player: Player, action: string, args: PackedArgs) -> ProcessOutcome,
	start: (self: RemoteGate, parent: Instance) -> Folder,
}

type Internal = RemoteGate & {
	deps: Deps,
	handlers: { [string]: Handler },
}

local RemoteGate = {}
RemoteGate.__index = RemoteGate

-- debug.traceback fails on a non-string message (e.g. error({...})), which would
-- lose the reason; tostring keeps it.
local function traceback(err: any): string
	return debug.traceback(tostring(err), 2)
end

--- Builds a gate. Nothing is listened to until `start`.
function RemoteGate.new(deps: Deps): RemoteGate
	local self = setmetatable({
		deps = deps,
		handlers = {},
	}, RemoteGate)
	return (self :: any) :: RemoteGate
end

--- Registers the one handler of an action. The handler gets only
--- `(player, ...validated args)`, never the remote or the raw values.
function RemoteGate.handle(self: Internal, action: string, handler: Handler)
	if self.deps.schema.actions[action] == nil then
		error(`RemoteGate: a ação "{action}" não está no NetSchema`)
	end
	if self.handlers[action] ~= nil then
		error(`RemoteGate: a ação "{action}" já tem handler`)
	end
	self.handlers[action] = handler
end

--- Runs one request through the checks and, if it passes, its handler.
--- Missing arguments fail the format check; extra arguments are dropped.
function RemoteGate.process(self: Internal, player: Player, action: string, args: PackedArgs): ProcessOutcome
	local spec = self.deps.schema.actions[action]
	if spec == nil then
		-- Remotes come only from the schema, so this is a programming error.
		self.deps.log(`[Rede] pedido para ação fora do esquema: {action}`)
		return "error"
	end

	-- Rate (story net-002) goes here.

	local count = #spec.args
	local clean = table.create(count)
	for i, validator in spec.args do
		-- A missing argument is nil, which no validator accepts.
		local ok, value = validator(args[i])
		if not ok then
			local reason = `formato inválido em {action}, argumento {i}`
			self.deps.suspicion:add(player, self.deps.formatInvalidPoints, reason)
			self.deps.log(`[Rede] {player.Name}: {reason}`)
			return "format"
		end
		clean[i] = value
	end

	-- State (story net-002) goes here.

	local handler = self.handlers[action]
	if handler == nil then
		return "error"
	end
	-- Cast: xpcall's type gives only `ok` when the handler returns nothing, but on
	-- failure the second value is the traceback.
	local ok, trace = (xpcall :: any)(handler, traceback, player, table.unpack(clean, 1, count))
	if not ok then
		self.deps.log(`[Rede] erro no handler de {action}: {trace}`)
		return "error"
	end
	return "ok"
end

--- Creates Remotes/<Area>/<Action> for every action and Remotes/<Channel> for
--- the server→client channels under `parent`, and connects each action remote.
function RemoteGate.start(self: Internal, parent: Instance): Folder
	local root = Instance.new("Folder")
	root.Name = "Remotes"

	local areas: { [string]: Folder? } = {}
	for action in self.deps.schema.actions do
		local areaName, actionName = self.deps.schema.split(action)
		if areas[areaName] == nil then
			local folder = Instance.new("Folder")
			folder.Name = areaName
			folder.Parent = root
			areas[areaName] = folder
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = actionName
		remote.Parent = areas[areaName]
		remote.OnServerEvent:Connect(function(player: Player, ...: any)
			self:process(player, action, table.pack(...))
		end)
	end

	for channel, kind in self.deps.schema.serverToClient do
		local remote: Instance = if kind == "unreliable"
			then Instance.new("UnreliableRemoteEvent")
			else Instance.new("RemoteEvent")
		remote.Name = channel
		remote.Parent = root
	end

	root.Parent = parent
	return root
end

return RemoteGate
