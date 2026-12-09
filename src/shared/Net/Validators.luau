--!strict
--[[
	Format validators `V` for client requests (ADR-0003 §2, GDD rede-e-validacao rule 6).
	Pure Luau: each validator takes the raw value a client sent and returns
	(ok, cleanValue). None of them accepts a table, Instance, buffer or function,
	NaN, infinity or an over-long string.
]]

local NetConfig = require(script.Parent.Parent.Config.Net)

--- Checks one raw argument. Returns true and the cleaned value, or false.
export type Validator = (value: unknown) -> (boolean, any)

local V = {}

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isFiniteVector(value: unknown): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local v = value :: Vector3
	return isFiniteNumber(v.X) and isFiniteNumber(v.Y) and isFiniteNumber(v.Z)
end

local function isShortString(value: unknown, maxLength: number): boolean
	return type(value) == "string" and #value >= 1 and #value <= maxLength
end

local function toSet(list: { string }): { [string]: boolean }
	local set = {}
	for _, item in list do
		set[item] = true
	end
	return set
end

--- A direction: finite Vector3 with length 0.9–1.1. The clean value is normalized.
function V.unitVector(value: unknown): (boolean, any)
	if not isFiniteVector(value) then
		return false, nil
	end
	local v = value :: Vector3
	local length = v.Magnitude
	local eps = NetConfig.unitLengthEpsilon
	if length < NetConfig.unitLengthMin - eps or length > NetConfig.unitLengthMax + eps then
		return false, nil
	end
	return true, v.Unit
end

--- A world position: finite Vector3 inside ±worldBound on every axis.
function V.position(value: unknown): (boolean, any)
	if not isFiniteVector(value) then
		return false, nil
	end
	local v = value :: Vector3
	local bound = NetConfig.worldBound
	if math.abs(v.X) > bound or math.abs(v.Y) > bound or math.abs(v.Z) > bound then
		return false, nil
	end
	return true, v
end

--- A server-clock time: any finite number. The time window (ADR-0001) is the handler's check.
function V.serverTime(value: unknown): (boolean, any)
	if not isFiniteNumber(value) then
		return false, nil
	end
	return true, value
end

--- A string from a fixed list, e.g. V.enum({ "Q", "E", "R" }).
function V.enum(options: { string }): Validator
	local allowed = toSet(options)
	return function(value: unknown): (boolean, any)
		if type(value) ~= "string" or not allowed[value] then
			return false, nil
		end
		return true, value
	end
end

--- A catalog id: a string of up to maxIdLength that is in `ids`.
function V.idIn(ids: { string }): Validator
	local allowed = toSet(ids)
	return function(value: unknown): (boolean, any)
		if not isShortString(value, NetConfig.maxIdLength) or not allowed[value :: string] then
			return false, nil
		end
		return true, value
	end
end

--- An id whose list is not in the catalog yet (quests, map spawns, shop items, potions):
--- up to maxIdLength letters, digits, `_` or `-`. The handler checks it exists.
function V.id(value: unknown): (boolean, any)
	if not isShortString(value, NetConfig.maxIdLength) or not string.match(value :: string, "^[%w_%-]+$") then
		return false, nil
	end
	return true, value
end

--- A power instance uid: up to maxUidLength letters, digits, `_` or `-`.
function V.uid(value: unknown): (boolean, any)
	if not isShortString(value, NetConfig.maxUidLength) or not string.match(value :: string, "^[%w_%-]+$") then
		return false, nil
	end
	return true, value
end

--- A whole number inside [min, max].
function V.int(min: number, max: number): Validator
	return function(value: unknown): (boolean, any)
		if not isFiniteNumber(value) then
			return false, nil
		end
		local n = value :: number
		if math.floor(n) ~= n or n < min or n > max then
			return false, nil
		end
		return true, n
	end
end

return table.freeze(V)
