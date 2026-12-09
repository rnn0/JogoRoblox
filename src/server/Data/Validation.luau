--!strict
--[[
	Checks a record after migrations and Reconcile (GDD rule 11, ADR-0002 §3.5).
	Negative numbers become 0. Power and rarity ids are checked against the
	catalog; what happens to an unknown id is story catalogo-de-poderes/004, so
	here an unknown id is only logged and nothing is deleted. Lists above their
	cap are never cut in the save.
]]

--- What validation needs from the catalog.
export type CatalogReader = {
	isKnownPower: (powerId: string) -> boolean,
	isKnownRarity: (rarityId: string) -> boolean,
}

local Validation = {}

local function clampNegatives(value: { [any]: any })
	for key, inner in value do
		if type(inner) == "number" and inner < 0 then
			value[key] = 0
		elseif type(inner) == "table" then
			clampNegatives(inner)
		end
	end
end

--- Fixes what can be fixed in place and logs the rest. `who` names the record in the log.
function Validation.run(data: { [string]: any }, catalog: CatalogReader, log: (message: string) -> (), who: string)
	clampNegatives(data)
	if type(data.ownedPowers) ~= "table" then
		log(`[Dados] {who}: ownedPowers não é uma lista ({typeof(data.ownedPowers)}), mantido como está`)
		return
	end
	for index, entry in data.ownedPowers do
		if type(entry) ~= "table" then
			log(`[Dados] {who}: ownedPowers[{tostring(index)}] não é um poder ({typeof(entry)}), mantido como está`)
			continue
		end
		if not catalog.isKnownPower(entry.powerId) then
			log(`[Dados] {who}: powerId desconhecido "{tostring(entry.powerId)}" (uid {tostring(entry.uid)})`)
		end
		if not catalog.isKnownRarity(entry.rarityId) then
			log(`[Dados] {who}: rarityId desconhecido "{tostring(entry.rarityId)}" (uid {tostring(entry.uid)})`)
		end
	end
end

return Validation
