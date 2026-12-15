--!strict
--[[
	Network log (ADR-0003, story net-003): every event goes to the Output (`warn`
	injected) and into a circular buffer of the last `capacity` events, so a case
	can be looked at later. In memory only; sending it out is the Alpha's Métricas.
]]

export type Deps = {
	capacity: number,
	--- Writes to the Output (`warn` in the game).
	write: (message: string) -> (),
}

export type Log = {
	add: (self: Log, message: string) -> (),
	recent: (self: Log) -> { string },
}

type Internal = Log & {
	deps: Deps,
	buffer: { string },
	next: number,
	count: number,
}

local Log = {}
Log.__index = Log

function Log.new(deps: Deps): Log
	local self = setmetatable({ deps = deps, buffer = {}, next = 1, count = 0 }, Log)
	return (self :: any) :: Log
end

--- Writes the message to the Output and keeps it in the buffer.
function Log.add(self: Internal, message: string)
	self.deps.write(message)
	self.buffer[self.next] = message
	self.next = self.next % self.deps.capacity + 1
	self.count = math.min(self.count + 1, self.deps.capacity)
end

--- The kept events, oldest first.
function Log.recent(self: Internal): { string }
	local out = {}
	local capacity = self.deps.capacity
	local first = if self.count < capacity then 1 else self.next
	for i = 0, self.count - 1 do
		table.insert(out, self.buffer[(first - 1 + i) % capacity + 1])
	end
	return out
end

return Log
