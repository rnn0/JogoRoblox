--!strict
--[[
	Moving average of echo round trips for one player (ADR-0001 §1). Copied from
	the lag prototype and reviewed. Pure: samples are passed in.
]]

export type RttEstimator = {
	addSample: (self: RttEstimator, sample: number) -> (),
	get: (self: RttEstimator) -> number,
}

type Internal = RttEstimator & {
	alpha: number,
	maxSample: number,
	value: number?,
}

local RttEstimator = {}
RttEstimator.__index = RttEstimator

--- `alpha` is the weight of a new sample (rttAlpha); samples above `maxSample`
--- seconds, negative or NaN are dropped.
function RttEstimator.new(alpha: number, maxSample: number): RttEstimator
	local self = setmetatable({ alpha = alpha, maxSample = maxSample, value = nil }, RttEstimator)
	return (self :: any) :: RttEstimator
end

--- Adds one echo round trip in seconds. The first sample becomes the value.
function RttEstimator.addSample(self: Internal, sample: number)
	if sample ~= sample or sample < 0 or sample > self.maxSample then
		return
	end
	local current = self.value
	if current == nil then
		self.value = sample
	else
		self.value = current + self.alpha * (sample - current)
	end
end

--- The averaged round trip, or 0 before the first sample.
function RttEstimator.get(self: Internal): number
	return self.value or 0
end

return RttEstimator
