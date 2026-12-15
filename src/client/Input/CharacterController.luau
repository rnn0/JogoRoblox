--!strict
--[[
	Applies the walking speed the state allows (story personagem-e-controles/004):
	30% stunned, 50% while a M1 hit is delivered, 0 dead. The server decides the state;
	this only mirrors it so the screen does not lie.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ActionGate = require(Shared:WaitForChild("Input"):WaitForChild("ActionGate"))

export type Deps = {
	player: Player,
	run: RunService,
	now: () -> number,
	walkSpeed: number,
	walk: ActionGate.WalkConfig,
	snapshot: () -> ActionGate.Snapshot,
}

export type CharacterController = {
	start: (self: CharacterController) -> (),
}

type Internal = CharacterController & { deps: Deps }

local CharacterController = {}
CharacterController.__index = CharacterController

function CharacterController.new(deps: Deps): CharacterController
	return setmetatable({ deps = deps }, CharacterController) :: any
end

function CharacterController.start(self: Internal)
	local deps = self.deps
	deps.run.Heartbeat:Connect(function()
		local character = deps.player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid ~= nil then
			humanoid.WalkSpeed = deps.walkSpeed * ActionGate.walkFactor(deps.snapshot(), deps.now(), deps.walk)
		end
	end)
end

return CharacterController
