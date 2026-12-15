--!strict
--[[
	The only list of client→server actions and server→client channels (ADR-0003 §1–2,
	GDD rede-e-validacao rule 1). The server builds `ReplicatedStorage/Remotes`
	from it; the client looks remotes up through it.

	Action names are "Area.Action"; the remote lives at Remotes/<Area>/<Action>.
	Each action declares its arguments (validators, in order), its token bucket
	and in which player states it is accepted.
]]

local Catalog = require(script.Parent.Config.Catalog)
local NetConfig = require(script.Parent.Config.Net)
local V = require(script.Parent.Net.Validators)

export type Validator = V.Validator

export type ActionSpec = {
	args: { Validator },
	rate: NetConfig.Rate,
	whenDead: boolean, -- accepted while the character is dead (interface actions only)
	readOnlyOk: boolean, -- accepted while the player's data is Read-only (ADR-0002)
	whenLoading: boolean?, -- accepted while the player's data is loading (default false)
	refusedWhenStunned: boolean?, -- attacks and dodge: refused while Stunned (ADR-0007 §2)
}

export type ChannelKind = "reliable" | "unreliable"

-- `any`: catalog entries have many fields; only `id` is read here.
local function ids(list: { any }): { string }
	local out = {}
	for _, item in list do
		table.insert(out, item.id)
	end
	return out
end

local fragmentTypeIds = V.idIn(ids(Catalog.fragmentTypes))
local powerIds = V.idIn(ids(Catalog.powers))
local abilitySlot = V.enum({ "Q", "E", "R" })
local loadoutSlot = V.int(1, NetConfig.maxLoadoutSlots)
local rates = NetConfig.rates

local actions: { [string]: ActionSpec } = {
	-- Combat (pressTime = GetServerTimeNow() when the button was pressed, ADR-0001)
	["Combat.M1"] = {
		args = { V.unitVector, V.position, V.serverTime }, -- aimDir, origin, pressTime
		rate = rates.M1,
		whenDead = false,
		readOnlyOk = true,
		refusedWhenStunned = true,
	},
	["Combat.Ability"] = {
		args = { abilitySlot, V.unitVector, V.position, V.serverTime }, -- slot, aimDir, origin, pressTime
		rate = rates.Ability,
		whenDead = false,
		readOnlyOk = true,
		refusedWhenStunned = true,
	},
	["Combat.Dodge"] = {
		args = { V.unitVector, V.serverTime }, -- moveDir, pressTime
		rate = rates.Dodge,
		whenDead = false,
		readOnlyOk = true,
		refusedWhenStunned = true,
	},

	-- Net: echo of the server's Ping (the same remote carries both directions)
	["Net.Ping"] = {
		args = { V.serverTime },
		rate = rates.Ping,
		whenDead = true,
		readOnlyOk = true,
		whenLoading = true,
	},

	-- Roll
	["Roll.Roll"] = {
		args = { fragmentTypeIds }, -- fragmentType
		rate = rates.Roll,
		whenDead = true,
		readOnlyOk = false,
	},

	-- Quest
	["Quest.Accept"] = {
		args = { V.id }, -- questId
		rate = rates.Quest,
		whenDead = false,
		readOnlyOk = false,
	},
	["Quest.TurnIn"] = {
		args = { V.id }, -- questId
		rate = rates.Quest,
		whenDead = false,
		readOnlyOk = false,
	},
	["Quest.Abandon"] = {
		args = { V.id }, -- questId
		rate = rates.Quest,
		whenDead = true,
		readOnlyOk = false,
	},
	["Quest.PickUpFragment"] = {
		args = { V.id }, -- spawnId
		rate = rates.Quest,
		whenDead = false,
		readOnlyOk = false,
	},

	-- Loadout (interface actions: accepted while dead)
	["Loadout.Equip"] = {
		args = { loadoutSlot, V.uid }, -- slotIndex, powerUid
		rate = rates.Loadout,
		whenDead = true,
		readOnlyOk = false,
	},
	["Loadout.Unequip"] = {
		args = { loadoutSlot }, -- slotIndex
		rate = rates.Loadout,
		whenDead = true,
		readOnlyOk = false,
	},
	["Loadout.SetActive"] = {
		args = { loadoutSlot }, -- slotIndex (keys 1/2/3)
		rate = rates.Loadout,
		whenDead = true,
		readOnlyOk = false,
	},
	["Loadout.Release"] = {
		args = { V.uid }, -- powerUid
		rate = rates.Loadout,
		whenDead = true,
		readOnlyOk = false,
	},

	-- Npc
	["Npc.Buy"] = {
		args = { V.id }, -- itemId
		rate = rates.Npc,
		whenDead = false,
		readOnlyOk = false,
	},
	["Npc.Awaken"] = {
		args = { powerIds }, -- powerId
		rate = rates.Npc,
		whenDead = false,
		readOnlyOk = false,
	},
	["Npc.UsePotion"] = {
		args = { V.id }, -- potionType
		rate = rates.Npc,
		whenDead = false,
		readOnlyOk = false,
	},
}

-- Server→client channels, at Remotes/<name>. Ping reuses the Net.Ping remote.
local serverToClient: { [string]: ChannelKind } = {
	State = "reliable",
	Result = "reliable",
	Fx = "unreliable",
}

local NetSchema = {
	actions = table.freeze(actions),
	serverToClient = table.freeze(serverToClient),
}

--- Splits "Combat.M1" into ("Combat", "M1"). Errors on a name without one dot.
function NetSchema.split(action: string): (string, string)
	local area, name = string.match(action, "^(%w+)%.(%w+)$")
	if not area or not name then
		error(`NetSchema: nome de ação inválido "{action}" (esperado "Area.Acao")`)
	end
	return area, name
end

return table.freeze(NetSchema)
