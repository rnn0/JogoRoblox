--!strict
--[[
	LagCompConfig (ADR-0001 Key Interfaces table; GDD combate rules 8-11,
	personagem-e-controles dodge). Server reads it; shared so the client can show
	the same windows. Never hardcode these in code.
]]

local LagComp = {
	-- Rewind limits (ADR-0001 §1-2).
	maxRewind = 0.25, -- no client time is moved back further than this
	rewindMargin = 0.05, -- added to the one-way trip in playerRewind/viewRewind
	rttCapMargin = 0.10, -- live server: echo rtt ≤ GetNetworkPing() + this
	interpAllowance = 0.10, -- client smoothing of other players/enemies (measure in playtest)

	-- Defender grace (ADR-0001 §3): grace = clamp(rtt/2 + margin, 0, max).
	maxDefenderGrace = 0.25,
	defenderGraceMargin = 0.03,

	-- Dodge timing (ADR-0001 §3; personagem-e-controles dodgeIFrames; combate perfect dodge).
	lateDodgeGrace = 0.03,
	dodgeIFrames = 0.4,
	perfectWindow = 0.15,

	-- pressTime outside [receiveTime − past, receiveTime + future] is a format error (ADR-0001 §1).
	formatPastLimit = 2,
	formatFutureLimit = 0.5,

	-- Hit shapes (story 002 uses these).
	hitTolerance = 1,
	originTolerance = 6,
	historyHz = 20,
	historySeconds = 1.0,
	requireLineOfSight = true,
	lineHeight = 6, -- height of a "linha" strip (studs)

	-- Echo (ADR-0001 §1): Net.Ping every pingInterval s, moving average weight rttAlpha.
	pingInterval = 2,
	rttAlpha = 0.2,
	-- Echoes in the first seconds after joining are ignored: loading makes them huge
	-- (found in the lag prototype, prototypes/teste-lag-spike).
	rttWarmup = 5,
	-- An echo sample above this is not a ping, it is a stall; it is dropped.
	rttMaxSample = 5,
}

export type LagCompConfig = typeof(LagComp)

return table.freeze(LagComp)
