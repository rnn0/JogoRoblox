--!strict
--[[
	Time rules of ADR-0001 (§1-3, Key Interfaces). Pure: every time, ping and
	config is passed in, so tests need no running game. Copied from the lag
	prototype (prototypes/teste-lag-spike/server/LagComp.luau) and reviewed.

	Every client time (pressTime) goes through `acceptedTime`; no rewind ever
	goes past `cfg.maxRewind`.
]]

export type Config = {
	maxRewind: number,
	rewindMargin: number,
	rttCapMargin: number,
	interpAllowance: number,
	maxDefenderGrace: number,
	defenderGraceMargin: number,
	lateDodgeGrace: number,
	dodgeIFrames: number,
	perfectWindow: number,
	formatPastLimit: number,
	formatFutureLimit: number,
}

local LagComp = {}

local function isFinite(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

--- How far back a player's own press time may be moved: one upload trip plus a
--- margin, capped at maxRewind.
function LagComp.playerRewind(rtt: number, cfg: Config): number
	return math.min(math.max(rtt, 0) / 2 + cfg.rewindMargin, cfg.maxRewind)
end

--- How far back enemy positions may be rewound: what the player saw (round trip
--- plus smoothing), capped at maxRewind.
function LagComp.viewRewind(rtt: number, cfg: Config): number
	return math.min(math.max(rtt, 0) + cfg.interpAllowance + cfg.rewindMargin, cfg.maxRewind)
end

--- The time the server accepts for a press, and whether the claimed time had a
--- sane format (false = +1 suspicion for the caller; the time is then receiveTime).
function LagComp.acceptedTime(pressTime: number, receiveTime: number, rtt: number, cfg: Config): (number, boolean)
	if not isFinite(pressTime) then
		return receiveTime, false
	end
	if pressTime < receiveTime - cfg.formatPastLimit or pressTime > receiveTime + cfg.formatFutureLimit then
		return receiveTime, false
	end
	local lowest = receiveTime - LagComp.playerRewind(rtt, cfg)
	return math.clamp(pressTime, lowest, receiveTime), true
end

--- The moment whose enemy positions the attacker was looking at when hitting at hitTime.
function LagComp.viewTime(hitTime: number, receiveTime: number, rtt: number, cfg: Config): number
	local seen = hitTime - math.max(rtt, 0) / 2 - cfg.interpAllowance
	return math.clamp(seen, receiveTime - LagComp.viewRewind(rtt, cfg), receiveTime)
end

--- How long the server waits after a telegraph ends before deciding a defender's damage.
function LagComp.defenderGrace(rtt: number, cfg: Config): number
	return math.clamp(math.max(rtt, 0) / 2 + cfg.defenderGraceMargin, 0, cfg.maxDefenderGrace)
end

--- Whether a strike at strikeTime is avoided by a dodge accepted at dodgeTime.
--- Second value: the dodge was perfect.
function LagComp.dodgeCovers(dodgeTime: number, strikeTime: number, cfg: Config): (boolean, boolean)
	if dodgeTime > strikeTime + cfg.lateDodgeGrace then
		return false, false
	end
	if strikeTime >= dodgeTime + cfg.dodgeIFrames then
		return false, false
	end
	return true, strikeTime - dodgeTime <= cfg.perfectWindow
end

--- On a live server the echo round trip cannot exceed the engine's own ping plus
--- a margin, so a cheater cannot inflate it by echoing slowly. The caller passes
--- nil in Studio, where the engine does not see simulated latency: no cap (0 too).
function LagComp.capRtt(echoRtt: number, networkPing: number?, cfg: Config): number
	if networkPing ~= nil and networkPing > 0 then
		return math.min(echoRtt, networkPing + cfg.rttCapMargin)
	end
	return echoRtt
end

return LagComp
