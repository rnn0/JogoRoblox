--!strict
--[[
	Which power the player holds in hand, read from the Player attributes the server
	mirrors (`Equipped` = "uid;uid;uid", `OwnedPowers` = "uid|powerId|rarityId;...",
	`ActiveSlot`). Pure, so the client and the tests share it.
]]

local ActiveLoadout = {}

--- The `powerId` in the active slot (1 when `activeSlot` is not a number), or nil when
--- the slot is empty or the attributes are not there yet.
function ActiveLoadout.powerId(equipped: any, owned: any, activeSlot: any): string?
	if type(equipped) ~= "string" or type(owned) ~= "string" then
		return nil
	end
	local slot = if type(activeSlot) == "number" then activeSlot else 1
	local uid = string.split(equipped, ";")[slot]
	if uid == nil or uid == "" then
		return nil
	end
	for entry in string.gmatch(owned, "([^;]+)") do
		local parts = string.split(entry, "|")
		if parts[1] == uid then
			return parts[2]
		end
	end
	return nil
end

return ActiveLoadout
