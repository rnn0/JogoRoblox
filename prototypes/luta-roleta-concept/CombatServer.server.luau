-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again?
-- Date: 2026-12-08
--
-- Paste into a Script named "CombatServer" inside ServerScriptService (Baseplate template).
-- Throwaway code: hardcoded values, no architecture. Never import from production.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local remote = Instance.new("RemoteEvent")
remote.Name = "ProtoCombat"
remote.Parent = ReplicatedStorage

local enemiesFolder = Instance.new("Folder")
enemiesFolder.Name = "ProtoEnemies"
enemiesFolder.Parent = workspace

-- Tuning (prototype: edit freely)
local T = {
	m1Cooldown = 0.3,
	comboReset = 1.0,
	m1Damage = 8,
	m1FinisherDamage = 16,
	m1Range = 4,
	m1Size = Vector3.new(6, 6, 6),

	abilityCooldown = 6,
	dodgeCooldown = 1.2,
	dodgeIFrames = 0.4,

	enemyCount = 4,
	enemyHealth = 120,
	enemyDamage = 12,
	enemyWindup = 0.6,
	enemyAttackCooldown = 2.2,
	enemyRange = 6,
	enemyAggroRange = 60,
	enemyRespawn = 4,
	enemyWalkSpeed = 12,

	startFragments = 3,
	fragmentDropChance = 0.4,
	rollCooldown = 1.5,
}

local RARITIES = {
	{ name = "Comum", chance = 50, mult = 1.0, color = Color3.fromRGB(200, 200, 200) },
	{ name = "Raro", chance = 28, mult = 1.15, color = Color3.fromRGB(80, 150, 255) },
	{ name = "Épico", chance = 14, mult = 1.3, color = Color3.fromRGB(170, 80, 255) },
	{ name = "Lendário", chance = 6, mult = 1.5, color = Color3.fromRGB(255, 200, 40) },
	{ name = "Insano", chance = 2, mult = 1.8, color = Color3.fromRGB(255, 40, 60) },
}
local POWERS = { "Espírito Guardião", "Broca Espiral" }

-- Three abilities per power, on Q / E / R. cd = cooldown in seconds.
local ABILITIES = {
	["Espírito Guardião"] = {
		Q = { name = "Rajada", cd = 6 },
		E = { name = "Soco Distante", cd = 4 },
		R = { name = "Contra-ataque", cd = 8 },
	},
	["Broca Espiral"] = {
		Q = { name = "Investida", cd = 6 },
		E = { name = "Broca Ascendente", cd = 5 },
		R = { name = "Broca Gigante", cd = 12 },
	},
}

-- Shift is the dodge, so turn off Shift Lock (it also uses Shift).
game:GetService("StarterPlayer").EnableMouseLockOption = false

local SPAWN_POINTS = {
	Vector3.new(25, 5, 25),
	Vector3.new(-25, 5, 25),
	Vector3.new(25, 5, -25),
	Vector3.new(-25, 5, -25),
}

---------------------------------------------------------------------------
-- Player state
---------------------------------------------------------------------------
local state = {}
local spirits = {} -- [player] = Guardian Spirit parts (see Powers)

local function getState(p)
	local s = state[p]
	if not s then
		s = {
			power = nil,
			rarity = nil,
			combo = 0,
			lastM1 = 0,
			lastAbility = { Q = -100, E = -100, R = -100 },
			counterUntil = 0,
			lastDodge = -100,
			invulnUntil = 0,
			fragments = T.startFragments,
			lastRoll = -100,
		}
		state[p] = s
	end
	return s
end

local function getCharacterRoot(p)
	local char = p.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return nil
	end
	return root, hum, char
end

local function sendState(p)
	local s = getState(p)
	remote:FireClient(p, "State", {
		power = s.power,
		rarity = s.rarity and s.rarity.name or nil,
		color = s.rarity and s.rarity.color or nil,
		fragments = s.fragments,
		abilities = s.power and ABILITIES[s.power] or nil,
		dodgeCooldown = T.dodgeCooldown,
	})
end

local function applyAura(p)
	local s = getState(p)
	local char = p.Character
	if not char or not s.rarity then
		return
	end
	local old = char:FindFirstChild("ProtoAura")
	if old then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "ProtoAura"
	hl.FillTransparency = 1
	hl.OutlineColor = s.rarity.color
	hl.OutlineTransparency = 0
	hl.Parent = char

	local root = char:FindFirstChild("HumanoidRootPart")
	local oldFx = root and root:FindFirstChild("ProtoAuraFx")
	if oldFx then
		oldFx:Destroy()
	end
	if root and s.rarity.mult >= 1.3 then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "ProtoAuraFx"
		pe.Color = ColorSequence.new(s.rarity.color)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(1.2, 0)
		pe.Transparency = NumberSequence.new(0.3, 1)
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Rate = s.rarity.mult >= 1.5 and 40 or 15
		pe.Speed = NumberRange.new(4, 8)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = root
	end
end

local function onPlayerAdded(p)
	getState(p)
	p.DevEnableMouseLock = false
	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyAura(p)
		sendState(p)
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayerAdded(p)
end

Players.PlayerRemoving:Connect(function(p)
	state[p] = nil
end)

---------------------------------------------------------------------------
-- Hit detection and damage
---------------------------------------------------------------------------
local function enemiesInBox(cf, size)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { enemiesFolder }
	local seen = {}
	local list = {}
	for _, part in ipairs(workspace:GetPartBoundsInBox(cf, size, params)) do
		local model = part:FindFirstAncestorOfClass("Model")
		while model and model.Parent ~= enemiesFolder do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and not seen[model] then
			seen[model] = true
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(list, model)
			end
		end
	end
	return list
end

local function enemiesInRadius(center, radius)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { enemiesFolder }
	local seen = {}
	local list = {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(center, radius, params)) do
		local model = part:FindFirstAncestorOfClass("Model")
		while model and model.Parent ~= enemiesFolder do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and not seen[model] then
			seen[model] = true
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(list, model)
			end
		end
	end
	return list
end

local onEnemyKilled -- forward declaration

local function damageEnemy(p, model, amount, knock, heavy)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return
	end
	hum:TakeDamage(amount)
	if heavy then
		-- Only heavy hits interrupt the enemy's wind-up.
		model:SetAttribute("StunUntil", os.clock() + 0.9)
	end
	if knock then
		root.AssemblyLinearVelocity = knock
	end
	remote:FireAllClients("Hit", root.Position, math.floor(amount + 0.5), p.UserId, heavy)
	if hum.Health <= 0 then
		onEnemyKilled(p, model)
	end
end

onEnemyKilled = function(p, model)
	local s = getState(p)
	if math.random() < T.fragmentDropChance then
		s.fragments += 1
		remote:FireClient(p, "Toast", "+1 Fragmento de Flecha!")
	end
	sendState(p)
end

---------------------------------------------------------------------------
-- Enemies
---------------------------------------------------------------------------
local enemyAttack -- forward declaration

local function spawnEnemy(i)
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(110, 70, 70)
	desc.HeadColor = skin
	desc.TorsoColor = Color3.fromRGB(60, 60, 70)
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.LeftLegColor = Color3.fromRGB(40, 40, 50)
	desc.RightLegColor = Color3.fromRGB(40, 40, 50)

	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = "Bandido " .. i
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = T.enemyHealth
	hum.Health = T.enemyHealth
	hum.WalkSpeed = T.enemyWalkSpeed
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn

	local hl = Instance.new("Highlight")
	hl.Name = "Telegraph"
	hl.FillColor = Color3.fromRGB(255, 30, 30)
	hl.FillTransparency = 0.3
	hl.OutlineTransparency = 1
	hl.Enabled = false
	hl.Parent = model

	model:PivotTo(CFrame.new(SPAWN_POINTS[i]))
	model.Parent = enemiesFolder
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			pcall(function()
				d:SetNetworkOwner(nil)
			end)
		end
	end

	hum.Died:Connect(function()
		task.delay(T.enemyRespawn, function()
			model:Destroy()
			spawnEnemy(i)
		end)
	end)
end

enemyAttack = function(model, target)
	local startedAt = os.clock()
	local hl = model:FindFirstChild("Telegraph")
	if hl then
		hl.Enabled = true
	end
	task.wait(T.enemyWindup)
	if hl then
		hl.Enabled = false
	end
	model:SetAttribute("Attacking", false)

	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return
	end
	if (model:GetAttribute("StunUntil") or 0) > startedAt then
		return -- interrupted by a heavy hit
	end
	local tRoot, tHum = getCharacterRoot(target)
	if not tRoot then
		return
	end
	local s = getState(target)
	local dist = (tRoot.Position - root.Position).Magnitude
	if os.clock() < s.counterUntil and dist < T.enemyRange + 4 then
		-- Guardian Spirit counter: block the hit and punish the attacker.
		s.counterUntil = 0
		local away = Vector3.new(root.Position.X - tRoot.Position.X, 0, root.Position.Z - tRoot.Position.Z)
		away = away.Magnitude > 0.01 and away.Unit or Vector3.new(0, 0, 1)
		local sp = spirits[target]
		if sp then
			sp.attackDir = away
			sp.attackUntil = os.clock() + 0.4
		end
		local mult = s.rarity and s.rarity.mult or 1
		damageEnemy(target, model, 25 * mult, away * 100 + Vector3.new(0, 45, 0), true)
		remote:FireClient(target, "Countered", tRoot.Position)
		return
	end
	if dist > T.enemyRange + 1.5 or os.clock() < s.invulnUntil then
		remote:FireClient(target, "Dodged", tRoot.Position)
		return
	end
	tHum:TakeDamage(T.enemyDamage)
	tRoot.AssemblyLinearVelocity = (tRoot.Position - root.Position).Unit * 30 + Vector3.new(0, 15, 0)
	remote:FireClient(target, "Hurt", T.enemyDamage)
	remote:FireAllClients("Hit", tRoot.Position, T.enemyDamage, 0, false)
end

for i = 1, T.enemyCount do
	task.spawn(spawnEnemy, i)
end

task.spawn(function()
	while true do
		task.wait(0.1)
		local now = os.clock()
		for _, model in ipairs(enemiesFolder:GetChildren()) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart")
			if
				hum
				and root
				and hum.Health > 0
				and not model:GetAttribute("Attacking")
				and (model:GetAttribute("StunUntil") or 0) < now
			then
				local best, bestDist = nil, nil
				for _, p in ipairs(Players:GetPlayers()) do
					local r = getCharacterRoot(p)
					if r then
						local d = (r.Position - root.Position).Magnitude
						if d < T.enemyAggroRange and (bestDist == nil or d < bestDist) then
							best, bestDist = p, d
						end
					end
				end
				if best then
					local r = getCharacterRoot(best)
					if bestDist > T.enemyRange - 1 then
						hum:MoveTo(r.Position)
					elseif now - (model:GetAttribute("LastAttack") or 0) > T.enemyAttackCooldown then
						model:SetAttribute("Attacking", true)
						model:SetAttribute("LastAttack", now)
						hum:MoveTo(root.Position)
						root.CFrame = CFrame.lookAt(root.Position, Vector3.new(r.Position.X, root.Position.Y, r.Position.Z))
						task.spawn(enemyAttack, model, best)
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Powers
---------------------------------------------------------------------------
local function makePart(size, color, transparency)
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- The Guardian Spirit is a persistent companion: it floats behind the player and
-- does the fighting itself, toward the mouse, from further away than the body can.
local SPIRIT_REACH = 4.5 -- how far in front of the player the spirit steps to strike
local SPIRIT_HIT_CENTER = 7 -- hitbox centre distance from the player
local SPIRIT_HIT_SIZE = Vector3.new(6, 6, 7)


local function removeSpirit(p)
	local sp = spirits[p]
	if sp then
		sp.body:Destroy()
		sp.head:Destroy()
		spirits[p] = nil
	end
end

local function ensureSpirit(p, color)
	local sp = spirits[p]
	if sp and sp.body.Parent then
		sp.body.Color = color
		sp.head.Color = color
		return sp
	end
	local body = makePart(Vector3.new(2, 3, 1), color, 0.45)
	local head = makePart(Vector3.new(1.4, 1.4, 1.4), color, 0.45)
	head.Shape = Enum.PartType.Ball
	body.Name = "GuardianSpirit"
	head.Name = "GuardianSpiritHead"
	body.Parent = workspace
	head.Parent = workspace
	sp = { body = body, head = head, attackUntil = 0, attackDir = nil }
	spirits[p] = sp
	return sp
end

Players.PlayerRemoving:Connect(removeSpirit)

local function flatDir(root, dir)
	if typeof(dir) == "Vector3" then
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.01 then
			return flat.Unit
		end
	end
	local look = root.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z).Unit
end

-- Spirit follow loop: idle behind the shoulder, or out front while attacking.
game:GetService("RunService").Heartbeat:Connect(function()
	local now = os.clock()
	for p, sp in pairs(spirits) do
		local root = getCharacterRoot(p)
		if root then
			local bob = math.sin(now * 3) * 0.25
			local cf
			if now < sp.attackUntil and sp.attackDir then
				local pos = root.Position + sp.attackDir * (sp.reach or SPIRIT_REACH) + Vector3.new(0, 0.5, 0)
				cf = CFrame.lookAt(pos, pos + sp.attackDir)
			else
				sp.reach = nil
				cf = root.CFrame * CFrame.new(1.8, 1 + bob, 1.6)
			end
			sp.body.CFrame = cf
			sp.head.CFrame = cf * CFrame.new(0, 2.2, 0)
			sp.body.Transparency = 0.45
			sp.head.Transparency = 0.45
		else
			sp.body.Transparency = 1
			sp.head.Transparency = 1
		end
	end
end)

local function spiritFist(p, dir, heavy)
	local sp = spirits[p]
	local root = getCharacterRoot(p)
	if not sp or not root then
		return
	end
	local fist = makePart(heavy and Vector3.new(1.6, 1.6, 1.6) or Vector3.new(0.9, 0.9, 0.9), sp.body.Color, 0.2)
	fist.Shape = Enum.PartType.Ball
	local base = CFrame.lookAt(root.Position, root.Position + dir)
	local side = math.random() * 1.6 - 0.8
	fist.CFrame = base * CFrame.new(side, 0.5 + math.random() * 1.2 - 0.6, -(SPIRIT_REACH + 2))
	fist.Parent = workspace
	Debris:AddItem(fist, heavy and 0.2 or 0.12)
end

local function spiritHitbox(root, dir)
	return CFrame.lookAt(root.Position, root.Position + dir) * CFrame.new(0, 0, -SPIRIT_HIT_CENTER)
end

local function spiritBarrage(p, mult, dir)
	local sp = spirits[p]
	if not sp then
		return
	end
	local hits = 12
	sp.attackDir = dir
	sp.attackUntil = os.clock() + hits * 0.1 + 0.2
	for i = 1, hits do
		local root = getCharacterRoot(p)
		if not root then
			break
		end
		local final = i == hits
		spiritFist(p, dir, final)
		local dmg = (final and 15 or 3.5) * mult
		for _, m in ipairs(enemiesInBox(spiritHitbox(root, dir), SPIRIT_HIT_SIZE + Vector3.new(1, 0, 0))) do
			local knock = final and (dir * 90 + Vector3.new(0, 40, 0)) or (dir * 6)
			damageEnemy(p, m, dmg, knock, final)
		end
		task.wait(0.1)
	end
end

local function drillDash(p, mult, color, dir)
	local root = getCharacterRoot(p)
	if not root then
		return
	end
	-- The client moves the character (it owns it); the server deals damage along the path.
	local drill = makePart(Vector3.new(4, 1.6, 1.6), color, 0.1)
	drill.Shape = Enum.PartType.Cylinder
	drill.Parent = workspace

	local hitCount = {}
	local ticks = 8
	for i = 1, ticks do
		root = getCharacterRoot(p)
		if not root then
			break
		end
		local aim = CFrame.lookAt(root.Position, root.Position + dir)
		drill.CFrame = aim * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(i * 0.8, 0, 0)
		drill.Size = Vector3.new(4 + i * 0.25, 1.6, 1.6)
		local cf = aim * CFrame.new(0, 0, -3)
		for _, m in ipairs(enemiesInBox(cf, Vector3.new(6, 6, 7))) do
			local n = hitCount[m] or 0
			if n < 3 then
				hitCount[m] = n + 1
				damageEnemy(p, m, 5 * mult, dir * 40, false)
			end
		end
		task.wait(0.05)
	end
	root = getCharacterRoot(p)
	if root then
		for m in pairs(hitCount) do
			damageEnemy(p, m, 12 * mult, dir * 80 + Vector3.new(0, 45, 0), true)
		end
	end
	Debris:AddItem(drill, 0.1)
end

local function spiritLongPunch(p, mult, dir)
	local sp = spirits[p]
	local root = getCharacterRoot(p)
	if not sp or not root then
		return
	end
	sp.attackDir = dir
	sp.reach = 10
	sp.attackUntil = os.clock() + 0.45
	task.wait(0.12) -- tiny wind-up so the lunge reads
	root = getCharacterRoot(p)
	if not root then
		return
	end
	local fist = makePart(Vector3.new(2.2, 2.2, 2.2), sp.body.Color, 0.1)
	fist.Shape = Enum.PartType.Ball
	fist.CFrame = CFrame.lookAt(root.Position, root.Position + dir) * CFrame.new(0, 0.5, -13)
	fist.Parent = workspace
	Debris:AddItem(fist, 0.2)
	local cf = CFrame.lookAt(root.Position, root.Position + dir) * CFrame.new(0, 0, -12)
	for _, m in ipairs(enemiesInBox(cf, Vector3.new(5, 6, 8))) do
		damageEnemy(p, m, 22 * mult, dir * 100 + Vector3.new(0, 40, 0), true)
	end
end

local function spiritCounter(p, dir)
	local s = getState(p)
	local sp = spirits[p]
	s.counterUntil = os.clock() + 1.0
	if sp then
		sp.attackDir = dir
		sp.reach = 2.5
		sp.attackUntil = os.clock() + 1.0
	end
	remote:FireClient(p, "Toast", "Contra-ataque! Deixe o inimigo atacar...")
end

local function drillUppercut(p, mult, color, dir)
	local root = getCharacterRoot(p)
	if not root then
		return
	end
	local aim = CFrame.lookAt(root.Position, root.Position + dir)
	local drill = makePart(Vector3.new(5, 1.8, 1.8), color, 0.1)
	drill.Shape = Enum.PartType.Cylinder
	-- Point the cylinder (X axis) straight up, in front of the player.
	drill.CFrame = aim * CFrame.new(0, 1, -3.5) * CFrame.Angles(0, 0, math.rad(90))
	drill.Parent = workspace
	for _, m in ipairs(enemiesInBox(aim * CFrame.new(0, 1, -4), Vector3.new(7, 8, 7))) do
		damageEnemy(p, m, 14 * mult, dir * 10 + Vector3.new(0, 85, 0), true)
	end
	for i = 1, 6 do
		drill.CFrame = drill.CFrame * CFrame.new(0.6, 0, 0) * CFrame.Angles(0.8, 0, 0)
		task.wait(0.03)
	end
	drill:Destroy()
end

local function giantDrill(p, mult, color)
	local root = getCharacterRoot(p)
	if not root then
		return
	end
	local drill = makePart(Vector3.new(18, 3, 3), color, 0.15)
	drill.Shape = Enum.PartType.Cylinder
	drill.Parent = workspace
	local ticks = 15
	for i = 1, ticks do
		root = getCharacterRoot(p)
		if not root then
			break
		end
		-- Sweep around the player like a giant propeller.
		drill.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, i * 0.9, 0) * CFrame.Angles(i * 0.8, 0, 0)
		local final = i == ticks
		for _, m in ipairs(enemiesInRadius(root.Position, 10)) do
			local mroot = m:FindFirstChild("HumanoidRootPart")
			local out = mroot and Vector3.new(mroot.Position.X - root.Position.X, 0, mroot.Position.Z - root.Position.Z)
				or Vector3.new(0, 0, 1)
			out = out.Magnitude > 0.01 and out.Unit or Vector3.new(0, 0, 1)
			if final then
				damageEnemy(p, m, 15 * mult, out * 90 + Vector3.new(0, 50, 0), true)
			elseif i % 2 == 0 then
				damageEnemy(p, m, 4 * mult, out * 8, false)
			end
		end
		task.wait(0.1)
	end
	drill:Destroy()
end

local function rollRarity()
	local roll = math.random() * 100
	local acc = 0
	for _, r in ipairs(RARITIES) do
		acc += r.chance
		if roll <= acc then
			return r
		end
	end
	return RARITIES[1]
end

---------------------------------------------------------------------------
-- Client requests
---------------------------------------------------------------------------
remote.OnServerEvent:Connect(function(p, action, arg1, arg2)
	local s = getState(p)
	local now = os.clock()

	if action == "Hello" then
		sendState(p)
		return
	end

	if action == "Roll" then
		if s.fragments <= 0 then
			remote:FireClient(p, "Toast", "Sem Fragmentos! Derrote inimigos pra ganhar mais.")
			return
		end
		if now - s.lastRoll < T.rollCooldown then
			return
		end
		s.fragments -= 1
		s.lastRoll = now
		s.power = POWERS[math.random(1, #POWERS)]
		s.rarity = rollRarity()
		print(("[Proto] %s rolou %s (%s)"):format(p.Name, s.power, s.rarity.name))
		remote:FireClient(p, "Rolled", { power = s.power, rarity = s.rarity.name, color = s.rarity.color })
		applyAura(p)
		if s.power == "Espírito Guardião" then
			ensureSpirit(p, s.rarity.color)
		else
			removeSpirit(p)
		end
		sendState(p)
		return
	end

	local root = getCharacterRoot(p)
	if not root then
		return
	end

	if action == "M1" then
		if now - s.lastM1 < T.m1Cooldown then
			return
		end
		if now - s.lastM1 > T.comboReset then
			s.combo = 0
		end
		s.lastM1 = now
		s.combo = s.combo % 4 + 1
		local finisher = s.combo == 4
		local mult = s.rarity and s.rarity.mult or 1
		local dmg = (finisher and T.m1FinisherDamage or T.m1Damage) * mult
		local dir = flatDir(root, arg1)
		local sp = s.power == "Espírito Guardião" and spirits[p] or nil
		local cf, size
		if sp then
			-- The spirit throws the combo: longer reach, toward the mouse.
			sp.attackDir = dir
			sp.attackUntil = now + 0.35
			spiritFist(p, dir, finisher)
			cf, size = spiritHitbox(root, dir), SPIRIT_HIT_SIZE
		else
			cf = CFrame.lookAt(root.Position, root.Position + dir) * CFrame.new(0, 0, -T.m1Range)
			size = T.m1Size
		end
		for _, m in ipairs(enemiesInBox(cf, size)) do
			local knock = finisher and (dir * 70 + Vector3.new(0, 35, 0)) or (dir * 12)
			damageEnemy(p, m, dmg, knock, finisher)
		end
		if not sp then
			remote:FireAllClients("Swing", p.UserId, s.combo)
		end
	elseif action == "Ability" then
		local slot = arg1
		if not s.power then
			remote:FireClient(p, "Toast", "Role um poder no botão da tela primeiro!")
			return
		end
		local info = ABILITIES[s.power][slot]
		if not info then
			return
		end
		if now - s.lastAbility[slot] < info.cd then
			return
		end
		s.lastAbility[slot] = now
		local dir = flatDir(root, arg2)
		local mult, color = s.rarity.mult, s.rarity.color
		if s.power == "Espírito Guardião" then
			ensureSpirit(p, color)
			if slot == "Q" then
				task.spawn(spiritBarrage, p, mult, dir)
			elseif slot == "E" then
				task.spawn(spiritLongPunch, p, mult, dir)
			else
				spiritCounter(p, dir)
			end
		else
			if slot == "Q" then
				task.spawn(drillDash, p, mult, color, dir)
			elseif slot == "E" then
				task.spawn(drillUppercut, p, mult, color, dir)
			else
				task.spawn(giantDrill, p, mult, color)
			end
		end
	elseif action == "Dodge" then
		if now - s.lastDodge < T.dodgeCooldown then
			return
		end
		s.lastDodge = now
		s.invulnUntil = now + T.dodgeIFrames
	end
end)

print("[Proto] Luta + roleta carregado. Aperte Play.")
