--!strict
--[[
	The M1 combo step of each player (GDD personagem-e-controles rule: `comboLength`
	hits, back to the first after `comboReset` seconds without a click). Pure: the
	caller passes the server time. The cooldown between hits is `Cooldowns`' job.
]]

export type Config = {
	comboLength: number,
	comboReset: number,
}

export type M1Combo = {
	--- A hit is happening now: returns its step (1 .. comboLength) and moves the combo on.
	advance: (self: M1Combo, playerId: number, now: number) -> number,
	forget: (self: M1Combo, playerId: number) -> (),
}

type State = { step: number, lastAt: number }

type Internal = M1Combo & {
	config: Config,
	states: { [number]: State },
}

local M1Combo = {}
M1Combo.__index = M1Combo

function M1Combo.new(config: Config): M1Combo
	local self = setmetatable({ config = config, states = {} }, M1Combo)
	return (self :: any) :: M1Combo
end

function M1Combo.advance(self: Internal, playerId: number, now: number): number
	local state = self.states[playerId]
	local step = 1
	if state ~= nil and now - state.lastAt <= self.config.comboReset then
		step = state.step % self.config.comboLength + 1
	end
	self.states[playerId] = { step = step, lastAt = now }
	return step
end

function M1Combo.forget(self: Internal, playerId: number)
	self.states[playerId] = nil
end

return M1Combo
