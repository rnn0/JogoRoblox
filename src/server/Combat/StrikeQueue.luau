--!strict
--[[
	The one queue of strikes waiting for their windup to end (story combate/007,
	ADR-0001 §2). The Heartbeat loop pops what is due; no `task.delay` per strike.
	Pure: the caller passes the times.
]]

export type StrikeQueue<T> = {
	--- Adds an item for `owner`, due at `due`. False when the owner already has `limit`.
	push: (self: StrikeQueue<T>, owner: number, due: number, item: T, limit: number) -> boolean,
	--- Removes and returns every item due at or before `now`, oldest due first.
	popDue: (self: StrikeQueue<T>, now: number) -> { { owner: number, item: T } },
	--- Drops all items of a player (left the game, died).
	clearOwner: (self: StrikeQueue<T>, owner: number) -> (),
	pending: (self: StrikeQueue<T>, owner: number) -> number,
	count: (self: StrikeQueue<T>) -> number,
}

type Entry<T> = { owner: number, due: number, item: T }

type Internal<T> = StrikeQueue<T> & {
	entries: { Entry<T> },
}

local StrikeQueue = {}
StrikeQueue.__index = StrikeQueue

function StrikeQueue.new<T>(): StrikeQueue<T>
	local self = setmetatable({ entries = {} }, StrikeQueue)
	return (self :: any) :: StrikeQueue<T>
end

function StrikeQueue.push<T>(self: Internal<T>, owner: number, due: number, item: T, limit: number): boolean
	if StrikeQueue.pending(self, owner) >= limit then
		return false
	end
	local entries = self.entries
	-- Insert after every entry due at or before `due`: stable for equal times.
	local at = #entries + 1
	while at > 1 and entries[at - 1].due > due do
		at -= 1
	end
	table.insert(entries, at, { owner = owner, due = due, item = item })
	return true
end

function StrikeQueue.popDue<T>(self: Internal<T>, now: number): { { owner: number, item: T } }
	local result: { { owner: number, item: T } } = {}
	local entries = self.entries
	while #entries > 0 and entries[1].due <= now do
		local entry = table.remove(entries, 1) :: Entry<T>
		table.insert(result, { owner = entry.owner, item = entry.item })
	end
	return result
end

function StrikeQueue.clearOwner<T>(self: Internal<T>, owner: number)
	local kept: { Entry<T> } = {}
	for _, entry in self.entries do
		if entry.owner ~= owner then
			table.insert(kept, entry)
		end
	end
	self.entries = kept
end

function StrikeQueue.pending<T>(self: Internal<T>, owner: number): number
	local n = 0
	for _, entry in self.entries do
		if entry.owner == owner then
			n += 1
		end
	end
	return n
end

function StrikeQueue.count<T>(self: Internal<T>): number
	return #self.entries
end

return StrikeQueue
