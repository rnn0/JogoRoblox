--!strict
--[[
	Attack tokens (GDD inimigos-e-ia rule 7, story inimigos-e-ia/005): each player
	can have at most `attackTokens` enemies winding up an attack at once. An enemy
	asks with `tryTake`, keeps the token through freeze or stun, and gives it back
	when it dies, returns to camp, or loses the target (`release`). A player who
	dies or leaves frees all of theirs (`releaseAllFor`).
]]

export type Config = {
	attackTokens: number,
}

export type Deps = {
	config: Config,
}

export type AttackTokens = {
	--- True when the enemy holds a token for the player (new or already held).
	tryTake: (self: AttackTokens, playerId: number, enemyId: number) -> boolean,
	--- Gives back the token the enemy holds for that player, if any.
	release: (self: AttackTokens, playerId: number, enemyId: number) -> (),
	--- Gives back whatever token the enemy holds, for any player.
	releaseEnemy: (self: AttackTokens, enemyId: number) -> (),
	--- Frees every token held for the player.
	releaseAllFor: (self: AttackTokens, playerId: number) -> (),
	--- How many tokens are in use for the player.
	held: (self: AttackTokens, playerId: number) -> number,
}

type Internal = AttackTokens & {
	deps: Deps,
	byPlayer: { [number]: { [number]: true } },
	byEnemy: { [number]: number },
}

local AttackTokens = {}
AttackTokens.__index = AttackTokens

--- Creates the token book.
function AttackTokens.new(deps: Deps): AttackTokens
	local self = {
		deps = deps,
		byPlayer = {},
		byEnemy = {},
	}
	return setmetatable(self, AttackTokens) :: any
end

function AttackTokens.tryTake(self: Internal, playerId: number, enemyId: number): boolean
	local current = self.byEnemy[enemyId]
	if current == playerId then
		return true
	end
	if current ~= nil then
		return false -- one token per enemy: it must give the old one back first
	end
	local set = self.byPlayer[playerId]
	if set == nil then
		set = {}
		self.byPlayer[playerId] = set
	end
	local count = 0
	for _ in set do
		count += 1
	end
	if count >= self.deps.config.attackTokens then
		return false
	end
	set[enemyId] = true
	self.byEnemy[enemyId] = playerId
	return true
end

function AttackTokens.release(self: Internal, playerId: number, enemyId: number)
	if self.byEnemy[enemyId] ~= playerId then
		return
	end
	self:releaseEnemy(enemyId)
end

function AttackTokens.releaseEnemy(self: Internal, enemyId: number)
	local playerId = self.byEnemy[enemyId]
	if playerId == nil then
		return
	end
	self.byEnemy[enemyId] = nil
	local set = self.byPlayer[playerId]
	if set ~= nil then
		set[enemyId] = nil
		if next(set) == nil then
			self.byPlayer[playerId] = nil
		end
	end
end

function AttackTokens.releaseAllFor(self: Internal, playerId: number)
	local set = self.byPlayer[playerId]
	if set == nil then
		return
	end
	for enemyId in set do
		self.byEnemy[enemyId] = nil
	end
	self.byPlayer[playerId] = nil
end

function AttackTokens.held(self: Internal, playerId: number): number
	local count = 0
	local set = self.byPlayer[playerId]
	if set ~= nil then
		for _ in set do
			count += 1
		end
	end
	return count
end

return AttackTokens
