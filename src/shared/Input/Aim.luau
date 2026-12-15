--!strict
--[[
	Aim direction (GDD personagem-e-controles, formula 1). Pure: the client gives it
	the point under the mouse, the character position and where the camera looks.
	The server only receives a direction and checks its length (rede-e-validacao).
]]

local EPS = 1e-6

local Aim = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

--- A horizontal unit vector from the character toward the mouse. Under `aimMinDist`
--- it uses the camera; with the camera looking straight down it uses the body's
--- look direction; never zero.
function Aim.direction(
	mouseHit: Vector3,
	rootPos: Vector3,
	cameraLook: Vector3,
	bodyLook: Vector3,
	config: { aimMinDist: number }
): Vector3
	local toMouse = flat(mouseHit - rootPos)
	if toMouse.Magnitude >= config.aimMinDist then
		return toMouse.Unit
	end
	local cameraFlat = flat(cameraLook)
	if cameraFlat.Magnitude > EPS then
		return cameraFlat.Unit
	end
	local bodyFlat = flat(bodyLook)
	if bodyFlat.Magnitude > EPS then
		return bodyFlat.Unit
	end
	return Vector3.new(0, 0, -1)
end

return Aim
