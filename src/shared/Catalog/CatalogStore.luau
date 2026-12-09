--!strict
--[[
	Holds the catalog in use. A new catalog replaces it only if it is valid;
	otherwise the previous one stays and every problem is reported
	(GDD Edge Cases: "o servidor recusa o catálogo ao ligar e usa a última versão válida").
	The server is the only source of truth for the catalog (rule 11).
]]

local CatalogTypes = require(script.Parent.CatalogTypes)
local CatalogValidator = require(script.Parent.CatalogValidator)

type Catalog = CatalogTypes.Catalog

--- Where messages go. The composition root passes real log functions; tests pass fakes.
export type Deps = {
	reportError: (message: string) -> (),
	reportWarning: (message: string) -> (),
}

export type CatalogStore = {
	load: (self: CatalogStore, candidate: Catalog) -> boolean,
	get: (self: CatalogStore) -> Catalog?,
}

type Internal = {
	deps: Deps,
	current: Catalog?,
}

local CatalogStore = {}
CatalogStore.__index = CatalogStore

-- Freezes the catalog and every table inside it, so nobody can change it after it was validated.
local function deepFreeze(value: any)
	if type(value) == "table" and not table.isfrozen(value) then
		table.freeze(value)
		for _, inner in value do
			deepFreeze(inner)
		end
	end
end

--- Creates an empty store: `get` returns nil until a valid catalog is loaded.
function CatalogStore.new(deps: Deps): CatalogStore
	local self: Internal = { deps = deps, current = nil }
	return setmetatable(self, CatalogStore) :: any
end

--[[
	Tries to make `candidate` the catalog in use. Returns true when it was accepted.
	When refused, the previous catalog (if any) stays and each error is reported.
	An accepted catalog is frozen: it is read-only from then on.
]]
function CatalogStore.load(self: Internal, candidate: Catalog): boolean
	local result = CatalogValidator.validate(candidate)
	for _, message in result.warnings do
		self.deps.reportWarning(message)
	end
	if not result.ok then
		for _, message in result.errors do
			self.deps.reportError(message)
		end
		return false
	end
	deepFreeze(candidate)
	self.current = candidate
	return true
end

--- The catalog in use, or nil if none was ever accepted.
function CatalogStore.get(self: Internal): Catalog?
	return self.current
end

return CatalogStore
