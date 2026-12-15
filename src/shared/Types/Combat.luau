--!strict
--[[
	Combat data types shared by the damage path (ADR-0007 Key Interfaces):
	what a hit says, and what `Damage.apply` answers.
]]

export type EntityId = number

--- Why a hit did nothing.
export type Blocked = "dead" | "iframes" | "counter" | "protected" | "frozen"

--- One hit. The caller says who, on whom, with which move and when; the amount
--- and the reaction come from the Catálogo and the enemy data.
export type DamageHit = {
	attacker: EntityId?,
	target: EntityId,
	abilityId: string?,
	--- Damage before crit and shield (Catálogo `abilityDamage`, or the enemy's).
	baseAmount: number,
	reaction: "leve" | "pesado" | "nenhuma",
	hitTime: number,
	--- The attacker is a player: only these hits can crit and earn credit.
	fromPlayer: boolean,
	--- Skip the crit draw (stored damage released by a time freeze was already drawn).
	noCrit: boolean?,
}

export type DamageOutcome = {
	applied: number,
	isCrit: boolean,
	blocked: Blocked?,
	killed: boolean,
}

--- What the `Killed` signal carries (ADR-0007 §4, story combate/006).
export type KillInfo = {
	targetId: EntityId,
	--- "enemy" | "elite" | "boss" (the enemy data decides).
	kind: string,
	--- UserId of whoever landed the last processed hit, if a player.
	killerUserId: number?,
	--- UserIds with credit: still on the server, damage >= creditThreshold of max HP.
	creditUserIds: { number },
	position: Vector3,
	--- Server clock (GetServerTimeNow) at the kill.
	at: number,
}

return {}
