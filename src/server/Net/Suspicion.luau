--!strict
--[[
	Suspicion counter per player (GDD rede-e-validacao rule 15 and formula 4,
	ADR-0003): suspicion(t) = max(0, suspicion(t0) − decay × (t − t0)) + event points.
	It falls with time, computed when asked (no loop per player). Above the kick
	threshold the player is disconnected and the case goes to the log with its
	reason; in Studio only the log is written. No automatic ban (human decision).

	Pure: clock, kick and log are injected. Plugs into the RemoteGate as its
	`suspicion` sink (`add(player, points, reason)`).
]]

export type Config = {
	suspicionKickThreshold: number,
	suspicionDecay: number,
	kickMessage: string,
}

export type Deps = {
	config: Config,
	--- Server time (`workspace:GetServerTimeNow()`).
	clock: () -> number,
	--- Disconnects the player with a message (`player:Kick`).
	kick: (player: Player, message: string) -> (),
	--- Writes one event to the log (Log:add).
	log: (message: string) -> (),
	--- In Studio the limit only writes to the log.
	isStudio: boolean,
}

export type Suspicion = {
	add: (self: Suspicion, player: Player, points: number, reason: string) -> (),
	get: (self: Suspicion, player: Player) -> number,
	forget: (self: Suspicion, player: Player) -> (),
}

type Entry = { value: number, at: number, kicked: boolean }

type Internal = Suspicion & {
	deps: Deps,
	-- Weak keys: a player that left cannot be kept alive by its counter.
	entries: { [Player]: Entry },
}

local Suspicion = {}
Suspicion.__index = Suspicion

function Suspicion.new(deps: Deps): Suspicion
	local self = setmetatable({ deps = deps, entries = setmetatable({}, { __mode = "k" }) }, Suspicion)
	return (self :: any) :: Suspicion
end

-- The decayed value now.
local function current(self: Internal, entry: Entry, now: number): number
	return math.max(0, entry.value - self.deps.config.suspicionDecay * math.max(now - entry.at, 0))
end

--- The player's suspicion now (0 for a player with no events).
function Suspicion.get(self: Internal, player: Player): number
	local entry = self.entries[player]
	if entry == nil then
		return 0
	end
	return current(self, entry, self.deps.clock())
end

--- Adds event points (after the time decay). Above half the threshold the event is
--- logged in detail; above the threshold the player is kicked, once.
function Suspicion.add(self: Internal, player: Player, points: number, reason: string)
	if points ~= points or points <= 0 then
		return
	end
	local now = self.deps.clock()
	local entry = self.entries[player]
	if entry == nil then
		entry = { value = 0, at = now, kicked = false }
		self.entries[player] = entry
	end
	local value = current(self, entry, now) + points
	entry.value = value
	entry.at = now

	local config = self.deps.config
	local detail = `[Suspeita] {player.Name}: +{points} ({reason}), total {string.format("%.1f", value)}`
	if value > config.suspicionKickThreshold then
		if not entry.kicked then
			self.deps.log(`{detail}: acima de {config.suspicionKickThreshold}, desconectado`)
			if not self.deps.isStudio then
				entry.kicked = true
				self.deps.kick(player, config.kickMessage)
			end
		end
	elseif value > config.suspicionKickThreshold / 2 then
		self.deps.log(detail)
	end
end

--- Drops the player's counter (PlayerRemoving).
function Suspicion.forget(self: Internal, player: Player)
	self.entries[player] = nil
end

return Suspicion
