--!strict
--[[
	Shift = dodge (GDD personagem-e-controles rule 5, story 005). The impulse starts on
	the same frame as the key (ADR-0001: nothing waits for the server); the server
	decides the invincibility. `LinearVelocity` in Plane mode keeps the body on the
	ground plane with a finite force, so a wall still stops it (ADR-0004).
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DodgeDirection = require(Shared:WaitForChild("Input"):WaitForChild("DodgeDirection"))

export type Deps = {
	player: Player,
	input: UserInputService,
	fire: (moveDir: Vector3, pressTime: number) -> (),
	now: () -> number,
	config: { dodgeSpeed: number, dodgeDuration: number, dodgeCooldown: number },
	--- ActionGate says the dodge may start.
	canDodge: () -> boolean,
}

export type Dodge = {
	start: (self: Dodge) -> (),
}

type Internal = Dodge & { deps: Deps, nextAt: number }

local Dodge = {}
Dodge.__index = Dodge

function Dodge.new(deps: Deps): Dodge
	return setmetatable({ deps = deps, nextAt = 0 }, Dodge) :: any
end

local function impulse(deps: Deps, root: BasePart, direction: Vector3)
	local attachment = Instance.new("Attachment")
	attachment.Name = "DodgeAttachment"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	velocity.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	velocity.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	velocity.PlaneVelocity = Vector2.new(direction.X * deps.config.dodgeSpeed, direction.Z * deps.config.dodgeSpeed)
	velocity.MaxForce = 100000 -- finite on purpose (control manifest)
	velocity.Parent = root
	local debris = game:GetService("Debris")
	debris:AddItem(velocity, deps.config.dodgeDuration)
	debris:AddItem(attachment, deps.config.dodgeDuration)
end

local function trigger(self: Internal)
	local deps = self.deps
	local now = deps.now()
	if now < self.nextAt or not deps.canDodge() then
		return
	end
	local character = deps.player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return
	end
	self.nextAt = now + deps.config.dodgeCooldown
	local direction = DodgeDirection.pick(humanoid.MoveDirection, root.CFrame.LookVector)
	impulse(deps, root, direction)
	deps.fire(direction, now)
end

--- Starts listening to Shift.
function Dodge.start(self: Internal)
	self.deps.input.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.KeyCode == Enum.KeyCode.LeftShift then
			trigger(self)
		end
	end)
end

return Dodge
