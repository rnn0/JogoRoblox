--!strict
--[[
	The only client LocalScript (ADR-0006): builds input, HUD, effects and
	camera controllers with `X.new(deps)`. Controllers are added story by story.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- In the test place the game must not start. ServerScriptService is not
-- replicated, so the test project also marks ReplicatedStorage for the client.
if ReplicatedStorage:GetAttribute("TestMode") then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NetSchema = require(Shared:WaitForChild("NetSchema"))
local NetClient = require(script.Parent:WaitForChild("Net"):WaitForChild("NetClient"))

local CameraSetup = require(Shared:WaitForChild("Camera"):WaitForChild("CameraSetup"))
local Controls = require(Shared:WaitForChild("Config"):WaitForChild("Controls"))

local net = NetClient.new(NetSchema)
local M1Input = require(script.Parent:WaitForChild("Input"):WaitForChild("M1Input"))
local Dodge = require(script.Parent:WaitForChild("Input"):WaitForChild("Dodge"))
local CharacterController = require(script.Parent:WaitForChild("Input"):WaitForChild("CharacterController"))
local RollPanel = require(script.Parent:WaitForChild("Roll"):WaitForChild("RollPanel"))
local RollConfig = require(Shared:WaitForChild("Config"):WaitForChild("Roll"))
local ActionGate = require(Shared:WaitForChild("Input"):WaitForChild("ActionGate"))
local ActiveLoadout = require(Shared:WaitForChild("Input"):WaitForChild("ActiveLoadout"))
local AbilityInput = require(script.Parent:WaitForChild("Input"):WaitForChild("AbilityInput"))
local CombatConfig = require(Shared:WaitForChild("Config"):WaitForChild("Combat"))
local CatalogConfig = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local LagCompConfig = require(Shared:WaitForChild("Config"):WaitForChild("LagComp"))
local AbilitiesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Abilities"))

-- Camera limits, no Shift Lock, no reset button (personagem-e-controles/003).
task.spawn(CameraSetup.apply, Players.LocalPlayer, StarterGui, Controls, task.wait)

-- Echo of the server's Ping (combate/001, ADR-0001 §1): send the same number back
-- at once, so the server can measure this player's round trip.
local pingRemote = net:get("Net.Ping")
pingRemote.OnClientEvent:Connect(function(serverTime: number)
	pingRemote:FireServer(serverTime)
end)

-- What the character may do now: the server writes CombatState and StunEndsAt on it.
local m1Input: M1Input.M1Input? = nil
local rollPanel: RollPanel.RollPanel? = nil
local abilityInput: AbilityInput.AbilityInput? = nil
local function snapshot(): ActionGate.Snapshot
	local character = Players.LocalPlayer.Character
	local state = if character then character:GetAttribute("CombatState") else nil
	local stunEndsAt = if character then character:GetAttribute("StunEndsAt") else nil
	return {
		combatState = if type(state) == "string" then state else "Free",
		stunEndsAt = if type(stunEndsAt) == "number" then stunEndsAt else 0,
		menuOpen = rollPanel ~= nil and rollPanel:isOpen(),
		windupEndsAt = if abilityInput ~= nil then abilityInput:windupEndsAt() else nil,
		m1Active = m1Input ~= nil and m1Input:active(),
	}
end
local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- Left click = M1 (personagem-e-controles). The area drawn is the first power's, provisional.
local m1Shape = CatalogConfig.powers[1].m1.shape
local m1Remote = net:get("Combat.M1")
local m1 = M1Input.new({
	player = Players.LocalPlayer,
	mouse = Players.LocalPlayer:GetMouse(),
	input = game:GetService("UserInputService"),
	run = game:GetService("RunService"),
	camera = function()
		return workspace.CurrentCamera
	end,
	fire = function(aimDir: Vector3, origin: Vector3, pressTime: number)
		m1Remote:FireServer(aimDir, origin, pressTime)
	end,
	now = serverNow,
	config = Controls,
	canStrike = function(): boolean
		return ActionGate.can("m1", snapshot(), serverNow())
	end,
	areaBox = if m1Shape.kind == "caixa" then { size = m1Shape.size, offset = m1Shape.offset } else nil,
})
m1Input = m1
m1:start()

-- Q / E / R = the abilities of the power in hand (habilidades-qer). With no power equipped the
-- first power of the catalog is used, as on the server (provisional, Studio).
local abilityRemote = net:get("Combat.Ability")
local function powerInHand(): any
	local player = Players.LocalPlayer
	local id = ActiveLoadout.powerId(
		player:GetAttribute("Equipped"),
		player:GetAttribute("OwnedPowers"),
		player:GetAttribute("ActiveSlot")
	)
	for _, power in CatalogConfig.powers do
		if power.id == id then
			return power
		end
	end
	return CatalogConfig.powers[1]
end
local abilities = AbilityInput.new({
	player = Players.LocalPlayer,
	mouse = Players.LocalPlayer:GetMouse(),
	input = game:GetService("UserInputService"),
	run = game:GetService("RunService"),
	camera = function()
		return workspace.CurrentCamera
	end,
	fire = function(slot: string, aimDir: Vector3, origin: Vector3, pressTime: number)
		abilityRemote:FireServer(slot, aimDir, origin, pressTime)
	end,
	now = serverNow,
	config = Controls,
	power = powerInHand,
	color = function(power: any): Color3
		for _, style in CatalogConfig.styles do
			if style.id == power.styleId then
				return Color3.fromHex(style.color)
			end
		end
		return Color3.fromHex("#22E3D0")
	end,
	lineHeight = LagCompConfig.lineHeight,
	minAreaTime = AbilitiesConfig.minAreaTime,
	dashOf = function(id: string): { speed: number, duration: number }?
		return AbilitiesConfig.dashes[id]
	end,
	defenseTime = function(id: string): number?
		local defense = AbilitiesConfig.defenses[id]
		return if defense ~= nil then defense.duration else nil
	end,
	canUse = function(): boolean
		return ActionGate.can("ability", snapshot(), serverNow())
	end,
	onResult = function(handler: (kind: string, payload: any) -> ())
		net:on("Result", handler)
	end,
})
abilityInput = abilities
abilities:start()

-- Shift = dodge: the impulse starts now, the server decides the invincibility.
local dodgeRemote = net:get("Combat.Dodge")
Dodge.new({
	player = Players.LocalPlayer,
	input = game:GetService("UserInputService"),
	fire = function(moveDir: Vector3, pressTime: number)
		dodgeRemote:FireServer(moveDir, pressTime)
	end,
	now = serverNow,
	config = Controls,
	canDodge = function(): boolean
		return ActionGate.can("dodge", snapshot(), serverNow())
	end,
}):start()

CharacterController.new({
	player = Players.LocalPlayer,
	run = game:GetService("RunService"),
	now = serverNow,
	walkSpeed = Controls.walkSpeed,
	walk = { stunWalkFactor = CombatConfig.stunWalkFactor, m1WalkFactor = Controls.m1WalkFactor },
	snapshot = snapshot,
}):start()

-- The roll panel and the loadout keys (roleta-de-fragmentos, personagem-e-controles/004).
local rollRemote = net:get("Roll.Roll")
local equipRemote = net:get("Loadout.Equip")
local activeRemote = net:get("Loadout.SetActive")
local panel = RollPanel.new({
	player = Players.LocalPlayer,
	catalog = CatalogConfig,
	rollConfig = RollConfig,
	roll = function(fragmentType: string)
		rollRemote:FireServer(fragmentType)
	end,
	equip = function(slot: number, uid: string)
		equipRemote:FireServer(slot, uid)
	end,
	setActive = function(slot: number)
		activeRemote:FireServer(slot)
	end,
	onResult = function(handler: (kind: string, payload: any) -> ())
		net:on("Result", handler)
	end,
	input = game:GetService("UserInputService"),
})
rollPanel = panel
panel:start()
