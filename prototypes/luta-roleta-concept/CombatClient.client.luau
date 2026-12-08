-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again?
-- Date: 2026-12-08
--
-- Paste into a LocalScript named "CombatClient" inside StarterPlayer > StarterPlayerScripts.
-- Throwaway code: hardcoded values, no architecture. Never import from production.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("ProtoCombat")

local M1_COOLDOWN = 0.3
local ABILITY_COOLDOWN = 6
local DODGE_COOLDOWN = 1.2
local RARITY_NAMES = { "Comum", "Raro", "Épico", "Lendário", "Insano" }
local RARITY_COLORS = {
	Comum = Color3.fromRGB(200, 200, 200),
	Raro = Color3.fromRGB(80, 150, 255),
	["Épico"] = Color3.fromRGB(170, 80, 255),
	["Lendário"] = Color3.fromRGB(255, 200, 40),
	Insano = Color3.fromRGB(255, 40, 60),
}
local POWERS = { "Espírito Guardião", "Broca Espiral" }

local myPower = nil
local lastM1 = 0
local abilityReadyAt = 0
local dodgeReadyAt = 0
local rolling = false
local shake = 0

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "ProtoHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(name, pos, size, anchor, textSize)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = pos
	l.Size = size
	l.AnchorPoint = anchor or Vector2.new(0, 0)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.3
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize or 18
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = ""
	l.Parent = gui
	return l
end

local powerLabel = label("Power", UDim2.new(0, 20, 0, 60), UDim2.new(0, 500, 0, 30), nil, 24)
local fragLabel = label("Fragments", UDim2.new(0, 20, 0, 92), UDim2.new(0, 500, 0, 24), nil, 20)
local cdLabel = label("Cooldowns", UDim2.new(0, 20, 0, 120), UDim2.new(0, 500, 0, 24), nil, 18)
local helpLabel = label(
	"Help",
	UDim2.new(0.5, 0, 1, -20),
	UDim2.new(1, 0, 0, 24),
	Vector2.new(0.5, 1),
	18
)
helpLabel.TextXAlignment = Enum.TextXAlignment.Center
helpLabel.Text = "Clique: combo (4 golpes)   E: habilidade   Q: esquiva   R: rolar poder (gasta 1 Fragmento)"

local oddsLabel = label("Odds", UDim2.new(1, -20, 0, 60), UDim2.new(0, 420, 0, 150), Vector2.new(1, 0), 16)
oddsLabel.TextXAlignment = Enum.TextXAlignment.Right
oddsLabel.TextYAlignment = Enum.TextYAlignment.Top
oddsLabel.Text = "Chances da roleta\nComum 50%\nRaro 28%\nÉpico 14%\nLendário 6%\nInsano 2%\nPoder: 50% cada"

local rollLabel = label("Roll", UDim2.new(0.5, 0, 0.35, 0), UDim2.new(1, 0, 0, 60), Vector2.new(0.5, 0.5), 44)
rollLabel.TextXAlignment = Enum.TextXAlignment.Center
local rollSub = label("RollSub", UDim2.new(0.5, 0, 0.35, 50), UDim2.new(1, 0, 0, 40), Vector2.new(0.5, 0.5), 30)
rollSub.TextXAlignment = Enum.TextXAlignment.Center

local toastLabel = label("Toast", UDim2.new(0.5, 0, 0.62, 0), UDim2.new(1, 0, 0, 30), Vector2.new(0.5, 0.5), 24)
toastLabel.TextXAlignment = Enum.TextXAlignment.Center

local flash = Instance.new("Frame")
flash.Size = UDim2.new(1, 0, 1, 0)
flash.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = gui

local toastToken = 0
local function toast(text, color)
	toastToken += 1
	local my = toastToken
	toastLabel.Text = text
	toastLabel.TextColor3 = color or Color3.new(1, 1, 1)
	task.delay(1.8, function()
		if toastToken == my then
			toastLabel.Text = ""
		end
	end)
end

local function setPowerText(power, rarity, color)
	if power then
		powerLabel.Text = ("Poder: %s [%s]"):format(power, rarity)
		powerLabel.TextColor3 = color or Color3.new(1, 1, 1)
	else
		powerLabel.Text = "Poder: nenhum (aperte R pra rolar)"
		powerLabel.TextColor3 = Color3.new(1, 1, 1)
	end
end
setPowerText(nil)

---------------------------------------------------------------------------
-- Feedback helpers
---------------------------------------------------------------------------
local function playSound(id, volume)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.5
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 2)
end

local function damageNumber(position, amount, heavy, color)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Position = position + Vector3.new(math.random() * 2 - 1, 2.5, math.random() * 2 - 1)
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 120, 0, 50)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = tostring(amount)
	t.TextColor3 = color or (heavy and Color3.fromRGB(255, 200, 40) or Color3.new(1, 1, 1))
	t.TextStrokeTransparency = 0
	t.Parent = bb
	if heavy then
		bb.Size = UDim2.new(0, 170, 0, 70)
	end

	TweenService:Create(anchor, TweenInfo.new(0.7), { Position = anchor.Position + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)
end

local function fovPunch(amount)
	local base = 70
	camera.FieldOfView = base + amount
	TweenService:Create(camera, TweenInfo.new(0.15), { FieldOfView = base }):Play()
end

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
end

local function slashVisual(root, combo)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = combo == 4 and Color3.fromRGB(255, 200, 40) or Color3.new(1, 1, 1)
	part.Size = combo == 4 and Vector3.new(6, 0.3, 2) or Vector3.new(4, 0.2, 1.2)
	local tilt = (combo % 2 == 0) and 35 or -35
	part.CFrame = root.CFrame * CFrame.new(0, 0.5, -3) * CFrame.Angles(0, 0, math.rad(tilt))
	part.Transparency = 0.2
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(0.15), { Transparency = 1 }):Play()
	Debris:AddItem(part, 0.2)
end

local mouse = player:GetMouse()

-- Flat direction from the character to where the mouse points in the world.
local function aimDirection()
	local root = getRoot()
	if not root then
		return nil
	end
	local target = mouse.Hit.Position
	local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	if flat.Magnitude < 0.5 then
		local look = camera.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end
	return flat.Unit
end

-- Turn the body toward the aim (used when the body itself attacks, not the spirit).
local function faceAim(dir)
	local root = getRoot()
	if root and dir then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	end
end

local function dash(direction, speed, duration)
	local root = getRoot()
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VectorVelocity = direction * speed
	lv.Parent = root
	Debris:AddItem(lv, duration)
	Debris:AddItem(att, duration)
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local now = os.clock()
	local root, hum = getRoot()
	if not root or not hum or hum.Health <= 0 then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if now - lastM1 < M1_COOLDOWN then
			return
		end
		lastM1 = now
		local dir = aimDirection()
		if myPower ~= "Espírito Guardião" then
			faceAim(dir) -- with the spirit, the spirit turns to strike; the body stays free
		end
		remote:FireServer("M1", dir)
	elseif input.KeyCode == Enum.KeyCode.E then
		if not myPower then
			toast("Aperte R pra rolar um poder primeiro!")
			return
		end
		if now < abilityReadyAt then
			return
		end
		abilityReadyAt = now + ABILITY_COOLDOWN
		local dir = aimDirection()
		if myPower == "Broca Espiral" then
			faceAim(dir)
		end
		remote:FireServer("Ability", dir)
		if myPower == "Broca Espiral" and dir then
			dash(dir, 70, 0.4)
			playSound("rbxasset://sounds/swordlunge.wav", 0.7)
		end
		fovPunch(6)
	elseif input.KeyCode == Enum.KeyCode.Q then
		if now < dodgeReadyAt then
			return
		end
		dodgeReadyAt = now + DODGE_COOLDOWN
		remote:FireServer("Dodge")
		local dir = hum.MoveDirection
		if dir.Magnitude < 0.1 then
			dir = -root.CFrame.LookVector -- no input: hop backwards
		end
		dash(Vector3.new(dir.X, 0, dir.Z).Unit, 60, 0.22)
		-- Short ghost trail so the dodge reads clearly
		local char = player.Character
		if char then
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") and d.Transparency < 1 then
					local ghost = Instance.new("Part")
					ghost.Anchored = true
					ghost.CanCollide = false
					ghost.CanQuery = false
					ghost.CanTouch = false
					ghost.Size = d.Size
					ghost.CFrame = d.CFrame
					ghost.Material = Enum.Material.Neon
					ghost.Color = Color3.fromRGB(120, 200, 255)
					ghost.Transparency = 0.6
					ghost.Parent = workspace
					TweenService:Create(ghost, TweenInfo.new(0.3), { Transparency = 1 }):Play()
					Debris:AddItem(ghost, 0.35)
				end
			end
		end
	elseif input.KeyCode == Enum.KeyCode.R then
		if rolling then
			return
		end
		remote:FireServer("Roll")
	end
end)

---------------------------------------------------------------------------
-- Server events
---------------------------------------------------------------------------
local function playRollAnimation(power, rarity, color)
	rolling = true
	local steps = 18
	for i = 1, steps do
		local r = RARITY_NAMES[math.random(1, #RARITY_NAMES)]
		rollLabel.Text = r
		rollLabel.TextColor3 = RARITY_COLORS[r]
		rollSub.Text = POWERS[math.random(1, #POWERS)]
		rollSub.TextColor3 = Color3.new(1, 1, 1)
		playSound("rbxasset://sounds/electronicpingshort.wav", 0.25)
		task.wait(0.03 + (i / steps) ^ 2 * 0.18) -- slows down near the end
	end
	rollLabel.Text = rarity .. "!"
	rollLabel.TextColor3 = color
	rollSub.Text = power
	rollSub.TextColor3 = color
	rollLabel.TextSize = 70
	TweenService:Create(rollLabel, TweenInfo.new(0.3, Enum.EasingStyle.Back), { TextSize = 48 }):Play()
	if rarity == "Lendário" or rarity == "Insano" then
		shake = 1.5
		fovPunch(12)
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.5
		TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end
	myPower = power
	setPowerText(power, rarity, color)
	task.wait(2)
	rollLabel.Text = ""
	rollSub.Text = ""
	rolling = false
end

remote.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "State" then
		if not rolling then -- during the roll animation, don't spoil the result
			myPower = a.power
			if a.power then
				setPowerText(a.power, a.rarity, a.color)
			else
				setPowerText(nil)
			end
		end
		fragLabel.Text = ("Fragmentos de Flecha: %d"):format(a.fragments)
		ABILITY_COOLDOWN = a.abilityCooldown or ABILITY_COOLDOWN
		DODGE_COOLDOWN = a.dodgeCooldown or DODGE_COOLDOWN
	elseif kind == "Rolled" then
		rolling = true
		task.spawn(playRollAnimation, a.power, a.rarity, a.color)
	elseif kind == "Hit" then
		-- a = position, b = damage, c = attacker userId (0 = enemy), d = heavy
		local mine = c == player.UserId
		local color = nil
		if c == 0 then
			color = Color3.fromRGB(255, 70, 70)
		end
		damageNumber(a, b, d, color)
		if mine then
			shake = math.max(shake, d and 0.9 or 0.3)
			if d then
				fovPunch(5)
			end
			playSound("rbxasset://sounds/swordslash.wav", d and 0.8 or 0.4)
		end
	elseif kind == "Swing" then
		local p = Players:GetPlayerByUserId(a)
		local char = p and p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			slashVisual(root, b)
		end
	elseif kind == "Hurt" then
		shake = math.max(shake, 1.0)
		flash.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
		flash.BackgroundTransparency = 0.6
		TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	elseif kind == "Dodged" then
		damageNumber(a, "ESQUIVOU!", false, Color3.fromRGB(120, 200, 255))
	elseif kind == "Toast" then
		toast(a)
	end
end)

---------------------------------------------------------------------------
-- Per-frame: camera shake and cooldown text
---------------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	local _, hum = getRoot()
	if hum then
		if shake > 0.02 then
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake = shake * math.exp(-dt * 14)
		else
			shake = 0
			hum.CameraOffset = Vector3.zero
		end
	end
	local now = os.clock()
	local e = abilityReadyAt - now
	local q = dodgeReadyAt - now
	cdLabel.Text = ("E: %s     Q: %s"):format(
		e > 0 and ("%.1fs"):format(e) or "pronto",
		q > 0 and ("%.1fs"):format(q) or "pronto"
	)
end)

remote:FireServer("Hello")
