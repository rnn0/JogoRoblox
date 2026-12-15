--!strict
--[[
	Where a dodge goes (GDD personagem-e-controles rule 5): along the movement keys,
	backwards when none is held. Pure, always a horizontal unit vector.
]]

local EPS = 1e-4

local DodgeDirection = {}

--- `moveDir` is the Humanoid's MoveDirection (world space), `rootLook` the body's look.
function DodgeDirection.pick(moveDir: Vector3, rootLook: Vector3): Vector3
	local move = Vector3.new(moveDir.X, 0, moveDir.Z)
	if move.Magnitude > EPS then
		return move.Unit
	end
	local back = Vector3.new(-rootLook.X, 0, -rootLook.Z)
	if back.Magnitude > EPS then
		return back.Unit
	end
	return Vector3.new(0, 0, 1)
end

return DodgeDirection
