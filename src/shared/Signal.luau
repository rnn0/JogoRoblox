--!strict
--[[
	In-memory signal (ADR-0007 §4): no BindableEvent, no yielding. `Fire` calls the
	listeners in connection order, on the spot. A listener that errors does not stop
	the others; the error goes to `onError` (the Output in the game).
	Listeners must never wait (yield): the contract is theirs to keep.
]]

export type Connection = { Disconnect: (self: Connection) -> () }

export type Signal<T> = {
	Connect: (self: Signal<T>, listener: (T) -> ()) -> Connection,
	Fire: (self: Signal<T>, value: T) -> (),
	DisconnectAll: (self: Signal<T>) -> (),
}

type Entry<T> = { listener: (T) -> (), connected: boolean }

type Internal<T> = Signal<T> & {
	entries: { Entry<T> },
	onError: (message: string) -> (),
}

local Signal = {}
Signal.__index = Signal

--- `onError` receives the message of a listener that errored (default: ignore).
function Signal.new<T>(onError: ((message: string) -> ())?): Signal<T>
	local self = setmetatable({
		entries = {},
		onError = onError or function() end,
	}, Signal)
	return (self :: any) :: Signal<T>
end

--- Adds a listener; the returned connection removes it.
function Signal.Connect<T>(self: Internal<T>, listener: (T) -> ()): Connection
	local entry: Entry<T> = { listener = listener, connected = true }
	table.insert(self.entries, entry)
	local connection: Connection
	connection = {
		Disconnect = function()
			entry.connected = false
			local index = table.find(self.entries, entry)
			if index ~= nil then
				table.remove(self.entries, index)
			end
		end,
	}
	return connection
end

--- Calls every connected listener in order. Listeners connected or removed during
--- the call do not change who is called in this round (a removed one is skipped).
function Signal.Fire<T>(self: Internal<T>, value: T)
	local snapshot = table.clone(self.entries)
	for _, entry in snapshot do
		if entry.connected then
			local ok, err = pcall(function()
				entry.listener(value)
			end)
			if not ok then
				self.onError(tostring(err))
			end
		end
	end
end

--- Removes every listener.
function Signal.DisconnectAll<T>(self: Internal<T>)
	for _, entry in self.entries do
		entry.connected = false
	end
	self.entries = {}
end

return Signal
