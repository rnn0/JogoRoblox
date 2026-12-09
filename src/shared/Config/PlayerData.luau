--!strict
--[[
	Save settings (GDD dados-do-jogador: Core Rules and Tuning Knobs; ADR-0002 §2).
	The one place that picks the store name: `PlayerData` in the published game,
	`PlayerData_dev` in Studio, so tests never touch real saves.
]]

local PlayerDataConfig = {
	storeName = "PlayerData",
	devStoreName = "PlayerData_dev",
	-- Key of one player's record: keyPrefix .. UserId.
	keyPrefix = "player_",

	-- Seconds between automatic saves (ProfileStore AUTO_SAVE_PERIOD; its default is 300).
	autosaveInterval = 180,
	-- Minimum seconds between two writes of the same key (story data-003).
	minWriteGap = 7,
	-- Seconds before giving up on loading (longer than ProfileStore's ~45 s session takeover).
	loadTimeout = 60,
	-- Powers a player can hold (GDD rule 12). Over the cap nothing is deleted.
	powerStorageCap = 30,

	-- What a new record starts with (GDD rule 9).
	newPlayer = table.freeze({
		level = 1,
		currency = 0,
		freeFragments = 1, -- `fragments.poder`: the onboarding's free Fragment
	}),
}

--- The store name for this run: the dev store in Studio, the real one otherwise.
function PlayerDataConfig.storeNameFor(isStudio: boolean): string
	return if isStudio then PlayerDataConfig.devStoreName else PlayerDataConfig.storeName
end

return table.freeze(PlayerDataConfig)
