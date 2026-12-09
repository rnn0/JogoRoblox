--!strict
--[[
	Measures each player's round trip with our own echo (ADR-0001 §1, GDD
	rede-e-validacao rule 1): every pingInterval the server sends Net.Ping(serverTime)
	and the client sends the same number back. The echo comes in through the
	RemoteGate (accepted while Loading) and counts only if it is the last
	serverTime sent to that player. `getRtt` is the averaged value, capped on a
	live server by the engine's ping (LagComp.capRtt).

	Driven by the server's single Heartbeat loop (`step`); time and sending are injected.
]]

local LagComp = require(script.Parent.LagComp)
local RttEstimator = require(script.Parent.RttEstimator)

export type Config = LagComp.Config & {
	pingInterval: number,
	rttAlpha: number,
	rttWarmup: number,
	rttMaxSample: number,
}

export type Deps = {
	config: Config,
	--- Server time (`workspace:GetServerTimeNow()`).
	now: () -> number,
	--- The players to ping (`Players:GetPlayers()`); called only when a round is due.
	getPlayers: () -> { Player },
	--- Sends Net.Ping(serverTime) to one player.
	send: (player: Player, serverTime: number) -> (),
	--- The engine's round trip for the player (`Player:GetNetworkPing()`); nil in Studio.
	networkPing: (player: Player) -> number?,
}

export type PingService = {
	step: (self: PingService) -> (),
	onEcho: (self: PingService, player: Player, serverTime: number) -> (),
	getRtt: (self: PingService, player: Player) -> number,
	forget: (self: PingService, player: Player) -> (),
}

type PlayerState = {
	firstSeen: number,
	lastSent: number?,
	estimator: RttEstimator.RttEstimator,
}

type Internal = PingService & {
	deps: Deps,
	-- Weak keys: an echo processed after the player left cannot keep the Player alive.
	states: { [Player]: PlayerState },
	-- Players already forgotten: a leaving player can still be in getPlayers()
	-- for a frame, and must not get a new state (weak keys, like states).
	left: { [Player]: true },
	lastRound: number?,
}

local PingService = {}
PingService.__index = PingService

function PingService.new(deps: Deps): PingService
	local self = setmetatable({
		deps = deps,
		states = setmetatable({}, { __mode = "k" }),
		left = setmetatable({}, { __mode = "k" }),
		lastRound = nil,
	}, PingService)
	return (self :: any) :: PingService
end

local function stateOf(self: Internal, player: Player, now: number): PlayerState
	local state = self.states[player]
	if state == nil then
		state = {
			firstSeen = now,
			lastSent = nil,
			estimator = RttEstimator.new(self.deps.config.rttAlpha, self.deps.config.rttMaxSample),
		}
		self.states[player] = state
	end
	return state
end

--- Called every Heartbeat: once per pingInterval, pings every player still in the
--- game. The player list is only fetched when a round is due (no per-frame table).
function PingService.step(self: Internal)
	local now = self.deps.now()
	if self.lastRound ~= nil and now - self.lastRound < self.deps.config.pingInterval then
		return
	end
	self.lastRound = now
	for _, player in self.deps.getPlayers() do
		if self.left[player] then
			continue
		end
		stateOf(self, player, now).lastSent = now
		self.deps.send(player, now)
	end
end

--- Handler of Net.Ping (registered on the RemoteGate). An echo of anything but
--- the last serverTime sent, or one during the warm-up after joining, is ignored.
function PingService.onEcho(self: Internal, player: Player, serverTime: number)
	local state = self.states[player]
	if state == nil or state.lastSent == nil or serverTime ~= state.lastSent then
		return
	end
	state.lastSent = nil
	local now = self.deps.now()
	if now - state.firstSeen < self.deps.config.rttWarmup then
		return
	end
	state.estimator:addSample(now - serverTime)
end

--- The round trip combat uses for this player: the average, capped by the engine's
--- ping on a live server. 0 before the first counted echo.
function PingService.getRtt(self: Internal, player: Player): number
	local state = self.states[player]
	if state == nil then
		return 0
	end
	return LagComp.capRtt(state.estimator:get(), self.deps.networkPing(player), self.deps.config)
end

--- Drops the player's echo state (PlayerRemoving).
function PingService.forget(self: Internal, player: Player)
	self.states[player] = nil
	self.left[player] = true
end

return PingService
