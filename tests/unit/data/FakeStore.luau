--!strict
--[[
	In-memory store for PlayerData unit tests (ADR-0002: StoreAdapter / ProfileLike).
	Behaves like ProfileStore where PlayerData relies on it: a missing key starts
	as a copy of the template, Reconcile fills missing string keys from the
	template (also inside nested tables), EndSession writes the data back.
	No Roblox APIs, no yields.
]]

export type FakeProfile = {
	Data: any,
	userIds: { number },
	saveCount: number,
	active: boolean,
	Reconcile: (self: FakeProfile) -> (),
	AddUserId: (self: FakeProfile, userId: number) -> (),
	Save: (self: FakeProfile) -> (),
	EndSession: (self: FakeProfile) -> (),
	IsActive: (self: FakeProfile) -> boolean,
	OnLastSave: { Connect: (self: any, listener: (string) -> ()) -> any },
	--- Test helper: fires OnLastSave like ProfileStore does when the session ends.
	fireLastSave: (self: FakeProfile, reason: string) -> (),
}

export type FakeStore = {
	saved: { [string]: any },
	requestedKeys: { string },
	-- When set, StartSessionAsync calls it with the Cancel function before answering.
	beforeAnswer: ((cancel: () -> boolean) -> ())?,
	StartSessionAsync: (self: FakeStore, key: string, params: { Cancel: () -> boolean }) -> FakeProfile?,
	lastProfile: FakeProfile?,
}

local FakeStore = {}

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

-- Same rule as ProfileStore's ReconcileTable.
local function reconcile(target: { [any]: any }, template: { [any]: any })
	for key, value in template do
		if type(key) == "string" then
			if target[key] == nil then
				target[key] = deepCopy(value)
			elseif type(target[key]) == "table" and type(value) == "table" then
				reconcile(target[key], value)
			end
		end
	end
end

--- A store whose new records start as a copy of `template`.
--- `saved` maps a key to a record already in the store.
function FakeStore.new(template: { [string]: any }, saved: { [string]: any }?): FakeStore
	local store = {
		saved = saved or {},
		requestedKeys = {},
		beforeAnswer = nil,
		lastProfile = nil,
	} :: any

	function store.StartSessionAsync(self: FakeStore, key: string, params: { Cancel: () -> boolean }): FakeProfile?
		table.insert(self.requestedKeys, key)
		if self.beforeAnswer then
			self.beforeAnswer(params.Cancel)
		end
		if params.Cancel() then
			return nil
		end
		local stored = self.saved[key]
		local profile = {
			Data = if stored ~= nil then deepCopy(stored) else deepCopy(template),
			userIds = {},
			saveCount = 0,
			active = true,
		} :: any
		local lastSaveListeners: { (string) -> () } = {}
		profile.OnLastSave = {
			Connect = function(_, listener: (string) -> ())
				table.insert(lastSaveListeners, listener)
				return { Disconnect = function() end }
			end,
		}
		function profile.fireLastSave(_: FakeProfile, reason: string)
			for _, listener in lastSaveListeners do
				listener(reason)
			end
		end
		function profile.Reconcile(p: FakeProfile)
			reconcile(p.Data, template)
		end
		function profile.AddUserId(p: FakeProfile, userId: number)
			table.insert(p.userIds, userId)
		end
		function profile.Save(p: FakeProfile)
			self.saved[key] = deepCopy(p.Data)
			p.saveCount += 1
		end
		function profile.EndSession(p: FakeProfile)
			if p.active then
				p:Save()
				p.active = false
			end
		end
		function profile.IsActive(p: FakeProfile): boolean
			return p.active
		end
		self.lastProfile = profile
		return profile
	end

	return store
end

return FakeStore
