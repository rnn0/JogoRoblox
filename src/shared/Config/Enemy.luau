--!strict
--[[
	Enemy AI settings (GDD inimigos-e-ia, Tuning Knobs). Server reads it; never
	hardcode these in code.
]]

return table.freeze({
	aggroRange = 40, -- studs: a player closer than this (and visible) is noticed
	leashRange = 80, -- studs from the camp: farther than this the enemy goes back
	attackTokens = 2, -- strikes at once against one player
	enemyRespawn = 15, -- seconds after death (when no player is within respawnClearRange)
	respawnClearRange = 15, -- studs: a player this close to the point delays the respawn
	campMaxExtra = 3, -- extra enemies a camp gains when more than 2 players fight
	simRange = 120, -- studs: no player this close and the enemy sleeps
	proximityWeight = 2, -- weight of being close in the threat formula
	retargetInterval = 2, -- seconds between target reviews
	retargetFactor = 1.3, -- another player must be 30% more threatening to take over
	recoverTime = 0.4, -- seconds standing still after a strike
	thinkInterval = 0.2, -- seconds between decisions of one enemy
	returnAfterNoTarget = 5, -- seconds with nobody in aggroRange before going back
	idleRange = 10, -- studs from the camp point while idle
	arriveRange = 3, -- studs from the camp point that count as arrived
	noPathLimit = 3, -- seconds without a path to the target before giving up (melee)
	prowlMin = 6, -- studs: melee enemies without a token keep between these
	prowlMax = 8,
	extraFightersFrom = 2, -- a camp grows when MORE than this many players fight near it
	killY = -100, -- studs: an enemy lower than this fell off the map and dies without reward
	strikeFinishMargin = 0.1, -- seconds after the end of a warning before the enemy counts the strike as done
	-- Reaction to a player's hit (GDD combate rule 5, story combate/007): a light hit
	-- cancels the warning only while it is under lightCancelBelow; pushes in studs/s.
	lightCancelBelow = 0.5,
	pushLight = 6,
	pushHeavyForward = 90,
	pushHeavyUp = 40,
	respawnBirthGuard = 1, -- seconds of invincibility after spawning (Combate applies it)
})
