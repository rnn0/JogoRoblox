--!strict
--[[
	Left click = M1 (GDD personagem-e-controles). Holding the button keeps hitting every
	`m1Cooldown`. Sends only an intention to the server: aim direction, origin and the
	server time of the press (ADR-0001). Also draws the hit area for a moment, as the
	pillar "every attack shows its area" asks (provisional look until Efeitos).
]]

local Aim =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Input"):WaitForChild("Aim"))

export type Deps = {
	player: Player,
	mouse: Mouse,
	input: UserInputService,
	run: RunService,
	camera: () -> Camera?,
	fire: (aimDir: Vector3, origin: Vector3, pressTime: number) -> (),
	now: () -> number,
	config: { aimMinDist: number, m1Cooldown: number },
	--- The box of the M1 area to draw (nil: draw nothing).
	areaBox: { size: Vector3, offset: number }?,
}

export type M1Input = {
	start: (self: M1Input) -> (),
}

type Internal = M1Input & { deps: Deps, holding: boolean, nextAt: number }

local M1Input = {}
M1Input.__index = M1Input

function M1Input.new(deps: Deps): M1Input
	return setmetatable({ deps = deps, holding = false, nextAt = 0 }, M1Input) :: any
end

local function flash(deps: Deps, root: BasePart, aimDir: Vector3)
	local box = deps.areaBox
	if box == nil then
		return
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromHex("#22E3D0")
	part.Transparency = 0.65
	part.Size = box.size
	part.CFrame = CFrame.lookAt(root.Position + aimDir * box.offset, root.Position + aimDir * (box.offset + 1))
	part.Parent = workspace
	game:GetService("Debris"):AddItem(part, 0.12)
end

local function strike(self: Internal)
	local deps = self.deps
	local character = deps.player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = deps.camera()
	if root == nil or not root:IsA("BasePart") or camera == nil then
		return
	end
	local aimDir = Aim.direction(
		deps.mouse.Hit.Position,
		root.Position,
		camera.CFrame.LookVector,
		root.CFrame.LookVector,
		deps.config
	)
	deps.fire(aimDir, root.Position, deps.now())
	flash(deps, root, aimDir)
end

--- Starts listening to the mouse.
function M1Input.start(self: Internal)
	local deps = self.deps
	deps.input.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			self.holding = true
		end
	end)
	deps.input.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			self.holding = false
		end
	end)
	deps.run.RenderStepped:Connect(function()
		if self.holding and deps.now() >= self.nextAt then
			self.nextAt = deps.now() + deps.config.m1Cooldown
			strike(self)
		end
	end)
end

return M1Input
