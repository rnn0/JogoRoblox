--!strict
--[[
	The only module that reads or changes saved player data (ADR-0002, GDD
	dados-do-jogador). ProfileStore does the session lock and the writes; this
	module owns the format, migrations, validation and the rules of change.

	Story data-001: create, load, validate, release and the read-only view.
	Load failures and session takeover are story data-002; important saves,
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
}

--- What the store must offer (ProfileStore, ProfileStore.Mock or FakeStore).
export type StoreAdapter = {
	StartSessionAsync: (self: any, key: string, params: { Cancel: () -> boolean }) -> ProfileLike?,
}

export type Config = {
	keyPrefix: string,
	loadTimeout: number,
}

export type Deps = {
	store: StoreAdapter,
	catalog: CatalogReader,
	clock: () -> number,
	config: Config,
	log: (message: string) -> (),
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
}

type Session = {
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
	local session: Session = { state = "Loading", profile = nil, leaving = false }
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
		-- The kick and its message are story data-002.
		session.state = "Failed"
		return "Failed"
	end

	session.profile = profile
	profile:AddUserId(player.UserId)

	-- Migrations, reconcile and validation run on the live table the autosave writes.
	-- If any of them errors, put the record back as it was loaded, so a half-migrated
	-- record is never saved, and end in Failed (the kick is story data-002).
	local backup = deepCopy(profile.Data)
	local ok, result = pcall(prepare, self, player, profile)
	if not ok then
		profile.Data = backup
		deps.log(`[Dados] UserId {player.UserId}: erro ao preparar o registro, nada foi mudado: {tostring(result)}`)
		session.state = "Failed"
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

return PlayerData
