--!strict
--[[
	One Fragment roll on the server (GDD roleta-de-fragmentos rules 2-4, 7-8, 13, 15;
	story roleta/002). Two independent draws: the power (Catálogo formula 2) and the
	rarity (formula 1, with pity and luck). Everything is checked BEFORE anything is
	spent, and the Fragment, the new power and the pity counter go into the save in one
	step (`PlayerData:applyRoll`). Pure over injected dependencies.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local CatalogPools = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogPools"))
local RarityOdds = require(Shared:WaitForChild("Roll"):WaitForChild("RarityOdds"))

export type Outcome = {
	uid: string,
	powerId: string,
	rarityId: string,
	--- Pity counter after this roll.
	pityCount: number,
	--- True when the roll was the guaranteed one.
	guaranteed: boolean,
}

export type Denied = "notLoaded" | "inCombat" | "noPower" | "noFragment" | "inventoryFull" | "failed"

export type Deps = {
	playerData: {
		getView: (self: any, player: any) -> { [string]: any }?,
		applyRoll: (self: any, player: any, fragmentType: string, power: any, newPity: number) -> boolean,
		setEquipped: (self: any, player: any, uids: { string }) -> boolean,
	},
	catalog: () -> CatalogTypes.Catalog?,
	config: RarityOdds.Config & { powerStorageCap: number },
	rng: () -> number,
	newUid: () -> string,
	--- Unix seconds (`os.time`).
	now: () -> number,
	--- Took or dealt damage recently: rolling is refused (GDD rule 3).
	inCombat: (player: any) -> boolean,
	--- A luck potion is active for the player.
	luckActive: (player: any) -> boolean,
}

export type RollService = {
	roll: (self: RollService, player: any, fragmentType: string) -> (Outcome?, Denied?),
}

type Internal = RollService & { deps: Deps }

local RollService = {}
RollService.__index = RollService

function RollService.new(deps: Deps): RollService
	return setmetatable({ deps = deps }, RollService) :: any
end

local function fragmentsOf(view: { [string]: any }, fragmentType: string): number
	local fragments = view.fragments
	if type(fragments) ~= "table" then
		return 0
	end
	local earned = if type(fragments[fragmentType]) == "number" then fragments[fragmentType] else 0
	local paid = if type(fragments[fragmentType .. "_pago"]) == "number" then fragments[fragmentType .. "_pago"] else 0
	return earned + paid
end

function RollService.roll(self: Internal, player: any, fragmentType: string): (Outcome?, Denied?)
	local deps = self.deps
	local view = deps.playerData:getView(player)
	local catalog = deps.catalog()
	if view == nil or catalog == nil or type(view.ownedPowers) ~= "table" then
		return nil, "notLoaded"
	end
	if deps.inCombat(player) then
		return nil, "inCombat"
	end
	local pool = CatalogPools.poolFor(catalog, fragmentType)
	if #pool == 0 then
		return nil, "noPower"
	end
	if fragmentsOf(view, fragmentType) < 1 then
		return nil, "noFragment"
	end
	if #view.ownedPowers >= deps.config.powerStorageCap then
		return nil, "inventoryFull"
	end

	local pity = if type(view.pityCount) == "number" then view.pityCount else 0
	local chances = RarityOdds.chances(pity, deps.luckActive(player), deps.config)
	local rarityId = RarityOdds.pick(chances, deps.config.rarityOrder, deps.rng)
	local power = CatalogPools.pick(pool, deps.rng) :: CatalogTypes.Power
	local guaranteed = pity >= deps.config.pityThreshold - 1
	local newPity = pity + 1
	if table.find(deps.config.pityRarities, rarityId) ~= nil then
		newPity = 0
	end
	local uid = deps.newUid()
	local entry = { uid = uid, powerId = power.id, rarityId = rarityId, obtainedAt = deps.now(), fromPaid = false }
	if not deps.playerData:applyRoll(player, fragmentType, entry, newPity) then
		return nil, "failed"
	end
	-- The first power of a player goes straight to the loadout so there is something to fight with.
	local equipped = view.equipped
	if type(equipped) == "table" and #equipped == 0 then
		deps.playerData:setEquipped(player, { uid })
	end
	return { uid = uid, powerId = power.id, rarityId = rarityId, pityCount = newPity, guaranteed = guaranteed }, nil
end

return RollService
