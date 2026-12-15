--!strict
--[[
	Every client request goes through here (ADR-0003 §3, GDD rede-e-validacao
	rules 5–9). Order: rate → format → state → handler.

	Story net-001 built the format step and the handler call; story net-002 adds
	the rate step (one TokenBucket per player and action) and the state step
	(PlayerData state, alive). Real suspicion and the kick are story net-003
	(here `suspicion` is whatever the composition root injects).

	`process` is the pure core the tests drive; `start` creates the remotes from
	the NetSchema and feeds `process` from OnServerEvent.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Used only for its type (`typeof(NetSchema)`); selene does not see type uses.
-- selene: allow(unused_variable)
local NetSchema = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NetSchema"))
local TokenBucket = require(script.Parent.TokenBucket)

export type ProcessOutcome = "ok" | "rate" | "format" | "state" | "error"
export type Handler = (player: Player, ...any) -> ()

--- Receives suspicion points (story net-003 provides the real one).
export type SuspicionSink = {
	add: (self: any, player: Player, points: number, reason: string) -> (),
}

--- Limits the gate reads (Config/Net in the game).
export type Limits = {
	formatInvalidPoints: number,
	rateAbuseFactor: number,
	rateAbuseWindow: number,
	rateAbusePoints: number,
}

export type Deps = {
	schema: typeof(NetSchema),
	suspicion: SuspicionSink,
	limits: Limits,
	log: (message: string) -> (),
	--- Server time (`workspace:GetServerTimeNow()`); never os.clock (ADR-0003).
	now: () -> number,
	--- The player's data state (PlayerData:getState); nil = no session yet.
	getState: (player: Player) -> string?,
	--- Whether the character is alive. CombatState provides it (ADR-0007); until
	--- then everyone counts as alive.
	isAlive: ((player: Player) -> boolean)?,
	--- Whether the character is Stunned (CombatState, ADR-0007 §2); actions marked
	--- refusedWhenStunned are then denied.
	isStunned: ((player: Player) -> boolean)?,
	--- Sends Result("Denied", payload) to one player. `start` fills it in from the
	--- Result remote when the composition root leaves it out.
	sendResult: ((player: Player, kind: string, payload: any) -> ())?,
}

-- Per player and action: the bucket, and the count of requests in the current
-- abuse window (formula 4: more than factor × refillRate in one window).
type RateState = {
	bucket: TokenBucket.TokenBucket,
	windowStart: number,
	windowCount: number,
	flagged: boolean,
}

--- Raw arguments as table.pack gives them: `n` counts trailing nils too.
export type PackedArgs = { n: number, [number]: any }

export type RemoteGate = {
	handle: (self: RemoteGate, action: string, handler: Handler) -> (),
	process: (self: RemoteGate, player: Player, action: string, args: PackedArgs) -> ProcessOutcome,
	start: (self: RemoteGate, parent: Instance) -> Folder,
	forget: (self: RemoteGate, player: Player) -> (),
	rejectServerOnly: (self: RemoteGate, player: Player, channel: string) -> (),
}

type Internal = RemoteGate & {
	deps: Deps,
	handlers: { [string]: Handler },
	rates: { [Player]: { [string]: RateState } },
	sendResult: ((player: Player, kind: string, payload: any) -> ())?,
}

local RemoteGate = {}
RemoteGate.__index = RemoteGate

-- debug.traceback fails on a non-string message (e.g. error({...})), which would
-- lose the reason; tostring keeps it.
local function traceback(err: any): string
	return debug.traceback(tostring(err), 2)
end

-- Rate step (GDD formula 1). Above the limit the request is dropped in silence;
-- far above human speed it also gives suspicion, once per window.
local function passesRate(
	self: Internal,
	player: Player,
	action: string,
	rate: { bucketSize: number, refillRate: number }
): boolean
	local now = self.deps.now()
	local limits = self.deps.limits
	local perPlayer = self.rates[player]
	if perPlayer == nil then
		perPlayer = {}
		self.rates[player] = perPlayer
	end
	local state = perPlayer[action]
	if state == nil then
		state = {
			bucket = TokenBucket.new(rate.bucketSize, rate.refillRate, now),
			windowStart = now,
			windowCount = 0,
			flagged = false,
		}
		perPlayer[action] = state
	end

	-- A clock that goes backwards also starts a new window, so old requests are not
	-- counted against the player.
	local elapsed = now - state.windowStart
	if elapsed < 0 or elapsed >= limits.rateAbuseWindow then
		state.windowStart = now
		state.windowCount = 0
		state.flagged = false
	end
	state.windowCount += 1
	if not state.flagged and state.windowCount > limits.rateAbuseFactor * rate.refillRate then
		state.flagged = true
		local reason = `frequência acima de {limits.rateAbuseFactor}x o limite em {action}`
		self.deps.suspicion:add(player, limits.rateAbusePoints, reason)
		self.deps.log(`[Rede] {player.Name}: {reason}`)
	end

	return state.bucket:take(now)
end

-- State step (GDD rule 7, ADR-0003 §3 step 3). Returns why the request is
-- refused, or nil if it may go on.
local function stateRefusal(self: Internal, player: Player, spec: NetSchema.ActionSpec): string?
	local state = self.deps.getState(player)
	if state == "Loading" then
		if not spec.whenLoading then
			return "loading"
		end
	elseif state == "ReadOnly" then
		if not spec.readOnlyOk then
			return "readOnly"
		end
	elseif state ~= "Loaded" then
		return "notLoaded"
	end
	local isAlive = self.deps.isAlive
	if not spec.whenDead and isAlive ~= nil and not isAlive(player) then
		return "dead"
	end
	local isStunned = self.deps.isStunned
	if spec.refusedWhenStunned and isStunned ~= nil and isStunned(player) then
		return "stunned"
	end
	return nil
end

--- Builds a gate. Nothing is listened to until `start`.
function RemoteGate.new(deps: Deps): RemoteGate
	local self = setmetatable({
		deps = deps,
		handlers = {},
		-- Weak keys: a request processed after the player left cannot keep the
		-- Player (and its buckets) alive.
		rates = setmetatable({}, { __mode = "k" }),
		sendResult = deps.sendResult,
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

	if not passesRate(self, player, action, spec.rate) then
		return "rate"
	end

	local count = #spec.args
	local clean = table.create(count)
	for i, validator in spec.args do
		-- A missing argument is nil, which no validator accepts.
		local ok, value = validator(args[i])
		if not ok then
			local reason = `formato inválido em {action}, argumento {i}`
			self.deps.suspicion:add(player, self.deps.limits.formatInvalidPoints, reason)
			self.deps.log(`[Rede] {player.Name}: {reason}`)
			return "format"
		end
		clean[i] = value
	end

	local refusal = stateRefusal(self, player, spec)
	if refusal ~= nil then
		-- Honest failures (lag, a death on the way): no suspicion, but the client
		-- is told so it can undo its prediction (ADR-0003 §2).
		if self.sendResult then
			self.sendResult(player, "Denied", { action = action, reason = refusal })
		end
		return "state"
	end

	local handler = self.handlers[action]
	if handler == nil then
		return "error"
	end
	-- Cast: xpcall's type gives only `ok` when the handler returns nothing, but on
	-- failure the second value is the traceback.
	local ok, trace = (xpcall :: any)(handler, traceback, player, table.unpack(clean, 1, count))
	if not ok then
		self.deps.log(`[Rede] erro no handler de {action}: {trace}`)
		if self.sendResult then
			-- The client must not wait forever for an answer that will not come.
			self.sendResult(player, "Denied", { action = action, reason = "error" })
		end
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
		-- Server→client channels are never read by the server; a client firing one
		-- is abuse and would also fill a queue nobody listens to.
		local incoming = (remote :: any).OnServerEvent
		incoming:Connect(function(player: Player)
			self:rejectServerOnly(player, channel)
		end)
		if channel == "Result" and self.sendResult == nil then
			local result = remote :: RemoteEvent
			self.sendResult = function(player: Player, resultKind: string, payload: any)
				result:FireClient(player, resultKind, payload)
			end
		end
	end

	root.Parent = parent
	return root
end

--- A client fired a server→client channel (State, Result, Fx): drop it and give
--- the same suspicion as a malformed request.
function RemoteGate.rejectServerOnly(self: Internal, player: Player, channel: string)
	self.deps.suspicion:add(player, self.deps.limits.formatInvalidPoints, `FireServer no canal só-servidor {channel}`)
end

--- Drops the player's buckets (PlayerRemoving).
function RemoteGate.forget(self: Internal, player: Player)
	self.rates[player] = nil
end

return RemoteGate
