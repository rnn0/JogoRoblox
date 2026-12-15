--!strict
--[[
	Puts a player's character into the combat systems (story
	personagem-e-controles/003, ADR-0007 §1-2): HP by level, combat state Free, a
	moment of spawn protection, and the model bound for the HP mirror. The character
	never really dies: the Humanoid's Dead state is off and the body stays until the
	respawn (the HP shown to Roblox is at least 1, see `Health.writeMirror`).
]]

export type PlayerLike = { UserId: number }

export type Config = {
	spawnProtect: number,
}

export type Deps = {
	config: Config,
	clock: () -> number,
	health: {
		register: (self: any, id: number, maxHp: number, regenerates: boolean?) -> (),
		remove: (self: any, id: number) -> (),
	},
	combatState: {
		register: (self: any, id: number) -> (),
		remove: (self: any, id: number) -> (),
		setEffect: (self: any, id: number, effect: any, untilTime: number, value: number?) -> (),
	},
	--- Max HP for this player's level (`Health.maxHpForLevel` with the saved level).
	maxHpFor: (player: any) -> number,
	--- Binds the model to the entity id (for the HP and state mirrors); nil clears it.
	bindModel: (id: number, model: Instance?) -> (),
	--- Turns off what a character must not do (Dead state, joint breaking).
	configureCharacter: (character: Instance) -> (),
}

export type PlayerEntities = {
	onCharacter: (self: PlayerEntities, player: any, character: Instance) -> (),
	onLeaving: (self: PlayerEntities, player: any) -> (),
}

type Internal = PlayerEntities & { deps: Deps }

local PlayerEntities = {}
PlayerEntities.__index = PlayerEntities

function PlayerEntities.new(deps: Deps): PlayerEntities
	return setmetatable({ deps = deps }, PlayerEntities) :: any
end

--- A character spawned (first time or after a death): full HP, Free, protected.
function PlayerEntities.onCharacter(self: Internal, player: PlayerLike, character: Instance)
	local deps = self.deps
	local id = player.UserId
	deps.configureCharacter(character)
	-- The model first: registering writes the mirror attributes on it.
	deps.bindModel(id, character)
	deps.combatState:register(id)
	deps.health:register(id, deps.maxHpFor(player), true)
	deps.combatState:setEffect(id, "spawnProtect", deps.clock() + deps.config.spawnProtect)
end

--- The player left: forget the entity.
function PlayerEntities.onLeaving(self: Internal, player: PlayerLike)
	local id = player.UserId
	self.deps.health:remove(id)
	self.deps.combatState:remove(id)
	self.deps.bindModel(id, nil)
end

return PlayerEntities
