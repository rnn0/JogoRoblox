--!strict
--[[
	Pure checks of a power catalog (design/gdd/catalogo-de-poderes.md, Edge Cases and formula 3).
	No Roblox services and no state, so it runs the same in a unit test and on the server.

	`validate` finds what makes a catalog unusable: the whole catalog is refused if
	anything is wrong, and the caller keeps the previous valid one (see CatalogStore).
	`checkBudget` is separate on purpose: a power outside the damage budget is a
	balance problem caught by the automatic test, not a reason to refuse the catalog.
]]

local CatalogTypes = require(script.Parent.CatalogTypes)

type Catalog = CatalogTypes.Catalog
type Power = CatalogTypes.Power
type Ability = CatalogTypes.Ability
type Shape = CatalogTypes.Shape
type Budget = CatalogTypes.Budget

local MIN_COOLDOWN = 2 -- seconds (GDD: cooldown below 2 is refused)
local BUDGET_EPSILON = 1e-9 -- so 36 and 44 exactly are inside despite float rounding

local ABILITY_KEYS = { "Q", "E", "R" }
local ABILITY_KINDS: { [string]: boolean } = { dano = true, movimento = true, ["contra-ataque"] = true }
local M1_MODES: { [string]: boolean } = { perto = true, a_distancia = true }
local FRAGMENT_RULES: { [string]: boolean } = { todos = true, estilo = true }

--- Outcome of `validate`: `ok` is true only when `errors` is empty.
export type Result = {
	ok: boolean,
	errors: { string },
	warnings: { string },
}

local CatalogValidator = {}

local function isPositive(value: any): boolean
	return type(value) == "number" and value == value and value > 0 and value < math.huge
end

local function isNonNegative(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function isHexColor(value: any): boolean
	return type(value) == "string" and string.match(value, "^#%x%x%x%x%x%x$") ~= nil
end

local function isFilled(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function checkUniqueIds(kind: string, ids: { string }, fail: (string) -> ())
	local seen: { [string]: boolean } = {}
	for _, id in ids do
		if not isFilled(id) then
			fail(`{kind} com id vazio`)
		elseif seen[id] then
			fail(`{kind} com id repetido: {id}`)
		end
		seen[id] = true
	end
end

local function checkShape(owner: string, shape: Shape?, required: boolean, fail: (string) -> ())
	if shape == nil then
		if required then
			fail(`{owner}: falta a área de acerto`)
		end
		return
	end
	if shape.kind == "caixa" then
		local size = shape.size
		if not (isPositive(size.X) and isPositive(size.Y) and isPositive(size.Z)) then
			fail(`{owner}: o tamanho da caixa precisa ser maior que 0`)
		end
		if not isNonNegative(shape.offset) then
			fail(`{owner}: a distância da caixa não pode ser negativa`)
		end
	elseif shape.kind == "esfera" then
		if not isPositive(shape.radius) then
			fail(`{owner}: o raio da esfera precisa ser maior que 0`)
		end
	elseif shape.kind == "linha" then
		if not (isPositive(shape.width) and isPositive(shape.length)) then
			fail(`{owner}: a largura e o comprimento da linha precisam ser maiores que 0`)
		end
	else
		fail(`{owner}: formato de área desconhecido`)
	end
end

local function checkAbility(powerId: string, expectedKey: string, ability: Ability, fail: (string) -> ())
	local owner = `poder {powerId}, habilidade {expectedKey}`
	if ability.key ~= expectedKey then
		fail(`{owner}: a tecla é {tostring(ability.key)}, deveria ser {expectedKey}`)
	end
	if not isFilled(ability.displayName) then
		fail(`{owner}: sem nome`)
	end
	if not ABILITY_KINDS[ability.kind] then
		fail(`{owner}: tipo desconhecido ({tostring(ability.kind)})`)
	end
	if not isPositive(ability.baseDamage) then
		fail(`{owner}: baseDamage precisa ser maior que 0`)
	end
	if not (isPositive(ability.hits) and ability.hits == math.floor(ability.hits)) then
		fail(`{owner}: hits precisa ser um inteiro maior que 0`)
	end
	if
		not (type(ability.cooldown) == "number" and ability.cooldown >= MIN_COOLDOWN and ability.cooldown < math.huge)
	then
		fail(`{owner}: cooldown precisa ser de pelo menos {MIN_COOLDOWN} s (veio {tostring(ability.cooldown)})`)
	end
	if not isNonNegative(ability.windup) then
		fail(`{owner}: windup não pode ser negativo`)
	end
	if not isPositive(ability.budgetFactor) then
		fail(`{owner}: budgetFactor precisa ser maior que 0`)
	end
	-- Every ability that deals damage shows its hit area (GDD rule 3, pillar of the prototype).
	checkShape(owner, ability.shape, ability.kind == "dano" or ability.kind == "movimento", fail)
	local projectile = ability.projectile
	if projectile ~= nil then
		if not (isPositive(projectile.speed) and isPositive(projectile.count)) then
			fail(`{owner}: o projétil precisa de velocidade e quantidade maiores que 0`)
		end
	end
end

local function checkPower(power: Power, styleIds: { [string]: boolean }, fail: (string) -> (), note: (string) -> ())
	local owner = `poder {power.id}`
	if not styleIds[power.styleId] then
		fail(`{owner}: o estilo {tostring(power.styleId)} não existe`)
	end
	if not isFilled(power.displayName) then
		fail(`{owner}: sem nome`)
	end
	if not isPositive(power.rollWeight) then
		fail(`{owner}: rollWeight precisa ser maior que 0 (veio {tostring(power.rollWeight)})`)
	end

	local m1 = power.m1
	if #m1.comboDamage == 0 then
		fail(`{owner}: o combo do M1 está vazio`)
	end
	for index, damage in m1.comboDamage do
		if not isPositive(damage) then
			fail(`{owner}: o golpe {index} do M1 precisa ter dano maior que 0`)
		end
	end
	if not isPositive(m1.strikeInterval) then
		fail(`{owner}: strikeInterval do M1 precisa ser maior que 0`)
	end
	checkShape(`{owner}, M1`, m1.shape, true, fail)

	if #power.abilities ~= #ABILITY_KEYS then
		fail(`{owner}: precisa de exatamente {#ABILITY_KEYS} habilidades (Q, E, R)`)
	else
		for index, key in ABILITY_KEYS do
			checkAbility(power.id, key, power.abilities[index], fail)
		end
	end

	if power.active and #power.awakenForms == 0 then
		note(`{owner}: sem forma de Despertar (o poder não poderá despertar)`)
	end
end

--[[
	Checks a whole catalog. Never throws on a catalog that matches the types: every problem becomes a line in
	`errors` (the catalog must be refused) or `warnings` (it loads anyway).
]]
function CatalogValidator.validate(catalog: Catalog): Result
	local errors: { string } = {}
	local warnings: { string } = {}
	local function fail(message: string)
		table.insert(errors, message)
	end
	local function note(message: string)
		table.insert(warnings, message)
	end

	if #catalog.styles == 0 then
		fail("catálogo sem estilos")
	end
	if #catalog.powers == 0 then
		fail("catálogo sem poderes")
	end
	if #catalog.rarities == 0 then
		fail("catálogo sem raridades")
	end
	if #catalog.fragmentTypes == 0 then
		fail("catálogo sem tipos de Fragmento")
	end

	local styleIds: { [string]: boolean } = {}
	local ids: { string } = {}
	for _, style in catalog.styles do
		table.insert(ids, style.id)
		styleIds[style.id] = true
		if not isHexColor(style.color) then
			fail(`estilo {style.id}: cor inválida ({tostring(style.color)})`)
		end
		if not M1_MODES[style.m1Mode] then
			fail(`estilo {style.id}: modo de M1 desconhecido ({tostring(style.m1Mode)})`)
		end
		if not isFilled(style.worldId) then
			fail(`estilo {style.id}: sem worldId`)
		end
	end
	checkUniqueIds("estilo", ids, fail)

	ids = {}
	for _, power in catalog.powers do
		table.insert(ids, power.id)
		checkPower(power, styleIds, fail, note)
	end
	checkUniqueIds("poder", ids, fail)

	ids = {}
	local orders: { [number]: boolean } = {}
	for _, rarity in catalog.rarities do
		table.insert(ids, rarity.id)
		if not isHexColor(rarity.color) then
			fail(`raridade {rarity.id}: sem cor válida ({tostring(rarity.color)})`)
		end
		if not isPositive(rarity.rarityMult) then
			fail(`raridade {rarity.id}: rarityMult precisa ser maior que 0`)
		end
		if orders[rarity.order] then
			fail(`raridade {rarity.id}: a ordem {tostring(rarity.order)} já é de outra raridade`)
		end
		orders[rarity.order] = true
	end
	checkUniqueIds("raridade", ids, fail)

	ids = {}
	for _, fragment in catalog.fragmentTypes do
		table.insert(ids, fragment.id)
		if not FRAGMENT_RULES[fragment.rule] then
			fail(`Fragmento {fragment.id}: regra desconhecida ({tostring(fragment.rule)})`)
		elseif fragment.rule == "estilo" then
			local styleId = fragment.styleId
			if styleId == nil or not styleIds[styleId] then
				fail(`Fragmento {fragment.id}: o estilo {tostring(styleId)} não existe`)
			end
		end
	end
	checkUniqueIds("Fragmento", ids, fail)

	return { ok = #errors == 0, errors = errors, warnings = warnings }
end

--[[
	Damage per second of a power, with the average crit (formula 3):
	m1_dps + sum(baseDamage x hits x budgetFactor / cooldown) over Q, E, R.
	Only call it on a power that passed `validate` (cooldown and interval above 0).
]]
function CatalogValidator.powerDps(power: Power, budget: Budget): number
	local comboTotal = 0
	for _, damage in power.m1.comboDamage do
		comboTotal += damage
	end
	local dps = comboTotal / (#power.m1.comboDamage * power.m1.strikeInterval)
	for _, ability in power.abilities do
		dps += ability.baseDamage * ability.hits * ability.budgetFactor / ability.cooldown
	end
	return dps * (1 + budget.critBonus)
end

--- True when `dps` is within `target x (1 - tolerance)` and `target x (1 + tolerance)`, both included.
function CatalogValidator.isWithinBudget(dps: number, budget: Budget): boolean
	local low = budget.target * (1 - budget.tolerance)
	local high = budget.target * (1 + budget.tolerance)
	return dps >= low - BUDGET_EPSILON and dps <= high + BUDGET_EPSILON
end

--[[
	Lists every active power outside the damage budget. Empty means the budget
	test passes. Assumes a catalog that passed `validate`.
]]
function CatalogValidator.checkBudget(catalog: Catalog): { string }
	local problems: { string } = {}
	for _, power in catalog.powers do
		if power.active then
			local dps = CatalogValidator.powerDps(power, catalog.budget)
			if not CatalogValidator.isWithinBudget(dps, catalog.budget) then
				table.insert(
					problems,
					`poder {power.id}: {string.format("%.2f", dps)} de dano por segundo, fora do orçamento`
				)
			end
		end
	end
	return problems
end

return CatalogValidator
