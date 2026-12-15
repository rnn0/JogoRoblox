--!strict
--[[
	The only module that reads or changes saved player data (ADR-0002, GDD
	dados-do-jogador). ProfileStore does the session lock and the writes; this
	module owns the format, migrations, validation and the rules of change.

	Story data-001: create, load, validate, release and the read-only view.
	Story data-002: a failed load or a taken session kicks the player. Important saves,
	change functions and Read-only behaviour are story data-003.
]]

local Migrations = require(script.Parent.Migrations)
local Schema = require(script.Parent.Schema)
local Validation = require(script.Parent.Validation)

export type LoadState = "Loading" | "Loaded" | "ReadOnly" | "Failed" | "Leaving"
export type CatalogReader = Validation.CatalogReader

--- A tiny signal; ProfileStore's and our fake's signals both fit it.
export type SignalLike<T...> = {
	Connect: (self: any, listener: (T...) -> ()) -> any,
}

--- What a loaded profile must offer (ProfileStore profile or the test FakeStore).
export type ProfileLike = {
	Data: any,
	Reconcile: (self: any) -> (),
	AddUserId: (self: any, userId: number) -> (),
	Save: (self: any) -> (),
	EndSession: (self: any) -> (),
	IsActive: (self: any) -> boolean,
	--- Fires the reason ("Manual", "External" or "Shutdown") when the session ends.
	OnLastSave: SignalLike<string>,
}

--- What the store must offer (ProfileStore, ProfileStore.Mock or FakeStore).
export type StoreAdapter = {
	StartSessionAsync: (self: any, key: string, params: { Cancel: () -> boolean }) -> ProfileLike?,
}

export type Config = {
	keyPrefix: string,
	loadTimeout: number,
	--- Seconds between two writes (ProfileStore limit, ADR-0002).
	minWriteGap: number?,
	--- Shown when the data could not be loaded (rule 8).
	failedMessage: string,
	--- Shown when another server took the session (rule 6).
	externalMessage: string,
}

export type Deps = {
	store: StoreAdapter,
	catalog: CatalogReader,
	clock: () -> number,
	config: Config,
	log: (message: string) -> (),
	--- Removes the player from the server with a message (`Player:Kick` in the game).
	kick: (player: Player, message: string) -> (),
	migrations: { [number]: Migrations.Step }?, -- defaults to Migrations.steps; tests inject their own
	currentVersion: number?, -- defaults to Schema.CURRENT_VERSION
}

--- Frozen deep copy of a record, safe to hand to other systems and the client.
export type DataView = { [string]: any }

export type PlayerData = {
	Changed: SignalLike<Player, DataView>,
	loadAsync: (self: PlayerData, player: Player) -> LoadState,
	release: (self: PlayerData, player: Player) -> (),
	getState: (self: PlayerData, player: Player) -> LoadState?,
	getView: (self: PlayerData, player: Player) -> DataView?,
	--- Spends 1 Fragment of `fragmentType` (earned first, then bought), adds the power and sets
	--- the pity counter in one step. False when not Loaded or no Fragment (nothing changes).
	applyRoll: (self: PlayerData, player: Player, fragmentType: string, power: PowerEntry, newPity: number) -> boolean,
	--- Puts up to 3 owned powers (by uid) in the loadout. False for an unknown or repeated uid.
	setEquipped: (self: PlayerData, player: Player, uids: { string }) -> boolean,
	--- Adds earned Fragments (quests, debug grants).
	addFragments: (self: PlayerData, player: Player, fragmentType: string, amount: number) -> boolean,
	--- Asks for a save soon: at once when the last was over `minWriteGap` ago, else later (step).
	requestImportantSave: (self: PlayerData, player: Player) -> (),
	--- Flushes the saves that waited for the write gap (call every Heartbeat).
	step: (self: PlayerData) -> (),
}

--- One owned power, as saved (GDD dados-do-jogador).
export type PowerEntry = {
	uid: string,
	powerId: string,
	rarityId: string,
	obtainedAt: number,
	fromPaid: boolean,
}

type Session = {
	lastSaveAt: number,
	savePending: boolean,
	state: LoadState,
	profile: ProfileLike?,
	leaving: boolean,
}

type Listener = (Player, DataView) -> ()

type Internal = PlayerData & {
	deps: Deps,
	sessions: { [Player]: Session },
	listeners: { Listener },
}

local PlayerData = {}
PlayerData.__index = PlayerData

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

local function deepFreeze(value: any): any
	if type(value) == "table" and not table.isfrozen(value) then
		for _, inner in value do
			deepFreeze(inner)
		end
		table.freeze(value)
	end
	return value
end

--- Builds the module with its dependencies injected (testable without Roblox).
function PlayerData.new(deps: Deps): PlayerData
	local self = setmetatable({
		deps = deps,
		sessions = {},
		listeners = {},
	}, PlayerData) :: any
	self.Changed = {
		Connect = function(_, listener: Listener)
			table.insert(self.listeners, listener)
			return {
				Disconnect = function()
					local index = table.find(self.listeners, listener)
					if index then
						table.remove(self.listeners, index)
					end
				end,
			}
		end,
	}
	return self :: PlayerData
end

local function fireChanged(self: Internal, player: Player)
	local view = self:getView(player)
	if view == nil then
		return
	end
	for _, listener in table.clone(self.listeners) do
		task.spawn(listener, player, view)
	end
end

-- Migrates, reconciles and validates a freshly loaded record in place.
-- Returns "ReadOnly" for a record written by a newer server (left untouched), else "Loaded".
local function prepare(self: Internal, player: Player, profile: ProfileLike): LoadState
	local deps = self.deps
	local currentVersion = deps.currentVersion or Schema.CURRENT_VERSION
	local outcome = Migrations.run(profile.Data, currentVersion, deps.migrations or Migrations.steps, deps.log)
	if outcome == "newer" then
		-- A newer server wrote this record: change nothing (story data-003 refuses writes).
		return "ReadOnly"
	end
	profile:Reconcile()
	Validation.run(profile.Data, deps.catalog, deps.log, `UserId {player.UserId}`)
	return "Loaded"
end

--- Starts the player's session, then migrates, reconciles and validates the record.
--- Yields. Returns the state the player ends in.
function PlayerData.loadAsync(self: Internal, player: Player): LoadState
	local deps = self.deps
	local session: Session =
		{ state = "Loading", profile = nil, leaving = false, lastSaveAt = -1000, savePending = false }
	self.sessions[player] = session

	local started = deps.clock()
	local profile = deps.store:StartSessionAsync(`{deps.config.keyPrefix}{player.UserId}`, {
		Cancel = function()
			return session.leaving or deps.clock() - started >= deps.config.loadTimeout
		end,
	})

	if session.leaving then
		-- The player left while loading. ProfileStore already lets go of the lock when
		-- Cancel stops it; this covers a store adapter that hands the profile back anyway.
		if profile then
			profile:EndSession()
		end
		return "Leaving"
	end
	if profile == nil then
		session.state = "Failed"
		deps.log(`[Dados] UserId {player.UserId}: não foi possível abrir a sessão, jogador removido`)
		deps.kick(player, deps.config.failedMessage)
		return "Failed"
	end

	session.profile = profile
	profile:AddUserId(player.UserId)
	-- Another server took the session: stop accepting changes and send the player away.
	-- (Never OnSessionEnd for this: ADR-0002 forbids it.)
	profile.OnLastSave:Connect(function(reason: string)
		-- `release` sets the state to Leaving, so a player who already left is skipped.
		if reason == "External" and (session.state == "Loaded" or session.state == "ReadOnly") then
			session.state = "Leaving"
			deps.log(`[Dados] UserId {player.UserId}: sessão aberta em outro servidor, jogador removido`)
			deps.kick(player, deps.config.externalMessage)
		end
	end)

	-- Migrations, reconcile and validation run on the live table the autosave writes.
	-- If any of them errors, put the record back as it was loaded, so a half-migrated
	-- record is never saved, and end in Failed with the player kicked.
	local backup = deepCopy(profile.Data)
	local ok, result = pcall(prepare, self, player, profile)
	if not ok then
		profile.Data = backup
		deps.log(`[Dados] UserId {player.UserId}: erro ao preparar o registro, nada foi mudado: {tostring(result)}`)
		session.state = "Failed"
		deps.kick(player, deps.config.failedMessage)
		return "Failed"
	end
	session.state = result :: LoadState

	fireChanged(self, player)
	return session.state
end

--- Ends the player's session: ProfileStore saves and releases the lock.
--- Safe to call while loading; the load then stops and releases on its own.
function PlayerData.release(self: Internal, player: Player)
	local session = self.sessions[player]
	if session == nil then
		return
	end
	self.sessions[player] = nil
	session.leaving = true
	session.state = "Leaving"
	if session.profile then
		session.profile:EndSession()
	end
end

--- The player's data state, or nil if the player has no session here.
function PlayerData.getState(self: Internal, player: Player): LoadState?
	local session = self.sessions[player]
	return if session then session.state else nil
end

--- A frozen copy of the record for reading (HUD, other systems). Never the saved table.
function PlayerData.getView(self: Internal, player: Player): DataView?
	local session = self.sessions[player]
	if session == nil or session.profile == nil or (session.state ~= "Loaded" and session.state ~= "ReadOnly") then
		return nil
	end
	return deepFreeze(deepCopy(session.profile.Data))
end

-- The record of a player whose data is Loaded; nil otherwise (changes are refused).
local function loadedData(self: Internal, player: Player): ({ [string]: any }?, Session?)
	local session = self.sessions[player]
	if session == nil or session.profile == nil or session.state ~= "Loaded" then
		return nil, nil
	end
	return session.profile.Data, session
end

local function saveGap(self: Internal): number
	return self.deps.config.minWriteGap or 7
end

function PlayerData.requestImportantSave(self: Internal, player: Player)
	local _, session = loadedData(self, player)
	if session == nil or session.profile == nil then
		return
	end
	local now = self.deps.clock()
	if now - session.lastSaveAt >= saveGap(self) then
		session.lastSaveAt = now
		session.savePending = false
		local profile = session.profile
		task.spawn(function()
			profile:Save() -- may yield: the caller (a roll) must not wait for the store
		end)
	else
		session.savePending = true
	end
end

function PlayerData.step(self: Internal)
	local now = self.deps.clock()
	for _, session in self.sessions do
		if session.savePending and session.profile ~= nil and now - session.lastSaveAt >= saveGap(self) then
			session.savePending = false
			session.lastSaveAt = now
			local profile = session.profile
			task.spawn(function()
				profile:Save()
			end)
		end
	end
end

local function spendOne(fragments: { [string]: any }, key: string): boolean
	local have = fragments[key]
	if type(have) == "number" and have >= 1 then
		fragments[key] = have - 1
		return true
	end
	return false
end

function PlayerData.applyRoll(
	self: Internal,
	player: Player,
	fragmentType: string,
	power: PowerEntry,
	newPity: number
): boolean
	local data = loadedData(self, player)
	if data == nil or type(data.fragments) ~= "table" or type(data.ownedPowers) ~= "table" then
		return false
	end
	local fromPaid = false
	if not spendOne(data.fragments, fragmentType) then
		if not spendOne(data.fragments, fragmentType .. "_pago") then
			return false
		end
		fromPaid = true
	end
	local entry = table.clone(power)
	entry.fromPaid = fromPaid
	table.insert(data.ownedPowers, entry)
	data.pityCount = newPity
	if type(data.stats) == "table" then
		data.stats.powersRolled = (data.stats.powersRolled or 0) + 1
	end
	PlayerData.requestImportantSave(self, player)
	fireChanged(self, player)
	return true
end

function PlayerData.setEquipped(self: Internal, player: Player, uids: { string }): boolean
	local data = loadedData(self, player)
	if data == nil or type(data.ownedPowers) ~= "table" or #uids > 3 then
		return false
	end
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		local owned = false
		for _, entry in data.ownedPowers do
			if entry.uid == uid then
				owned = true
				break
			end
		end
		if not owned or seen[uid] then
			return false
		end
		seen[uid] = true
	end
	data.equipped = table.clone(uids)
	PlayerData.requestImportantSave(self, player)
	fireChanged(self, player)
	return true
end

function PlayerData.addFragments(self: Internal, player: Player, fragmentType: string, amount: number): boolean
	local data = loadedData(self, player)
	if data == nil or type(data.fragments) ~= "table" or amount <= 0 or amount ~= amount then
		return false
	end
	data.fragments[fragmentType] = (data.fragments[fragmentType] or 0) + amount
	PlayerData.requestImportantSave(self, player)
	fireChanged(self, player)
	return true
end

return PlayerData
