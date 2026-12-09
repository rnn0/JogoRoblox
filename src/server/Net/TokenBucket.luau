--!strict
--[[
	Token bucket for one player and one action (GDD rede-e-validacao formula 1,
	ADR-0003 §3 step 1):

		tokens(t) = min(bucketSize, tokens(t₀) + refillRate × (t − t₀))

	A request passes if tokens ≥ 1 and spends one. Pure: the caller passes the
	server time (`workspace:GetServerTimeNow()` in the game, a number in tests).
]]

export type TokenBucket = {
	take: (self: TokenBucket, now: number) -> boolean,
	tokens: (self: TokenBucket, now: number) -> number,
}

-- Refill sums many small float steps, and GetServerTimeNow() is near 1.7e9, where a
-- double resolves about 2e-7 s; this keeps a bucket that should hold exactly one
-- token from reading 0.9999999.
local EPSILON = 1e-6

type Internal = TokenBucket & {
	bucketSize: number,
	refillRate: number,
	level: number,
	lastTime: number,
}

local TokenBucket = {}
TokenBucket.__index = TokenBucket

--- A full bucket at time `now`.
function TokenBucket.new(bucketSize: number, refillRate: number, now: number): TokenBucket
	local self = setmetatable({
		bucketSize = bucketSize,
		refillRate = refillRate,
		level = bucketSize,
		lastTime = now,
	}, TokenBucket)
	return (self :: any) :: TokenBucket
end

-- Adds what came back since the last look. A clock that goes backwards adds nothing.
local function refill(self: Internal, now: number)
	local elapsed = math.max(0, now - self.lastTime)
	self.level = math.min(self.bucketSize, self.level + self.refillRate * elapsed)
	self.lastTime = math.max(self.lastTime, now)
end

--- Spends one token if there is one. Returns whether the request passes.
function TokenBucket.take(self: Internal, now: number): boolean
	refill(self, now)
	if self.level >= 1 - EPSILON then
		self.level = math.max(0, self.level - 1)
		return true
	end
	return false
end

--- Tokens available at `now` (for tests and debugging).
function TokenBucket.tokens(self: Internal, now: number): number
	refill(self, now)
	return self.level
end

return TokenBucket
