--!strict
--[[
	A player's strike from the request to the damage (story combate/007, ADR-0001 §2,
	GDD combate rules 1-6). One path for M1 and, later, the Q/E/R abilities:

	1. the press time goes through `LagComp.acceptedTime`;
	2. the origin counts only within `originTolerance` of the server position;
	3. `hitTime = acceptedTime + windup`; if it has passed, the area is checked now with
	   the enemies rewound to `viewTime`, else the strike waits in the single queue and
	   is checked with the current positions when the loop reaches `hitTime`;
	4. every enemy the area touches takes one `Damage.apply` (once per strike).

	The server decides everything: the client only sent a direction, a point and a time.
	Pure: positions, clocks and the world come in through `Deps`.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("Combat"))
local LagComp = require(script.Parent:WaitForChild("LagComp"))
local StrikeQueue = require(script.Parent:WaitForChild("StrikeQueue"))

--- What a strike does, already resolved from the Catálogo by the caller.
export type Move = {
	--- Catálogo id of the ability; nil for the M1 combo.
	abilityId: string?,
	shape: CatalogTypes.Shape,
	--- Damage before crit (`CatalogMath.abilityDamage` with rarity and awaken).
	baseAmount: number,
	reaction: "leve" | "pesado" | "nenhuma",
	--- Seconds between the press and the hit (0 for M1).
	windup: number,
	--- Control effect on the enemies this hit touches (time freeze / slow), applied before the damage.
	effect: { kind: string, duration: number, factor: number }?,
}

export type Attacker = {
	id: number,
	--- Where the server has the character.
	position: Vector3,
}

--- What one landed hit tells the world (enemy reaction, Fx, ...).
export type HitInfo = {
	attackerId: number,
	target: Types.EntityId,
	reaction: "leve" | "pesado" | "nenhuma",
	hitTime: number,
	aimDir: Vector3,
	origin: Vector3,
	outcome: Types.DamageOutcome,
}

export type Config = LagComp.Config & {
	originTolerance: number,
}

export type Deps = {
	lag: Config,
	maxPending: number,
	hitQuery: {
		query: (
			self: any,
			area: { shape: CatalogTypes.Shape, aimDir: Vector3 },
			origin: Vector3,
			viewTime: number,
			candidates: { Types.EntityId }
		) -> { Types.EntityId },
	},
	damage: { apply: (self: any, hit: Types.DamageHit) -> Types.DamageOutcome },
	--- The player's round trip, seconds (PingService).
	rtt: (playerId: number) -> number,
	--- Still alive: a strike waiting for its windup is dropped when the attacker died.
	isAlive: (playerId: number) -> boolean,
	--- Every enemy that can be hit.
	candidates: () -> { Types.EntityId },
	onHit: ((info: HitInfo) -> ())?,
	--- A move with an `effect` touched these enemies.
	onEffect: ((
		attackerId: number,
		effect: { kind: string, duration: number, factor: number },
		targets: { Types.EntityId },
		hitTime: number
	) -> ())?,
}

export type Submit = "resolved" | "queued" | "refused"

export type PlayerStrike = {
	--- A strike request that already passed the RemoteGate. `receiveTime` is the server clock now.
	submit: (
		self: PlayerStrike,
		attacker: Attacker,
		move: Move,
		aimDir: Vector3,
		origin: Vector3,
		pressTime: number,
		receiveTime: number
	) -> (Submit, boolean),
	--- Resolves the strikes whose windup ended (call every Heartbeat).
	step: (self: PlayerStrike, now: number) -> (),
	--- The player left or died: their waiting strikes are dropped.
	forget: (self: PlayerStrike, playerId: number) -> (),
	pending: (self: PlayerStrike) -> number,
}

type Waiting = {
	attackerId: number,
	move: Move,
	aimDir: Vector3,
	origin: Vector3,
	hitTime: number,
}

type Internal = PlayerStrike & {
	deps: Deps,
	queue: StrikeQueue.StrikeQueue<Waiting>,
}

local PlayerStrike = {}
PlayerStrike.__index = PlayerStrike

function PlayerStrike.new(deps: Deps): PlayerStrike
	local self = setmetatable({
		deps = deps,
		queue = StrikeQueue.new(),
	}, PlayerStrike)
	return (self :: any) :: PlayerStrike
end

-- Checks the area and damages each enemy it touches.
local function resolve(self: Internal, waiting: Waiting, viewTime: number)
	local deps = self.deps
	local move = waiting.move
	local targets = deps.hitQuery:query(
		{ shape = move.shape, aimDir = waiting.aimDir },
		waiting.origin,
		viewTime,
		deps.candidates()
	)
	if move.effect ~= nil and deps.onEffect ~= nil and #targets > 0 then
		deps.onEffect(waiting.attackerId, move.effect, targets, waiting.hitTime)
	end
	for _, target in targets do
		local outcome = deps.damage:apply({
			attacker = waiting.attackerId,
			target = target,
			abilityId = move.abilityId,
			baseAmount = move.baseAmount,
			reaction = move.reaction,
			hitTime = waiting.hitTime,
			fromPlayer = true,
		})
		if outcome.blocked == nil and deps.onHit ~= nil then
			deps.onHit({
				attackerId = waiting.attackerId,
				target = target,
				reaction = move.reaction,
				hitTime = waiting.hitTime,
				aimDir = waiting.aimDir,
				origin = waiting.origin,
				outcome = outcome,
			})
		end
	end
end

--- Returns what happened and whether the press time had a sane format (false = the
--- caller adds one suspicion point, ADR-0003).
function PlayerStrike.submit(
	self: Internal,
	attacker: Attacker,
	move: Move,
	aimDir: Vector3,
	origin: Vector3,
	pressTime: number,
	receiveTime: number
): (Submit, boolean)
	local deps = self.deps
	local rtt = deps.rtt(attacker.id)
	local accepted, formatOk = LagComp.acceptedTime(pressTime, receiveTime, rtt, deps.lag)
	-- An origin far from the server's position is ignored: the strike starts where the server sees the player.
	local usedOrigin = origin
	if (origin - attacker.position).Magnitude > deps.lag.originTolerance then
		usedOrigin = attacker.position
	end
	local waiting: Waiting = {
		attackerId = attacker.id,
		move = move,
		aimDir = aimDir,
		origin = usedOrigin,
		hitTime = accepted + move.windup,
	}
	if waiting.hitTime <= receiveTime then
		resolve(self, waiting, LagComp.viewTime(waiting.hitTime, receiveTime, rtt, deps.lag))
		return "resolved", formatOk
	end
	if not self.queue:push(attacker.id, waiting.hitTime, waiting, deps.maxPending) then
		return "refused", formatOk
	end
	return "queued", formatOk
end

function PlayerStrike.step(self: Internal, now: number)
	for _, entry in self.queue:popDue(now) do
		local waiting = entry.item
		if self.deps.isAlive(waiting.attackerId) then
			-- Waited for its windup: the current positions (the story's rule); `now` rewinds nothing.
			resolve(self, waiting, now)
		end
	end
end

function PlayerStrike.forget(self: Internal, playerId: number)
	self.queue:clearOwner(playerId)
end

function PlayerStrike.pending(self: Internal): number
	return self.queue:count()
end

return PlayerStrike
