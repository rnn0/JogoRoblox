--!strict
--[[
	Cooldowns on the server clock (GDD rede-e-validacao formula 2, ADR-0003):

		ready = (serverNow − lastUseServer) ≥ cooldown − cooldownGrace

	Pure: the caller passes the server time (`workspace:GetServerTimeNow()` in the
	game, never os.clock). Handlers call `tryUse` with the cooldown from the
	Catalog; a refusal is an honest state failure (no suspicion) and the caller
	answers Result("Denied") with `cooldownEndsAt`.
]]

export type Cooldowns = {
	tryUse: (self: Cooldowns, player: any, key: string, cooldown: number, now: number) -> (boolean, number),
	forget: (self: Cooldowns, player: any) -> (),
}

type Internal = Cooldowns & {
	grace: number,
	lastUse: { [any]: { [string]: number } },
}

local Cooldowns = {}
Cooldowns.__index = Cooldowns

--- `grace` is cooldownGrace (Config/Net), which must stay below the smallest cooldown.
function Cooldowns.new(grace: number): Cooldowns
	local self = setmetatable({
		grace = grace,
		lastUse = {},
	}, Cooldowns)
	return (self :: any) :: Cooldowns
end

--- Uses `key` for `player` if its cooldown is over. Returns whether it was used
--- and the server time the cooldown ends at (for the client's icon).
function Cooldowns.tryUse(self: Internal, player: any, key: string, cooldown: number, now: number): (boolean, number)
	local uses = self.lastUse[player]
	local last = uses and uses[key]
	if last ~= nil and now - last < cooldown - self.grace then
		return false, last + cooldown
	end
	if uses == nil then
		uses = {}
		self.lastUse[player] = uses
	end
	uses[key] = now
	return true, now + cooldown
end

--- Drops everything kept for `player` (PlayerRemoving).
function Cooldowns.forget(self: Internal, player: any)
	self.lastUse[player] = nil
end

return Cooldowns
