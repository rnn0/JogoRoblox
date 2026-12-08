--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
-- Ring buffer of (time, CFrame, size) samples with interpolated lookup.

local PositionHistory = {}
PositionHistory.__index = PositionHistory

export type PositionHistory = typeof(setmetatable(
	{} :: {
		capacity: number,
		head: number,
		count: number,
		times: { number },
		cframes: { CFrame },
		sizes: { Vector3 },
	},
	PositionHistory
))

function PositionHistory.new(capacity: number): PositionHistory
	local self = {
		capacity = capacity,
		head = 0,
		count = 0,
		times = table.create(capacity, 0),
		cframes = table.create(capacity, CFrame.identity),
		sizes = table.create(capacity, Vector3.zero),
	}
	return setmetatable(self, PositionHistory)
end

function PositionHistory.record(self: PositionHistory, t: number, cframe: CFrame, size: Vector3)
	self.head = self.head % self.capacity + 1
	self.times[self.head] = t
	self.cframes[self.head] = cframe
	self.sizes[self.head] = size
	self.count = math.min(self.count + 1, self.capacity)
end

-- Index of the k-th oldest sample (k = 1 is the oldest).
local function slot(self: PositionHistory, k: number): number
	return (self.head - self.count + k - 1) % self.capacity + 1
end

-- Returns the interpolated CFrame and size at time t; nil when empty.
-- Outside the stored window it returns the nearest end.
function PositionHistory.sampleAt(self: PositionHistory, t: number): (CFrame?, Vector3?)
	if self.count == 0 then
		return nil, nil
	end
	local oldest = slot(self, 1)
	if t <= self.times[oldest] then
		return self.cframes[oldest], self.sizes[oldest]
	end
	local newest = slot(self, self.count)
	if t >= self.times[newest] then
		return self.cframes[newest], self.sizes[newest]
	end
	for k = self.count - 1, 1, -1 do
		local i = slot(self, k)
		if self.times[i] <= t then
			local j = slot(self, k + 1)
			local span = self.times[j] - self.times[i]
			local alpha = if span > 0 then (t - self.times[i]) / span else 0
			return self.cframes[i]:Lerp(self.cframes[j], alpha), self.sizes[i]:Lerp(self.sizes[j], alpha)
		end
	end
	return self.cframes[oldest], self.sizes[oldest]
end

return PositionHistory
