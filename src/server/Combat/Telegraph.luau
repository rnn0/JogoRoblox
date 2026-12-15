--!strict
--[[
	Enemy telegraph with a rate (ADR-0001 §3, ADR-0007 §6, story combate/008).
	The warning is published as attributes of the enemy (reliable, in order, with
	`TelegraphEndsAt` last); the client draws
	`progress = TelegraphProgress + TelegraphRate * (now - TelegraphAt)`.
	Freeze (rate 0) and Slow (rate x factor) change the rate from the current
	progress and reschedule the decision of the strike. Pure: the attribute writer
	and the scheduler are injected, time comes as an argument.
]]

export type EnemyId = number

export type Spec = {
	--- Name of the area shape ("caixa", "esfera", "linha", ...), drawn by the client.
	shape: string,
	cframe: CFrame,
	size: Vector3,
	--- Seconds from start to the end of the warning at normal rate.
	duration: number,
}

--- What the client reads. `progress` is in [0, 1] at time `at`; `rate` is progress per second.
export type State = {
	progress: number,
	at: number,
	rate: number,
}

export type Attribute = { name: string, value: any }

export type Deps = {
	--- Writes the attributes of an enemy in the given order (last one last).
	write: (enemy: EnemyId, attributes: { Attribute }) -> (),
	--- The decision of the strike must happen at `endsAt` (nil = paused: cancel it).
	reschedule: (enemy: EnemyId, endsAt: number?) -> (),
}

export type Telegraph = {
	start: (self: Telegraph, enemy: EnemyId, spec: Spec, now: number) -> (),
	setRate: (self: Telegraph, enemy: EnemyId, factor: number, now: number) -> (),
	stop: (self: Telegraph, enemy: EnemyId) -> (),
	get: (self: Telegraph, enemy: EnemyId) -> State?,
}

type Entry = {
	spec: Spec,
	baseRate: number,
	state: State,
}

type Internal = Telegraph & {
	deps: Deps,
	entries: { [EnemyId]: Entry },
}

local Telegraph = {}
Telegraph.__index = Telegraph

--- The progress (0-1) of a warning at time `t`. Pure: used by the client and the tests.
function Telegraph.progressAt(state: State, t: number): number
	return math.clamp(state.progress + state.rate * (t - state.at), 0, 1)
end

function Telegraph.new(deps: Deps): Telegraph
	local self = setmetatable({ deps = deps, entries = {} }, Telegraph)
	return (self :: any) :: Telegraph
end

-- The moment the progress reaches 1 at the current rate, or nil when paused.
local function endsAtOf(state: State): number?
	if state.rate <= 0 then
		return nil
	end
	return state.at + (1 - state.progress) / state.rate
end

local function publish(self: Internal, enemy: EnemyId, entry: Entry)
	local endsAt = endsAtOf(entry.state)
	local state = entry.state
	-- Order matters: TelegraphEndsAt is always the last one written.
	self.deps.write(enemy, {
		{ name = "TelegraphShape", value = entry.spec.shape },
		{ name = "TelegraphCFrame", value = entry.spec.cframe },
		{ name = "TelegraphSize", value = entry.spec.size },
		{ name = "TelegraphProgress", value = state.progress },
		{ name = "TelegraphAt", value = state.at },
		{ name = "TelegraphRate", value = state.rate },
		{ name = "TelegraphEndsAt", value = if endsAt ~= nil then endsAt else -1 },
	})
	self.deps.reschedule(enemy, endsAt)
end

--- Starts (or restarts) a warning at normal rate.
function Telegraph.start(self: Internal, enemy: EnemyId, spec: Spec, now: number)
	if spec.duration ~= spec.duration or spec.duration <= 0 then
		return
	end
	local baseRate = 1 / spec.duration
	local entry: Entry = { spec = spec, baseRate = baseRate, state = { progress = 0, at = now, rate = baseRate } }
	self.entries[enemy] = entry
	publish(self, enemy, entry)
end

--- Changes the speed of the warning: 0 pauses, 1 is normal, 0.6 is a 40% slow.
--- Continues from the current progress and reschedules the decision. A warning that
--- already ended is not changed (its decision is already waiting for the defender).
function Telegraph.setRate(self: Internal, enemy: EnemyId, factor: number, now: number)
	local entry = self.entries[enemy]
	if entry == nil or factor ~= factor or factor < 0 or factor == math.huge then
		return
	end
	local state = entry.state
	if Telegraph.progressAt(state, now) >= 1 then
		return
	end
	entry.state = { progress = Telegraph.progressAt(state, now), at = now, rate = entry.baseRate * factor }
	publish(self, enemy, entry)
end

--- Ends the warning without a strike (the enemy was interrupted or died).
function Telegraph.stop(self: Internal, enemy: EnemyId)
	if self.entries[enemy] == nil then
		return
	end
	self.entries[enemy] = nil
	self.deps.write(enemy, {
		{ name = "TelegraphProgress", value = 0 },
		{ name = "TelegraphRate", value = 0 },
		{ name = "TelegraphEndsAt", value = -1 },
	})
	self.deps.reschedule(enemy, nil)
end

--- The current state of the warning of `enemy`, if any.
function Telegraph.get(self: Internal, enemy: EnemyId): State?
	local entry = self.entries[enemy]
	return if entry then entry.state else nil
end

return Telegraph
