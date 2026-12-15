--!strict
--[[
	Target choice (GDD inimigos-e-ia, formula 1, rule 8):
	threat(p) = damageDealt10s(p) + proximityWeight * max(0, aggroRange - distance(p)).
	A player out of range with no damage scores 0 and is not a target. Another
	player takes the target away only with `retargetFactor` (1.3) times the score.
]]

export type Config = {
	aggroRange: number,
	proximityWeight: number,
	retargetFactor: number,
}

export type Candidate = {
	id: number,
	damageDealt10s: number,
	distance: number,
}

local Threat = {}

--- The threat of one player.
function Threat.score(damageDealt10s: number, distance: number, config: Config): number
	return math.max(damageDealt10s, 0) + config.proximityWeight * math.max(0, config.aggroRange - distance)
end

--- The best candidate (highest score, lower id on a tie) and its score, or nil when
--- nobody scores above 0.
function Threat.best(candidates: { Candidate }, config: Config): (number?, number)
	local bestId: number? = nil
	local bestScore = 0
	for _, candidate in candidates do
		local score = Threat.score(candidate.damageDealt10s, candidate.distance, config)
		if score > bestScore or (score == bestScore and score > 0 and bestId ~= nil and candidate.id < bestId) then
			bestId = candidate.id
			bestScore = score
		end
	end
	return bestId, bestScore
end

--- Does a challenger with `challengerScore` take the target from the one with `currentScore`?
function Threat.shouldSwitch(currentScore: number, challengerScore: number, config: Config): boolean
	return challengerScore > currentScore * config.retargetFactor
end

return Threat
