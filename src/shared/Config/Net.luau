--!strict
--[[
	Network limits (GDD rede-e-validacao: Formulas and Tuning Knobs; ADR-0003).
	Shared with the client on purpose: these limits are not secret (ADR-0003 rule
	"ReplicatedStorage só tem ... limites do NetSchema").
]]

export type Rate = { bucketSize: number, refillRate: number }

local Net = {
	-- Aim and move vectors: length must be inside [min, max] (GDD rule 6).
	unitLengthMin = 0.9,
	unitLengthMax = 1.1,
	-- Vector3 stores float32, so 0.9 arrives as 0.89999998: this slack lets the
	-- exact limits pass without letting 0.89 or 1.11 through.
	unitLengthEpsilon = 1e-4,

	-- Positions farther than this on any axis are refused (ADR-0003, V.position).
	worldBound = 100000,

	-- Strings (ADR-0003 validator table).
	maxIdLength = 64,
	maxUidLength = 40,

	-- Loadout slots the player can address (game-concept: up to 3 powers).
	maxLoadoutSlots = 3,

	-- The client warns in the Output if a remote takes this long to replicate.
	remoteWaitWarningSeconds = 10,

	-- Suspicion points for a request that fails the format check (GDD formula 4).
	formatInvalidPoints = 1,

	-- Suspicion counter (GDD formula 4, rule 15): it falls suspicionDecay points per
	-- second (1 point / 10 s); above suspicionKickThreshold the player is kicked.
	-- Above half the threshold every event is logged in detail.
	suspicionKickThreshold = 20,
	suspicionDecay = 0.1,
	kickMessage = "Conexão instável detectada",
	-- The log keeps the last events in memory (ADR-0003 guardrail).
	logCapacity = 200,

	-- Slack on cooldowns for packets that arrive together (GDD formula 2). Must stay
	-- below the smallest cooldown in the Catalog (0.3 s).
	cooldownGrace = 0.08,

	-- More requests than rateAbuseFactor × refillRate inside rateAbuseWindow seconds
	-- is far above human speed: rateAbusePoints of suspicion (GDD formula 4).
	rateAbuseFactor = 3,
	rateAbuseWindow = 1,
	rateAbusePoints = 2,

	-- Token buckets (GDD formula 1). The gate keeps one bucket per player and per
	-- action; the group only shares these numbers (so Quest has 4 buckets).
	rates = {
		M1 = { bucketSize = 4, refillRate = 5 },
		Ability = { bucketSize = 3, refillRate = 2 },
		Dodge = { bucketSize = 2, refillRate = 1 },
		Ping = { bucketSize = 2, refillRate = 1 },
		Roll = { bucketSize = 2, refillRate = 1 },
		Quest = { bucketSize = 5, refillRate = 2 },
		Loadout = { bucketSize = 5, refillRate = 2 },
		Npc = { bucketSize = 3, refillRate = 1 },
	} :: { [string]: Rate },
}

return table.freeze(Net)
