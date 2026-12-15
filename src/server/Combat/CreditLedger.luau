--!strict
--[[
	Kill credit book (ADR-0007 §4, story combate/006): per living enemy, how much
	damage each player did. When the enemy dies, `creditList` says who earned credit:
	players still on the server with damage >= creditThreshold of the enemy's max HP.
	Pure: no engine API.
]]

local Types =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("Combat"))

export type Config = { creditThreshold: number }

export type Deps = { config: Config }

export type CreditLedger = {
	add: (self: CreditLedger, target: Types.EntityId, attacker: number, amount: number) -> (),
	creditList: (
		self: CreditLedger,
		target: Types.EntityId,
		maxHp: number,
		presentUserIds: { number }
	) -> { number },
	lastAttacker: (self: CreditLedger, target: Types.EntityId) -> number?,
	reset: (self: CreditLedger, target: Types.EntityId) -> (),
}

type Book = { damage: { [number]: number }, last: number? }

type Internal = CreditLedger & {
	deps: Deps,
	books: { [Types.EntityId]: Book },
}

local CreditLedger = {}
CreditLedger.__index = CreditLedger

function CreditLedger.new(deps: Deps): CreditLedger
	local self = setmetatable({ deps = deps, books = {} }, CreditLedger)
	return (self :: any) :: CreditLedger
end

--- Adds `amount` of damage by `attacker` (a userId) on `target`. NaN and amounts
--- <= 0 are ignored. The last valid attacker is remembered (the killer).
function CreditLedger.add(self: Internal, target: Types.EntityId, attacker: number, amount: number)
	if amount ~= amount or amount <= 0 then
		return
	end
	local book = self.books[target]
	if book == nil then
		book = { damage = {}, last = nil }
		self.books[target] = book
	end
	local current = book.damage[attacker] or 0
	book.damage[attacker] = current + amount
	book.last = attacker
end

--- UserIds with credit for the kill, ascending: present on the server and damage
--- of at least `creditThreshold * maxHp`. Does not clear the book.
function CreditLedger.creditList(
	self: Internal,
	target: Types.EntityId,
	maxHp: number,
	presentUserIds: { number }
): { number }
	local result: { number } = {}
	local book = self.books[target]
	if book == nil or maxHp ~= maxHp or maxHp <= 0 then
		return result
	end
	local needed = self.deps.config.creditThreshold * maxHp
	for _, userId in presentUserIds do
		local damage = book.damage[userId]
		if damage ~= nil and damage >= needed - 1e-9 then
			table.insert(result, userId)
		end
	end
	table.sort(result)
	return result
end

--- The author of the last valid hit on `target`, or nil.
function CreditLedger.lastAttacker(self: Internal, target: Types.EntityId): number?
	local book = self.books[target]
	if book == nil then
		return nil
	end
	return book.last
end

--- Forgets everything about `target` (respawn, or back to camp healed).
function CreditLedger.reset(self: Internal, target: Types.EntityId)
	self.books[target] = nil
end

return CreditLedger
