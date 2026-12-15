--!strict
--[[
	The single queue of enemy strikes (ADR-0001 §3, story combate/008). At the end
	of a warning (T) the server picks who could be hit and schedules each player's
	decision for T + grace; at the decision it checks position, then dodge, and
	either applies the damage or not. One queue, checked every Heartbeat: no
	task.delay per strike. Time and everything else come in through `deps`.
]]

local LagComp = require(script.Parent.LagComp)

export type EnemyId = number

export type Deps = {
	config: LagComp.Config,
	--- Players that the strike of `enemy` can reach at its end (area and line of sight).
	victims: (enemy: EnemyId, strikeTime: number) -> { number },
	--- How long to wait for this player's screen (ADR-0001 `defenderGrace` of their rtt).
	grace: (playerId: number) -> number,
	--- Time of the player's last accepted dodge, if any.
	dodgeTime: (playerId: number) -> number?,
	--- Is the player still inside the strike's area at `at`?
	inArea: (enemy: EnemyId, playerId: number, at: number) -> boolean,
	--- The strike lands: the caller runs `Damage.apply`.
	hit: (enemy: EnemyId, playerId: number, strikeTime: number) -> (),
	--- A counter-attack may swallow the strike (it also deals its own damage). True = annulled.
	counter: ((enemy: EnemyId, playerId: number, strikeTime: number) -> boolean)?,
	--- The dodge was perfect: the caller fires PerfectDodge and resets the dodge cooldown.
	perfectDodge: (playerId: number) -> (),
}

export type DefenderQueue = {
	scheduleEnd: (self: DefenderQueue, enemy: EnemyId, endsAt: number) -> (),
	cancelEnd: (self: DefenderQueue, enemy: EnemyId) -> (),
	step: (self: DefenderQueue, now: number) -> (),
	pending: (self: DefenderQueue) -> number,
}

type Item = {
	at: number,
	seq: number,
	kind: "end" | "decide",
	enemy: EnemyId,
	player: number?,
	strikeTime: number,
}

type Internal = DefenderQueue & {
	deps: Deps,
	items: { Item },
	nextSeq: number,
}

local DefenderQueue = {}
DefenderQueue.__index = DefenderQueue

function DefenderQueue.new(deps: Deps): DefenderQueue
	local self = setmetatable({ deps = deps, items = {}, nextSeq = 1 }, DefenderQueue)
	return (self :: any) :: DefenderQueue
end

local function push(
	self: Internal,
	item: { at: number, kind: "end" | "decide", enemy: EnemyId, player: number?, strikeTime: number }
)
	local full: Item = {
		at = item.at,
		seq = self.nextSeq,
		kind = item.kind,
		enemy = item.enemy,
		player = item.player,
		strikeTime = item.strikeTime,
	}
	self.nextSeq += 1
	table.insert(self.items, full)
end

--- Removes the pending end of the warning of `enemy` (decisions already waiting stay).
function DefenderQueue.cancelEnd(self: Internal, enemy: EnemyId)
	for index = #self.items, 1, -1 do
		local item = self.items[index]
		if item.kind == "end" and item.enemy == enemy then
			table.remove(self.items, index)
		end
	end
end

--- The warning of `enemy` ends at `endsAt`: replaces any pending end.
function DefenderQueue.scheduleEnd(self: Internal, enemy: EnemyId, endsAt: number)
	DefenderQueue.cancelEnd(self, enemy)
	push(self, { at = endsAt, kind = "end", enemy = enemy, player = nil, strikeTime = endsAt })
end

--- Number of entries waiting.
function DefenderQueue.pending(self: Internal): number
	return #self.items
end

local function decide(self: Internal, item: Item)
	local deps = self.deps
	local playerId = item.player :: number
	-- Position first: someone who left the area is neither hit nor "perfect".
	if not deps.inArea(item.enemy, playerId, item.at) then
		return
	end
	local dodgeAt = deps.dodgeTime(playerId)
	if dodgeAt ~= nil then
		local covered, perfect = LagComp.dodgeCovers(dodgeAt, item.strikeTime, deps.config)
		if covered then
			if perfect then
				deps.perfectDodge(playerId)
			end
			return
		end
	end
	if deps.counter ~= nil and deps.counter(item.enemy, playerId, item.strikeTime) then
		return
	end
	deps.hit(item.enemy, playerId, item.strikeTime)
end

-- Index of the earliest due item (by time, then arrival order), or nil.
local function nextDue(self: Internal, now: number): number?
	local best: number? = nil
	for index, item in self.items do
		if item.at <= now then
			if best == nil then
				best = index
			else
				local current = self.items[best]
				if item.at < current.at or (item.at == current.at and item.seq < current.seq) then
					best = index
				end
			end
		end
	end
	return best
end

--- Runs everything due at `now`, in time order. An end of warning schedules the
--- decision of each victim for strikeTime + grace.
function DefenderQueue.step(self: Internal, now: number)
	while true do
		local index = nextDue(self, now)
		if index == nil then
			return
		end
		local item = table.remove(self.items, index) :: Item
		if item.kind == "end" then
			for _, playerId in self.deps.victims(item.enemy, item.strikeTime) do
				push(self, {
					at = item.strikeTime + self.deps.grace(playerId),
					kind = "decide",
					enemy = item.enemy,
					player = playerId,
					strikeTime = item.strikeTime,
				})
			end
		else
			decide(self, item)
		end
	end
end

return DefenderQueue
