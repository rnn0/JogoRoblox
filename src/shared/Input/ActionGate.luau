--!strict
--[[
	What the client lets the player do right now (GDD personagem-e-controles rule 6,
	state table; story personagem-e-controles/004). Pure. The server still refuses
	on its own (RemoteGate); this only keeps the screen from lying.
]]

export type Action = "m1" | "ability" | "dodge"

export type Snapshot = {
	--- Value of the character's `CombatState` attribute ("Free", "Stunned", "Dead", ...).
	combatState: string,
	--- Server time the stun ends (the `StunEndsAt` attribute), 0 when none.
	stunEndsAt: number,
	--- A menu (roll, powers) is open.
	menuOpen: boolean,
	--- Server time the windup of the ability in preparation ends; nil when none.
	windupEndsAt: number?,
	--- The last M1 hit is still being delivered.
	m1Active: boolean,
}

export type WalkConfig = {
	stunWalkFactor: number,
	m1WalkFactor: number,
}

local ActionGate = {}

local function stunned(snapshot: Snapshot, now: number): boolean
	return snapshot.combatState == "Stunned" or now < snapshot.stunEndsAt
end

local function preparing(snapshot: Snapshot, now: number): boolean
	return snapshot.windupEndsAt ~= nil and now < snapshot.windupEndsAt
end

--- Whether `action` may start now.
function ActionGate.can(action: Action, snapshot: Snapshot, now: number): boolean
	if snapshot.combatState == "Dead" or snapshot.menuOpen or stunned(snapshot, now) then
		return false
	end
	if action ~= "dodge" and preparing(snapshot, now) then
		return false -- only the dodge may cancel an ability in preparation (habilidades-qer rule 3)
	end
	return true
end

--- The share of `walkSpeed` the character may use now (1 = full).
function ActionGate.walkFactor(snapshot: Snapshot, now: number, config: WalkConfig): number
	if snapshot.combatState == "Dead" then
		return 0
	end
	if stunned(snapshot, now) then
		return config.stunWalkFactor
	end
	if snapshot.m1Active then
		return config.m1WalkFactor
	end
	return 1
end

return ActionGate
