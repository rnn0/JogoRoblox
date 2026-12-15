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
	-- Facts about ProfileStore's own timing, used only by `check` (ADR-0002 §3).
	profileStore = table.freeze({
		assumeDead = 630, -- a key idle this long is taken at once (crashed server)
		autosaveSpread = 180, -- autosaves are spread over at most one autosaveInterval
		firstLoadRepeat = 5,
		loadRepeatPeriod = 10,
		sessionSteal = 40, -- a waiting server takes the session after this long
	}),
	-- Kick messages (GDD dados-do-jogador rules 6 and 8).
	failedMessage = "Não conseguimos carregar seus dados. Tente entrar de novo.",
	externalMessage = "Seus dados foram abertos em outro servidor.",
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

--- Checks the timing rules of ADR-0002 §3 (GDD formula 2). Returns what is wrong, or
--- an empty list when the settings hold together. Run by a unit test.
function PlayerDataConfig.check(config: typeof(PlayerDataConfig)): { string }
	local problems: { string } = {}
	local ps = config.profileStore
	if not (ps.assumeDead > config.autosaveInterval + ps.autosaveSpread) then
		problems[#problems + 1] = "assumeDead must be greater than autosaveInterval + autosaveSpread"
	end
	local steals = math.ceil(ps.sessionSteal / ps.loadRepeatPeriod) * ps.loadRepeatPeriod
	local needed = ps.firstLoadRepeat + steals + 10
	if config.loadTimeout < needed then
		problems[#problems + 1] = `loadTimeout {config.loadTimeout} is below the {needed} s a session takeover needs`
	end
	return problems
end

return table.freeze(PlayerDataConfig)
