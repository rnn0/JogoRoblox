--!strict
--[[
	Q / E / R = the abilities of the power in hand (GDD habilidades-qer, story 001 and 003).
	Sends only the intention (slot, aim, origin, server time of the press); the server decides
	cooldown, damage and who is hit. The client keeps its own cooldown to answer at once, draws
	the hit area for the windup, and shows a small bar with the three keys and their recharge.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Aim = require(Shared:WaitForChild("Input"):WaitForChild("Aim"))
local AbilityArea = require(Shared:WaitForChild("Input"):WaitForChild("AbilityArea"))
local ProjectileFan = require(Shared:WaitForChild("Input"):WaitForChild("ProjectileFan"))
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))

export type Deps = {
	player: Player,
	mouse: Mouse,
	input: UserInputService,
	run: RunService,
	camera: () -> Camera?,
	fire: (slot: string, aimDir: Vector3, origin: Vector3, pressTime: number) -> (),
	now: () -> number,
	config: { aimMinDist: number },
	--- The power in hand (nil: none) and the colour of its style.
	power: () -> CatalogTypes.Power?,
	color: (power: CatalogTypes.Power) -> Color3,
	lineHeight: number,
	minAreaTime: number,
	--- Seconds a defense (counter, shield) lasts, by `<powerId>.<key>`; they get a glow instead of an area.
	defenseTime: (id: string) -> number?,
	--- Dash of an ability (speed studs/s, seconds), by `<powerId>.<key>`.
	dashOf: (id: string) -> { speed: number, duration: number }?,
	--- ActionGate says an ability may start.
	canUse: () -> boolean,
	onResult: (handler: (kind: string, payload: any) -> ()) -> (),
}

export type AbilityInput = {
	start: (self: AbilityInput) -> (),
	--- Server time the windup in preparation ends; nil when none.
	windupEndsAt: (self: AbilityInput) -> number?,
}

type Internal = AbilityInput & {
	deps: Deps,
	nextAt: { [string]: number },
	preparingUntil: number,
	labels: { [string]: TextLabel },
}

local KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Q] = "Q",
	[Enum.KeyCode.E] = "E",
	[Enum.KeyCode.R] = "R",
}
local ORDER = { "Q", "E", "R" }

local AbilityInput = {}
AbilityInput.__index = AbilityInput

function AbilityInput.new(deps: Deps): AbilityInput
	return setmetatable({ deps = deps, nextAt = {}, preparingUntil = 0, labels = {} }, AbilityInput) :: any
end

function AbilityInput.windupEndsAt(self: Internal): number?
	if self.deps.now() < self.preparingUntil then
		return self.preparingUntil
	end
	return nil
end

local function draw(
	deps: Deps,
	power: CatalogTypes.Power,
	shape: CatalogTypes.Shape,
	root: BasePart,
	aimDir: Vector3,
	time: number
)
	local area = AbilityArea.of(shape, root.Position, aimDir, deps.lineHeight)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = deps.color(power)
	part.Transparency = 0.65
	part.Size = area.size
	if area.round then
		part.Shape = Enum.PartType.Ball
		part.Position = area.center
	else
		part.CFrame = CFrame.lookAt(area.center, area.center + area.forward)
	end
	part.Parent = workspace
	game:GetService("Debris"):AddItem(part, time)
end

-- Draws the blades flying (the server does the real hit test).
local function flyProjectiles(
	deps: Deps,
	power: CatalogTypes.Power,
	ability: CatalogTypes.Ability,
	root: BasePart,
	aimDir: Vector3
)
	local projectile = ability.projectile
	local shape = ability.shape
	if projectile == nil or shape == nil or shape.kind ~= "linha" then
		return
	end
	local range = shape.length
	local time = range / projectile.speed
	for _, dir in ProjectileFan.directions(aimDir, projectile.count, projectile.spreadDeg) do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.Neon
		part.Color = deps.color(power)
		part.Size = Vector3.new(0.7, 0.7, 2.5)
		local start = root.Position
		part.CFrame = CFrame.lookAt(start, start + dir)
		part.Parent = workspace
		game:GetService("TweenService")
			:Create(
				part,
				TweenInfo.new(time, Enum.EasingStyle.Linear),
				{ CFrame = CFrame.lookAt(start + dir * range, start + dir * (range + 1)) }
			)
			:Play()
		game:GetService("Debris"):AddItem(part, time)
	end
end

-- The dash: a short push of the character along the aim, like the dodge.
local function dash(root: BasePart, aimDir: Vector3, speed: number, duration: number)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	velocity.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	velocity.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	velocity.PlaneVelocity = Vector2.new(aimDir.X * speed, aimDir.Z * speed)
	velocity.MaxForce = 100000 -- finite on purpose (control manifest)
	velocity.Parent = root
	game:GetService("Debris"):AddItem(velocity, duration)
	game:GetService("Debris"):AddItem(attachment, duration)
end

local function press(self: Internal, slot: string)
	local deps = self.deps
	local power = deps.power()
	local character = deps.player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = deps.camera()
	if power == nil or root == nil or not root:IsA("BasePart") or camera == nil or not deps.canUse() then
		return
	end
	local ability = nil
	for _, candidate in power.abilities do
		if candidate.key == slot then
			ability = candidate
		end
	end
	local now = deps.now()
	local cooldownKey = `{power.id}.{slot}`
	if ability == nil or now < (self.nextAt[cooldownKey] or 0) then
		return
	end
	self.nextAt[cooldownKey] = now + ability.cooldown
	local aimDir = Aim.direction(
		deps.mouse.Hit.Position,
		root.Position,
		camera.CFrame.LookVector,
		root.CFrame.LookVector,
		deps.config
	)
	deps.fire(slot, aimDir, root.Position, now)
	local windup = ability.windup
	self.preparingUntil = now + windup
	if ability.shape ~= nil then
		draw(deps, power, ability.shape, root, aimDir, math.max(windup, deps.minAreaTime) + 0.1)
	end
	local dashSpec = deps.dashOf(cooldownKey)
	if ability.projectile ~= nil or dashSpec ~= nil then
		task.delay(windup, function()
			if root.Parent == nil then
				return
			end
			flyProjectiles(deps, power, ability, root, aimDir)
			if dashSpec ~= nil then
				dash(root, aimDir, dashSpec.speed, dashSpec.duration)
			end
		end)
	end
	local defenseTime = deps.defenseTime(cooldownKey)
	if defenseTime ~= nil and character ~= nil then
		local glow = Instance.new("Highlight")
		glow.FillColor = deps.color(power)
		glow.FillTransparency = 0.6
		glow.OutlineColor = deps.color(power)
		glow.Parent = character
		game:GetService("Debris"):AddItem(glow, defenseTime)
	end
end

local function buildBar(self: Internal)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AbilityBar"
	gui.ResetOnSpawn = false
	for index, slot in ORDER do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromOffset(150, 44)
		label.Position = UDim2.new(0.5, (index - 2) * 156 - 75, 1, -64)
		label.BackgroundColor3 = Color3.fromRGB(25, 28, 40)
		label.BackgroundTransparency = 0.25
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.Text = slot
		label.Parent = gui
		self.labels[slot] = label
	end
	gui.Parent = self.deps.player:WaitForChild("PlayerGui")
end

local function refreshBar(self: Internal)
	local deps = self.deps
	local power = deps.power()
	local now = deps.now()
	for _, slot in ORDER do
		local label = self.labels[slot]
		local name = ""
		local remaining = 0
		if power ~= nil then
			for _, ability in power.abilities do
				if ability.key == slot then
					name = ability.displayName
					remaining = (self.nextAt[`{power.id}.{slot}`] or 0) - now
				end
			end
		end
		label.Text = if remaining > 0 then `{slot} {name} {string.format("%.1f", remaining)}s` else `{slot} {name}`
		label.TextTransparency = if remaining > 0 then 0.5 else 0
	end
end

function AbilityInput.start(self: Internal)
	local deps = self.deps
	buildBar(self)
	deps.input.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local slot = KEYS[input.KeyCode]
		if slot ~= nil and not processed then
			press(self, slot)
		end
	end)
	deps.onResult(function(kind: string, payload: any)
		-- The server refused: its word on the cooldown wins over the guess made here.
		if kind == "Denied" and payload.action == "Ability" and type(payload.cooldownEndsAt) == "number" then
			local power = deps.power()
			local slot = payload.slot
			if power ~= nil and type(slot) == "string" then
				self.nextAt[`{power.id}.{slot}`] = payload.cooldownEndsAt
			end
		end
	end)
	deps.run.RenderStepped:Connect(function()
		refreshBar(self)
	end)
end

return AbilityInput
