--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
-- Values from docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md and the combat GDDs.

return {
	-- ADR-0001 (LagCompConfig)
	maxRewind = 0.25,
	rewindMargin = 0.05,
	rttCapMargin = 0.10,
	maxDefenderGrace = 0.25,
	defenderGraceMargin = 0.03,
	interpAllowance = 0.10,
	hitTolerance = 1,
	originTolerance = 6,
	lateDodgeGrace = 0.03,
	historyHz = 20,
	historySeconds = 1.0,
	pingInterval = 2,
	rttAlpha = 0.2,
	rttWarmup = 5, -- seconds after joining whose echo samples are ignored (loading makes them huge)
	formatPastLimit = 2,
	formatFutureLimit = 0.5,
	cooldownGrace = 0.08,

	-- Personagem e controles / Combate
	dodgeIFrames = 0.4,
	perfectWindow = 0.15,
	dodgeCooldown = 1.2,
	dodgeSpeed = 60,
	dodgeDuration = 0.22,
	m1Cooldown = 0.3,
	m1Reach = 7,
	m1Width = 5,
	m1Height = 5,

	-- Inimigo de teste (Capanga do protótipo)
	enemyWalkSpeed = 14,
	enemyStrafeDistance = 10,
	enemyStrafeTime = 1.5,
	enemyAttackEvery = 3.0,
	enemyWindup = 0.6,
	enemyAttackRadius = 8,
	enemyRange = 40,
	enemyDamage = 10,
	enemyHitbox = Vector3.new(4, 5.5, 3),
	enemyHome = Vector3.new(0, 3, -25),
}
