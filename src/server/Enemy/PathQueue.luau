--!strict
--[[
	The only door to `PathfindingService:ComputeAsync` (ADR-0005 §3, story
	inimigos-e-ia/003). A calculation yields and can fail, so each one runs in its
	own task of this queue, inside `pcall`. Limits: one request per enemy per
	`pathEnemyInterval`, `maxPathsPerSecond` started in the whole server, at most
	`maxPathsInFlight` at the same time. `NoPath` and errors are normal results:
	the enemy gets no waypoints and walks in a straight line. The real calculation
	and the task starter are injected, so the rules are tested without Roblox.
]]

export type Status = "Success" | "NoPath" | "Error" | "Stale"

export type Requester = {
	--- Where the enemy is now (the path starts here).
	position: (self: Requester) -> Vector3,
	--- The answer: waypoints, or nil when the enemy should go in a straight line.
	onPath: (self: Requester, waypoints: { Vector3 }?, status: Status) -> (),
}

export type Config = {
	maxPathsPerSecond: number,
	maxPathsInFlight: number,
	pathEnemyInterval: number,
	maxPendingPaths: number,
	pathStaleAfter: number,
}

export type Deps = {
	config: Config,
	--- Yields. Returns the waypoints and "Success", or nil and the failure.
	compute: (from: Vector3, goal: Vector3) -> ({ Vector3 }?, string),
	--- Starts a task (`task.spawn` in the game).
	spawn: (task: () -> ()) -> (),
}

export type Result = "queued" | "ignored" | "full"

export type PathQueue = {
	request: (self: PathQueue, enemy: Requester, goal: Vector3, now: number) -> Result,
	step: (self: PathQueue, now: number) -> (),
	forget: (self: PathQueue, enemy: Requester) -> (),
	pending: (self: PathQueue) -> number,
	inFlight: (self: PathQueue) -> number,
}

type Request = { enemy: Requester, goal: Vector3, askedAt: number }

type Internal = PathQueue & {
	deps: Deps,
	queue: { Request },
	lastAsked: { [Requester]: number },
	starts: { number },
	running: number,
}

local PathQueue = {}
PathQueue.__index = PathQueue

function PathQueue.new(deps: Deps): PathQueue
	local self = setmetatable({
		deps = deps,
		queue = {},
		lastAsked = setmetatable({}, { __mode = "k" }),
		starts = {},
		running = 0,
	}, PathQueue)
	return (self :: any) :: PathQueue
end

--- Asks for a path to `goal`. "ignored": this enemy asked less than
--- `pathEnemyInterval` ago. "full": no room to wait (keep the old path or go straight).
function PathQueue.request(self: Internal, enemy: Requester, goal: Vector3, now: number): Result
	local last = self.lastAsked[enemy]
	if last ~= nil and now - last < self.deps.config.pathEnemyInterval then
		return "ignored"
	end
	for _, waiting in self.queue do
		if waiting.enemy == enemy then
			-- Still waiting from before: the newest goal is the one that matters.
			waiting.goal = goal
			self.lastAsked[enemy] = now
			return "queued"
		end
	end
	if #self.queue >= self.deps.config.maxPendingPaths then
		return "full"
	end
	self.lastAsked[enemy] = now
	table.insert(self.queue, { enemy = enemy, goal = goal, askedAt = now })
	return "queued"
end

--- Forgets the enemy: its waiting request is dropped (a running one still answers).
function PathQueue.forget(self: Internal, enemy: Requester)
	for index = #self.queue, 1, -1 do
		if self.queue[index].enemy == enemy then
			table.remove(self.queue, index)
		end
	end
	self.lastAsked[enemy] = nil
end

--- Requests waiting for a free slot.
function PathQueue.pending(self: Internal): number
	return #self.queue
end

--- Calculations running now.
function PathQueue.inFlight(self: Internal): number
	return self.running
end

local function start(self: Internal, request: Request, now: number)
	self.running += 1
	table.insert(self.starts, now)
	self.deps.spawn(function()
		local from = request.enemy:position()
		local ok, waypoints, status = pcall(self.deps.compute, from, request.goal)
		self.running -= 1
		if ok and waypoints ~= nil and status == "Success" then
			request.enemy:onPath(waypoints, "Success")
		elseif ok and status == "NoPath" then
			request.enemy:onPath(nil, "NoPath")
		else
			request.enemy:onPath(nil, "Error")
		end
	end)
end

--- Starts what the limits allow, oldest first. Call it every frame.
function PathQueue.step(self: Internal, now: number)
	local config = self.deps.config
	-- Requests that waited too long are no use to the enemy any more.
	for index = #self.queue, 1, -1 do
		local request = self.queue[index]
		if now - request.askedAt > config.pathStaleAfter then
			table.remove(self.queue, index)
			request.enemy:onPath(nil, "Stale")
		end
	end
	-- Forget starts older than a second.
	while #self.starts > 0 and now - self.starts[1] >= 1 do
		table.remove(self.starts, 1)
	end
	while #self.queue > 0 and self.running < config.maxPathsInFlight and #self.starts < config.maxPathsPerSecond do
		local request = table.remove(self.queue, 1) :: Request
		start(self, request, now)
	end
end

return PathQueue
