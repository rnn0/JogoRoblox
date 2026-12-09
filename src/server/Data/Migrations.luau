--!strict
--[[
	Format migrations, run in order when a record loads (GDD rule 10, ADR-0002 §3.5).
	`steps[n]` turns a version-n record into version n+1 and leaves the final shape.
	Version 1 is the first format, so there are no steps yet.
]]

export type Step = (data: { [string]: any }) -> ()
export type Outcome = "current" | "migrated" | "newer"

local Migrations = {}

--- The real migration list: steps[n] goes from version n to n+1.
Migrations.steps = {} :: { [number]: Step }

--- Brings `data` up to `currentVersion`. A missing schemaVersion counts as 1 and is
--- logged (GDD Edge Cases). Returns "newer" without touching anything when the record
--- comes from a newer server.
function Migrations.run(
	data: { [string]: any },
	currentVersion: number,
	steps: { [number]: Step },
	log: (message: string) -> ()
): Outcome
	local version = data.schemaVersion
	if type(version) ~= "number" then
		log("[Dados] registro sem schemaVersion: tratado como versão 1")
		version = 1
		data.schemaVersion = 1
	end
	if version > currentVersion then
		return "newer"
	end
	if version == currentVersion then
		return "current"
	end
	for from = version, currentVersion - 1 do
		local step = steps[from]
		if step == nil then
			error(`[Dados] falta a migração da versão {from} para {from + 1}`)
		end
		step(data)
		data.schemaVersion = from + 1
	end
	return "migrated"
end

return Migrations
