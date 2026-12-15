--!strict
--[[
	Builds the real body of an enemy (story inimigos-e-ia/007): a placeholder
	Humanoid model until the art exists. ADR-0005/0007: the unused Humanoid states
	are off (and Dead too: HP is in `Health`), the server owns the physics
	(`SetNetworkOwner(nil)` after the part is unanchored) and a sleeping enemy is
	anchored. Only `Main.server` calls this; it is checked in Studio, not in specs.
]]

local EnemyHandle = require(script.Parent:WaitForChild("EnemyHandle"))
local EnemyTypes = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("EnemyTypes")
)

export type Bundle = {
	body: EnemyHandle.Body,
	model: Instance?,
	destroy: () -> (),
}

local ROOT_SIZE = Vector3.new(3, 5, 2)

-- Placeholder colors (art bible: red is only for danger, so no red enemies).
local COLORS: { [string]: Color3 } = {
	capanga = Color3.fromRGB(120, 100, 150),
	arremessador = Color3.fromRGB(90, 130, 160),
	brutamontes = Color3.fromRGB(80, 80, 95),
}

local DISABLED_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Dead,
}

local EnemyBodies = {}

local function container(): Instance
	local folder = workspace:FindFirstChild("Enemies")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "Enemies"
		folder.Parent = workspace
	end
	return folder
end

--- Creates the model at `position` (ground level), asleep (anchored).
function EnemyBodies.create(position: Vector3, id: number, enemyType: EnemyTypes.EnemyType): Bundle
	local model = Instance.new("Model")
	model.Name = `Enemy_{enemyType.id}_{-id}`

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = ROOT_SIZE
	root.Color = COLORS[enemyType.id] or Color3.fromRGB(110, 110, 110)
	root.Material = Enum.Material.SmoothPlastic
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Anchored = true
	root.CFrame = CFrame.new(position + Vector3.new(0, ROOT_SIZE.Y / 2 + 0.1, 0))
	root.Parent = model

	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 0
	humanoid.RequiresNeck = false
	humanoid.WalkSpeed = enemyType.speed
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.MaxHealth = enemyType.hp
	humanoid.Health = enemyType.hp
	for _, state in DISABLED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	humanoid.Parent = model

	model.PrimaryPart = root
	model:SetAttribute("EnemyType", enemyType.id)
	model:SetAttribute("EnemyId", id)
	model.Parent = container()

	local body: EnemyHandle.Body = {
		position = function(_self)
			return root.Position
		end,
		cframe = function(_self)
			return root.CFrame
		end,
		size = function(_self)
			return root.Size
		end,
		moveTo = function(_self, target: Vector3)
			humanoid:MoveTo(target)
		end,
		stop = function(_self)
			humanoid:MoveTo(root.Position)
		end,
		face = function(_self, direction: Vector3)
			local flat = Vector3.new(direction.X, 0, direction.Z)
			if flat.Magnitude > 1e-4 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			end
		end,
		push = function(_self, direction: Vector3, horizontal: number, up: number)
			if not root.Anchored then
				root.AssemblyLinearVelocity = direction * horizontal + Vector3.new(0, up, 0)
			end
		end,
		setSpeedFactor = function(_self, factor: number)
			humanoid.WalkSpeed = enemyType.speed * factor
			if factor <= 0 and not root.Anchored then
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end,
		setAwake = function(_self, awake: boolean)
			if awake then
				root.Anchored = false
				-- The server keeps the physics; an engine hand-off to a client would let it cheat.
				pcall(function()
					root:SetNetworkOwner(nil)
				end)
			else
				root.Anchored = true
			end
		end,
	}

	return {
		body = body,
		model = model,
		destroy = function()
			model:Destroy()
		end,
	}
end

return EnemyBodies
