--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
--
-- Click = M1 toward the mouse. Shift = dodge. C = compensation on/off (whole server). L = reset counters.
-- The panel compares what your screen showed with what the server decided, with and without compensation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local Shared = ReplicatedStorage:WaitForChild("LagTestShared")
local Config = require(Shared:WaitForChild("Config"))
local HitShapes = require(Shared:WaitForChild("HitShapes"))
local remotes = ReplicatedStorage:WaitForChild("LagTestRemotes")
local CombatRemote = remotes:WaitForChild("Combat") :: RemoteEvent
local PingRemote = remotes:WaitForChild("Ping") :: RemoteEvent
local ResultRemote = remotes:WaitForChild("Result") :: RemoteEvent

local enemy = workspace:WaitForChild("Alvo") :: Model
local enemyRoot = enemy:WaitForChild("HumanoidRootPart") :: BasePart

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Echo pings straight back.
PingRemote.OnClientEvent:Connect(function(id: number)
	PingRemote:FireServer(id)
end)

---------------------------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "TesteLag"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("TextLabel")
panel.Size = UDim2.fromOffset(470, 250)
panel.Position = UDim2.fromOffset(12, 60)
panel.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
panel.BackgroundTransparency = 0.25
panel.TextColor3 = Color3.new(1, 1, 1)
panel.Font = Enum.Font.Code
panel.TextSize = 14
panel.TextXAlignment = Enum.TextXAlignment.Left
panel.TextYAlignment = Enum.TextYAlignment.Top
panel.TextWrapped = true
panel.Parent = gui
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingTop = UDim.new(0, 6)
padding.Parent = panel

local banner = Instance.new("TextLabel")
banner.Size = UDim2.fromOffset(300, 50)
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 80)
banner.BackgroundTransparency = 1
banner.Font = Enum.Font.GothamBlack
banner.TextSize = 34
banner.TextStrokeTransparency = 0.3
banner.Text = ""
banner.Parent = gui

local stats = {
	m1Saw = 0,
	m1SawComp = 0,
	m1SawPlain = 0,
	m1NotSawComp = 0,
	m1Total = 0,
	strikesInArea = 0,
	screenDodged = 0,
	screenDodgedComp = 0,
	screenDodgedPlain = 0,
	perfect = 0,
}
local log: { string } = {}

local function pushLog(line: string)
	table.insert(log, 1, line)
	if #log > 6 then
		table.remove(log)
	end
end

local function pct(a: number, b: number): string
	if b == 0 then
		return "-"
	end
	return string.format("%d/%d (%d%%)", a, b, math.floor(a / b * 100 + 0.5))
end

local function redraw()
	local comp = workspace:GetAttribute("CompensationOn") == true
	local rtt = player:GetAttribute("RttMs")
	local lines = {
		string.format("Compensação: %s   (C troca, L zera)", if comp then "LIGADA" else "DESLIGADA"),
		string.format("Ping medido pelo servidor: %s ms", if rtt then tostring(rtt) else "..."),
		string.format("Testes de unidade: %s", tostring(workspace:GetAttribute("UnitTests") or "...")),
		"",
		string.format("Golpes que pegaram na sua tela: %d", stats.m1Saw),
		string.format("  registrados COM compensação: %s", pct(stats.m1SawComp, stats.m1Saw)),
		string.format("  registrados SEM compensação: %s", pct(stats.m1SawPlain, stats.m1Saw)),
		string.format("  acertos que NÃO pegaram na tela (com): %d de %d golpes", stats.m1NotSawComp, stats.m1Total),
		string.format("Esquivas a tempo na sua tela: %d", stats.screenDodged),
		string.format("  salvas COM compensação: %s", pct(stats.screenDodgedComp, stats.screenDodged)),
		string.format("  salvas SEM compensação: %s", pct(stats.screenDodgedPlain, stats.screenDodged)),
		string.format("  perfeitas (com): %d", stats.perfect),
		"",
	}
	for _, line in log do
		table.insert(lines, line)
	end
	panel.Text = table.concat(lines, "\n")
end

local bannerToken = 0
local function showBanner(text: string, color: Color3)
	bannerToken += 1
	local mine = bannerToken
	banner.Text = text
	banner.TextColor3 = color
	task.delay(0.7, function()
		if bannerToken == mine then
			banner.Text = ""
		end
	end)
end

workspace:GetAttributeChangedSignal("CompensationOn"):Connect(redraw)
workspace:GetAttributeChangedSignal("UnitTests"):Connect(redraw)
player:GetAttributeChangedSignal("RttMs"):Connect(redraw)

---------------------------------------------------------------------------------------------
-- Results from the server
---------------------------------------------------------------------------------------------
ResultRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "M1" then
		stats.m1Total += 1
		if data.clientSaw then
			stats.m1Saw += 1
			if data.withComp then
				stats.m1SawComp += 1
			end
			if data.withoutComp then
				stats.m1SawPlain += 1
			end
		elseif data.withComp then
			stats.m1NotSawComp += 1
		end
		if data.applied then
			showBanner("ACERTO", Color3.fromRGB(80, 255, 120))
		elseif data.clientSaw then
			showBanner("ERROU (na tela pegou)", Color3.fromRGB(255, 200, 80))
		end
		pushLog(string.format(
			"M1: tela=%s com=%s sem=%s pos=%s volta=%dms",
			if data.clientSaw then "sim" else "não",
			if data.withComp then "sim" else "não",
			if data.withoutComp then "sim" else "não",
			tostring(data.decidedBy),
			data.rewindMs
		))
	elseif kind == "Strike" then
		if data.inArea then
			stats.strikesInArea += 1
		end
		if data.screenDodged then
			stats.screenDodged += 1
			if not data.hurtComp then
				stats.screenDodgedComp += 1
			end
			if not data.hurtPlain then
				stats.screenDodgedPlain += 1
			end
		end
		if data.perfect then
			stats.perfect += 1
		end
		if data.hurt then
			showBanner("LEVOU", Color3.fromRGB(255, 70, 70))
		elseif data.perfect and workspace:GetAttribute("CompensationOn") == true then
			showBanner("PERFEITO!", Color3.fromRGB(34, 227, 208))
		elseif data.inArea then
			showBanner("ESQUIVOU", Color3.fromRGB(200, 200, 255))
		end
		pushLog(string.format(
			"Inimigo: tela=%s (%s) com=%s sem=%s espera=%dms",
			if data.screenDodged then "esquivou" else "não",
			if data.screenMarginMs then string.format("margem %dms", data.screenMarginMs) else "sem esquiva",
			if data.hurtComp then "levou" else "salvo",
			if data.hurtPlain then "levou" else "salvo",
			data.graceMs
		))
	end
	redraw()
end)

---------------------------------------------------------------------------------------------
-- Enemy telegraph (attributes + synced clock, ADR-0001)
---------------------------------------------------------------------------------------------
local ring = Instance.new("Part")
ring.Name = "AvisoBorda"
ring.Shape = Enum.PartType.Cylinder
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.Material = Enum.Material.Neon
ring.Color = Color3.fromRGB(255, 42, 42)
ring.Transparency = 1
ring.Parent = workspace

local fill = ring:Clone()
fill.Name = "AvisoEnchendo"
fill.Parent = workspace

local telegraphActive = false

local function readTelegraph()
	local endsAt = enemy:GetAttribute("TelegraphEndsAt")
	if typeof(endsAt) == "number" and endsAt > now() then
		telegraphActive = true
	end
end
enemy:GetAttributeChangedSignal("TelegraphEndsAt"):Connect(readTelegraph)
readTelegraph()

RunService.RenderStepped:Connect(function()
	if not telegraphActive then
		return
	end
	local endsAt = enemy:GetAttribute("TelegraphEndsAt") :: number
	local startsAt = enemy:GetAttribute("TelegraphStartsAt") :: number
	local cf = enemy:GetAttribute("TelegraphCFrame") :: CFrame
	local size = enemy:GetAttribute("TelegraphSize") :: Vector3
	local t = now()
	if t > endsAt + 0.15 then
		telegraphActive = false
		ring.Transparency = 1
		fill.Transparency = 1
		return
	end
	local progress = math.clamp((t - startsAt) / math.max(endsAt - startsAt, 0.01), 0, 1)
	-- Cylinders point along X: lay them flat.
	local flat = CFrame.new(cf.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.CFrame = flat
	ring.Size = Vector3.new(0.15, size.X, size.Z)
	ring.Transparency = 0.75
	fill.CFrame = flat + Vector3.new(0, 0.05, 0)
	fill.Size = Vector3.new(0.15, size.X * progress, size.Z * progress)
	fill.Transparency = if progress >= 1 then 0.1 else 0.45
end)

---------------------------------------------------------------------------------------------
-- Input: M1 and dodge
---------------------------------------------------------------------------------------------
local lastM1 = -math.huge
local lastDodge = -math.huge

local function myRoot(): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flashBox(cf: CFrame, size: Vector3)
	local box = Instance.new("Part")
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.Material = Enum.Material.Neon
	box.Color = Color3.fromRGB(34, 227, 208)
	box.Transparency = 0.6
	box.CFrame = cf
	box.Size = size
	box.Parent = workspace
	task.delay(0.15, function()
		box:Destroy()
	end)
end

local function doM1()
	local t = now()
	if t - lastM1 < Config.m1Cooldown then
		return
	end
	local root = myRoot()
	if not root then
		return
	end
	lastM1 = t
	local toMouse = mouse.Hit.Position - root.Position
	local aim = Vector3.new(toMouse.X, 0, toMouse.Z)
	if aim.Magnitude < 1 then
		aim = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	aim = aim.Unit
	local cf, size = HitShapes.m1Box(root.Position, aim, Config.m1Reach, Config.m1Width, Config.m1Height)
	-- What this screen sees right now, with no tolerance.
	local clientSaw = HitShapes.boxOverlapsBox(cf, size, enemyRoot.CFrame, Config.enemyHitbox, 0)
	flashBox(cf, size)
	CombatRemote:FireServer("M1", aim, root.Position, t, clientSaw)
end

local function doDodge()
	local t = now()
	if t - lastDodge < Config.dodgeCooldown then
		return
	end
	local root = myRoot()
	local character = player.Character
	if not root or not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	lastDodge = t
	CombatRemote:FireServer("Dodge", t)
	local dir = humanoid.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = -root.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local started = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - started > Config.dodgeDuration then
			conn:Disconnect()
			return
		end
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(dir.X * Config.dodgeSpeed, v.Y, dir.Z * Config.dodgeSpeed)
	end)
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		doM1()
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		doDodge()
	elseif input.KeyCode == Enum.KeyCode.C then
		CombatRemote:FireServer("Toggle")
	elseif input.KeyCode == Enum.KeyCode.L then
		for key in stats do
			stats[key] = 0
		end
		table.clear(log)
		redraw()
	end
end)

-- Buttons for the phone (no Shift or C key there).
local function button(text: string, position: UDim2, onClick: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(130, 56)
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = position
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	b.BackgroundTransparency = 0.2
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.Text = text
	b.Parent = gui
	b.Activated:Connect(onClick)
end
button("ESQUIVA", UDim2.new(1, -150, 1, -150), doDodge)
button("Compensação", UDim2.new(1, -150, 1, -215), function()
	CombatRemote:FireServer("Toggle")
end)

redraw()
