--!strict
--[[
	What each player's ability is doing (GDD habilidades-qer rule 3, story 001):
	only one ability at a time, M1 blocked meanwhile, and a dodge cancels it only
	before its first hit lands. Pure: the caller passes the server time.
]]

export type AbilityState = {
	--- An ability starts now: first hit and last hit land at those server times.
	start: (self: AbilityState, playerId: number, firstHitAt: number, endsAt: number) -> (),
	--- Preparing or delivering: nothing else may start.
	busy: (self: AbilityState, playerId: number, now: number) -> boolean,
	--- Still before the first hit: a dodge may cancel it.
	preparing: (self: AbilityState, playerId: number, now: number) -> boolean,
	cancel: (self: AbilityState, playerId: number) -> (),
	forget: (self: AbilityState, playerId: number) -> (),
}

type Run = { firstHitAt: number, endsAt: number }
type Internal = AbilityState & { runs: { [number]: Run } }

local AbilityState = {}
AbilityState.__index = AbilityState

function AbilityState.new(): AbilityState
	return (setmetatable({ runs = {} }, AbilityState) :: any) :: AbilityState
end

function AbilityState.start(self: Internal, playerId: number, firstHitAt: number, endsAt: number)
	self.runs[playerId] = { firstHitAt = firstHitAt, endsAt = endsAt }
end

function AbilityState.busy(self: Internal, playerId: number, now: number): boolean
	local run = self.runs[playerId]
	return run ~= nil and now < run.endsAt
end

function AbilityState.preparing(self: Internal, playerId: number, now: number): boolean
	local run = self.runs[playerId]
	return run ~= nil and now < run.firstHitAt
end

function AbilityState.cancel(self: Internal, playerId: number)
	self.runs[playerId] = nil
end

function AbilityState.forget(self: Internal, playerId: number)
	self.runs[playerId] = nil
end

return AbilityState
