--!strict
--[[
	The server side of the dodge (story personagem-e-controles/005, ADR-0001 §3,
	ADR-0007 §2). The press time is accepted through `LagComp.acceptedTime`; a dodge
	inside the cooldown is denied. An accepted dodge makes the player invincible from
	`acceptedTime` for `dodgeIFrames` and is remembered so the DefenderQueue can judge
	enemy strikes whose warning ended before it (`dodgeTime`). The impulse itself is
	the client's; the movement allowance (MovementGuard:grant) arrives with that story.
]]

local LagComp = require(script.Parent:WaitForChild("LagComp"))

export type Deps = {
	lag: LagComp.Config,
	--- `dodgeCooldown` of ControlsConfig, seconds.
	cooldown: number,
	rtt: (playerId: number) -> number,
	--- Cooldowns:tryUse bound to the player (the handler passes the key and the cooldown).
	tryUse: (playerId: number, key: string, cooldown: number, now: number) -> (boolean, number),
	setIFrames: (playerId: number, untilTime: number) -> (),
}

export type Result = {
	accepted: boolean,
	--- Server time the dodge can be used again (when denied).
	cooldownEndsAt: number,
	--- False: the press time had a bad format (+1 suspicion for the caller).
	formatOk: boolean,
}

export type DodgeHandler = {
	handle: (self: DodgeHandler, playerId: number, pressTime: number, receiveTime: number) -> Result,
	--- The accepted time of the player's last dodge, for the DefenderQueue.
	dodgeTime: (self: DodgeHandler, playerId: number) -> number?,
	forget: (self: DodgeHandler, playerId: number) -> (),
}

type Internal = DodgeHandler & {
	deps: Deps,
	last: { [number]: number },
}

local DodgeHandler = {}
DodgeHandler.__index = DodgeHandler

function DodgeHandler.new(deps: Deps): DodgeHandler
	return setmetatable({ deps = deps, last = {} }, DodgeHandler) :: any
end

function DodgeHandler.handle(self: Internal, playerId: number, pressTime: number, receiveTime: number): Result
	local deps = self.deps
	local ok, endsAt = deps.tryUse(playerId, "Dodge", deps.cooldown, receiveTime)
	local accepted, formatOk = LagComp.acceptedTime(pressTime, receiveTime, deps.rtt(playerId), deps.lag)
	if not ok then
		return { accepted = false, cooldownEndsAt = endsAt, formatOk = formatOk }
	end
	self.last[playerId] = accepted
	deps.setIFrames(playerId, accepted + deps.lag.dodgeIFrames)
	return { accepted = true, cooldownEndsAt = endsAt, formatOk = formatOk }
end

function DodgeHandler.dodgeTime(self: Internal, playerId: number): number?
	return self.last[playerId]
end

function DodgeHandler.forget(self: Internal, playerId: number)
	self.last[playerId] = nil
end

return DodgeHandler
