--!strict
--[[
	The saved record, format version 1 (GDD dados-do-jogador, "O que é salvo").
	Only strings, numbers, booleans and tables (lists without holes or maps with
	string keys): no Instance, Vector3 or function (ADR-0002). Dates are os.time().

	The template is what a new player gets and what `Reconcile` fills in from.
	A field removed in a later version must also leave the template (ADR-0002 §3.5).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlayerData"))

local Schema = {}

--- The format version this server writes.
Schema.CURRENT_VERSION = 1

--- A fresh version-1 record for a new player (GDD rule 9).
function Schema.template(): { [string]: any }
	local start = PlayerDataConfig.newPlayer
	return {
		schemaVersion = Schema.CURRENT_VERSION,
		ownedPowers = {}, -- { uid, powerId, rarityId, obtainedAt, fromPaid }
		mastery = {}, -- [powerId] = { level, xp, awakened }
		equipped = {}, -- up to 3 uids
		level = start.level,
		levelXp = 0,
		currency = start.currency,
		fragments = {
			poder = start.freeFragments,
			poder_pago = 0,
			mundo_espirito = 0,
			mundo_espirito_pago = 0,
			mundo_broca = 0,
			mundo_broca_pago = 0,
		},
		pityCount = 0,
		potions = { stored = {}, active = {} },
		quests = { active = {}, completed = {}, rewardCounter = 0, contractReadyAt = 0, trials = {} },
		dailyWeekly = {},
		receipts = {},
		flags = {},
		stats = { playTime = 0, powersRolled = 0, bossesDefeated = 0 },
		settings = {},
	}
end

return Schema
