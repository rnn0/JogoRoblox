--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
-- Moving average of echo round trips.

local RttEstimator = {}
RttEstimator.__index = RttEstimator

export type RttEstimator = typeof(setmetatable({} :: { alpha: number, value: number? }, RttEstimator))

function RttEstimator.new(alpha: number): RttEstimator
	return setmetatable({ alpha = alpha, value = nil :: number? }, RttEstimator)
end

function RttEstimator.addSample(self: RttEstimator, sample: number)
	if sample ~= sample or sample < 0 or sample > 5 then
		return
	end
	local current = self.value
	if current == nil then
		self.value = sample
	else
		self.value = current + self.alpha * (sample - current)
	end
end

function RttEstimator.get(self: RttEstimator): number
	return self.value or 0
end

return RttEstimator
