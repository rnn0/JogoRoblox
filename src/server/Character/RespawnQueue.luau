--!strict
--[[
	The single respawn queue of the players (ADR-0007 §5, story
	personagem-e-controles/003). The game loop calls `step(now)`; whoever is due gets
	`LoadCharacter` in a task of their own (it waits, and fails if the player left, so
	it never runs inside the loop). The first spawn of a joining player uses the same
	queue, due at once.
]]

export type PlayerLike = { UserId: number }

export type Deps<P> = {
	--- Loads the character (yields, may fail). Runs inside `spawn`, wrapped in pcall.
	loadCharacter: (player: P) -> (),
	--- Runs a function in its own thread (`task.spawn`).
	spawn: (fn: () -> ()) -> (),
	--- Resets the movement check of the player (`MovementGuard:reset`), if there is one.
	resetMovement: ((player: P) -> ())?,
	--- Called when a respawn starts: cooldowns and effects go back to zero.
	onRespawn: ((player: P) -> ())?,
	--- Called when `loadCharacter` fails (the player probably left).
	onError: ((player: P, message: string) -> ())?,
}

export type RespawnQueue<P> = {
	--- The player respawns at `dueAt` (server time). A second call replaces the first.
	schedule: (self: RespawnQueue<P>, player: P, dueAt: number) -> (),
	--- Drops the player from the queue (left the game).
	forget: (self: RespawnQueue<P>, player: P) -> (),
	--- Whether the player is waiting to respawn.
	isPending: (self: RespawnQueue<P>, player: P) -> boolean,
	--- Starts every respawn that is due, oldest first.
	step: (self: RespawnQueue<P>, now: number) -> (),
	--- Players waiting.
	count: (self: RespawnQueue<P>) -> number,
}

type Item<P> = { player: P, dueAt: number, seq: number }

type Internal<P> = RespawnQueue<P> & {
	deps: Deps<P>,
	items: { Item<P> },
	nextSeq: number,
}

local RespawnQueue = {}
RespawnQueue.__index = RespawnQueue

function RespawnQueue.new<P>(deps: Deps<P>): RespawnQueue<P>
	local self = { deps = deps, items = {}, nextSeq = 1 }
	return setmetatable(self, RespawnQueue) :: any
end

local function indexOf<P>(self: Internal<P>, player: P): number?
	for index, item in self.items do
		if item.player == player then
			return index
		end
	end
	return nil
end

function RespawnQueue.schedule<P>(self: Internal<P>, player: P, dueAt: number)
	local index = indexOf(self, player)
	if index ~= nil then
		table.remove(self.items, index)
	end
	table.insert(self.items, { player = player, dueAt = dueAt, seq = self.nextSeq })
	self.nextSeq += 1
end

function RespawnQueue.forget<P>(self: Internal<P>, player: P)
	local index = indexOf(self, player)
	if index ~= nil then
		table.remove(self.items, index)
	end
end

function RespawnQueue.isPending<P>(self: Internal<P>, player: P): boolean
	return indexOf(self, player) ~= nil
end

function RespawnQueue.count<P>(self: Internal<P>): number
	return #self.items
end

function RespawnQueue.step<P>(self: Internal<P>, now: number)
	local due: { Item<P> } = {}
	for index = #self.items, 1, -1 do
		local item = self.items[index]
		if item.dueAt <= now then
			table.insert(due, item)
			table.remove(self.items, index)
		end
	end
	table.sort(due, function(a, b)
		if a.dueAt ~= b.dueAt then
			return a.dueAt < b.dueAt
		end
		return a.seq < b.seq
	end)
	local deps = self.deps
	for _, item in due do
		local player = item.player
		if deps.resetMovement ~= nil then
			deps.resetMovement(player)
		end
		if deps.onRespawn ~= nil then
			deps.onRespawn(player)
		end
		deps.spawn(function()
			local ok, message = pcall(function()
				deps.loadCharacter(player)
			end)
			if not ok and deps.onError ~= nil then
				deps.onError(player, tostring(message))
			end
		end)
	end
end

return RespawnQueue
