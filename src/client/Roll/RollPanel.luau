--!strict
--[[
	The roll panel (GDD roleta-de-fragmentos rules 1-6, 10-11, 16; provisional look until
	the HUD epic). Button "ROLAR PODER" opens it. The chances shown are computed by the
	same shared code the server draws with (RarityOdds, CatalogPools) from the same
	config, so no number is written by hand. The result is held back until the reveal
	ends (it must not leak early). While open, fighting is blocked (menuOpen).
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local CatalogPools = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogPools"))
local RarityOdds = require(Shared:WaitForChild("Roll"):WaitForChild("RarityOdds"))

export type Deps = {
	player: Player,
	catalog: CatalogTypes.Catalog,
	rollConfig: any,
	--- Sends Roll.Roll / Loadout.Equip / Loadout.SetActive.
	roll: (fragmentType: string) -> (),
	equip: (slot: number, uid: string) -> (),
	setActive: (slot: number) -> (),
	--- Subscribes to Result(kind, payload).
	onResult: (handler: (kind: string, payload: any) -> ()) -> (),
	input: UserInputService,
}

export type RollPanel = {
	start: (self: RollPanel) -> (),
	isOpen: (self: RollPanel) -> boolean,
}

type Internal = RollPanel & {
	deps: Deps,
	open: boolean,
	selected: string,
	busy: boolean,
	--- The server answered later than the wait: show it when it comes.
	timedOut: boolean,
	pending: { [string]: any }?,
	gui: ScreenGui?,
	widgets: { [string]: any },
}

local RollPanel = {}
RollPanel.__index = RollPanel

local DENIED: { [string]: string } = {
	inCombat = "Saia do combate para rolar.",
	noFragment = "Você não tem esse Fragmento.",
	inventoryFull = "Inventário cheio (30/30). Libere um poder para rolar.",
	noPower = "Nenhum poder disponível para este Fragmento.",
	notLoaded = "Seus dados ainda não carregaram.",
	failed = "Não foi possível rolar. Tente de novo.",
}

function RollPanel.new(deps: Deps): RollPanel
	local self = {
		deps = deps,
		open = false,
		selected = deps.catalog.fragmentTypes[1].id,
		busy = false,
		timedOut = false,
		pending = nil,
		gui = nil,
		widgets = {},
	}
	return setmetatable(self, RollPanel) :: any
end

function RollPanel.isOpen(self: Internal): boolean
	return self.open
end

local function color(hex: string): Color3
	return Color3.fromHex(hex)
end

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	instance.Parent = parent
	return instance
end

local function powerOf(deps: Deps, powerId: string): CatalogTypes.Power?
	for _, power in deps.catalog.powers do
		if power.id == powerId then
			return power
		end
	end
	return nil
end

local function rarityOf(deps: Deps, rarityId: string): CatalogTypes.Rarity?
	for _, rarity in deps.catalog.rarities do
		if rarity.id == rarityId then
			return rarity
		end
	end
	return nil
end

-- Chances text: from the shared code, with the player's pity counter.
local function chancesText(self: Internal): string
	local deps = self.deps
	local pity = deps.player:GetAttribute("PityCount")
	local chances = RarityOdds.chances(if type(pity) == "number" then pity else 0, false, deps.rollConfig)
	local lines = { "Raridade:" }
	for _, id in deps.rollConfig.rarityOrder do
		local rarity = rarityOf(deps, id)
		if rarity ~= nil and chances[id] > 0 then
			table.insert(lines, `  {rarity.displayName}: {string.format("%.2f", chances[id] * 100)}%`)
		end
	end
	local pool = CatalogPools.poolFor(deps.catalog, self.selected)
	local powerChances = CatalogPools.chances(pool)
	table.insert(lines, "Poder:")
	for _, power in pool do
		table.insert(lines, `  {power.displayName}: {string.format("%.2f", powerChances[power.id] * 100)}%`)
	end
	local untilPity = deps.rollConfig.pityThreshold - (if type(pity) == "number" then pity else 0)
	table.insert(lines, `Lendário ou melhor garantido em {untilPity} rolagem(ns)`)
	return table.concat(lines, "\n")
end

local function refresh(self: Internal)
	local w = self.widgets
	if w.chances == nil then
		return
	end
	local deps = self.deps
	w.chances.Text = chancesText(self)
	for id, button in w.typeButtons do
		local count = deps.player:GetAttribute("Frag_" .. id)
		button.Text = `{button:GetAttribute("Label")} ({if type(count) == "number" then count else 0})`
		button.BackgroundColor3 = if id == self.selected
			then Color3.fromRGB(34, 227, 208)
			else Color3.fromRGB(60, 60, 70)
		button.TextColor3 = if id == self.selected then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
	end
	-- Owned powers with equip buttons.
	local list = w.list
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local owned = deps.player:GetAttribute("OwnedPowers")
	local equippedText = deps.player:GetAttribute("Equipped")
	local equipped = if type(equippedText) == "string" then string.split(equippedText, ";") else {}
	if type(owned) == "string" then
		for entry in string.gmatch(owned, "([^;]+)") do
			local uid, powerId, rarityId = table.unpack(string.split(entry, "|"))
			local power = powerOf(deps, powerId)
			local rarity = rarityOf(deps, rarityId)
			if power ~= nil and rarity ~= nil then
				local row = make("Frame", { Size = UDim2.new(1, -8, 0, 28), BackgroundTransparency = 1 }, list)
				local slotOf = table.find(equipped, uid)
				make("TextLabel", {
					Size = UDim2.fromScale(0.55, 1),
					BackgroundTransparency = 1,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = color(rarity.color),
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					Text = `{power.displayName} ({rarity.displayName}){if slotOf then ` [{slotOf}]` else ""}`,
				}, row)
				for slot = 1, 3 do
					local equip = make("TextButton", {
						Size = UDim2.fromOffset(36, 24),
						Position = UDim2.new(0.55, (slot - 1) * 40, 0, 2),
						Text = tostring(slot),
						Font = Enum.Font.GothamBold,
						TextSize = 14,
						BackgroundColor3 = Color3.fromRGB(70, 70, 90),
						TextColor3 = Color3.new(1, 1, 1),
					}, row)
					equip.Activated:Connect(function()
						deps.equip(slot, uid)
					end)
				end
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, #string.split(owned, ";") * 30)
	end
end

local function showResult(self: Internal, payload: { [string]: any })
	local deps = self.deps
	local w = self.widgets
	local power = powerOf(deps, payload.powerId)
	local rarity = rarityOf(deps, payload.rarityId)
	if power == nil or rarity == nil then
		self.busy = false -- an unknown power must never leave the button locked
		w.status.Text = "Resultado desconhecido. Tente de novo."
		return
	end
	w.status.Text = `Você tirou: {power.displayName} — {rarity.displayName}!`
	w.status.TextColor3 = color(rarity.color)
	if payload.rarityId == "insano" then
		local flash = make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color("#100C18"),
			BackgroundTransparency = 0,
			ZIndex = 50,
		}, self.gui)
		make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "INSANO",
			Font = Enum.Font.GothamBlack,
			TextSize = 90,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 51,
		}, flash)
		game:GetService("TweenService"):Create(flash, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
		game:GetService("Debris"):AddItem(flash, 1.7)
	end
	self.busy = false
	refresh(self)
end

local function startReveal(self: Internal)
	-- The result is already in `pending` or still on its way; it is shown only at the end.
	local deps = self.deps
	local w = self.widgets
	local began = os.clock()
	local names: { string } = {}
	for _, power in deps.catalog.powers do
		table.insert(names, power.displayName)
	end
	task.spawn(function()
		local skipped = false
		local connection = w.status.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				and os.clock() - began >= deps.rollConfig.revealSkipAfter
			then
				skipped = true
			end
		end)
		local i = 0
		while os.clock() - began < deps.rollConfig.revealTime and not skipped do
			i += 1
			w.status.Text = `Rolando... {names[(i % #names) + 1]}`
			w.status.TextColor3 = Color3.new(1, 1, 1)
			task.wait(0.08)
		end
		connection:Disconnect()
		-- Wait for the server's answer if it is late.
		local waited = 0
		while self.pending == nil and self.busy and waited < 5 do
			task.wait(0.1)
			waited += 0.1
		end
		local result = self.pending
		self.pending = nil
		if result ~= nil then
			showResult(self, result)
		elseif self.busy then
			-- No answer: free the button; a late answer is still shown when it arrives.
			self.timedOut = true
			self.busy = false
			w.status.Text = "O servidor demorou a responder. Tente de novo."
			w.status.TextColor3 = Color3.fromRGB(255, 120, 120)
		end
	end)
end

local function build(self: Internal)
	local deps = self.deps
	local gui = make(
		"ScreenGui",
		{ Name = "RollUI", ResetOnSpawn = false, IgnoreGuiInset = true },
		deps.player:WaitForChild("PlayerGui")
	)
	self.gui = gui
	local openButton = make("TextButton", {
		Size = UDim2.fromOffset(170, 44),
		Position = UDim2.new(1, -190, 1, -64),
		Text = "ROLAR PODER",
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		BackgroundColor3 = Color3.fromRGB(34, 227, 208),
		TextColor3 = Color3.new(0, 0, 0),
	}, gui)
	local panel = make("Frame", {
		Size = UDim2.fromOffset(480, 470),
		Position = UDim2.new(0.5, -240, 0.5, -235),
		BackgroundColor3 = Color3.fromRGB(24, 24, 32),
		Visible = false,
	}, gui)
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		Text = "Roleta de Fragmentos",
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1),
	}, panel)
	local typeButtons: { [string]: TextButton } = {}
	for index, fragment in deps.catalog.fragmentTypes do
		local button = make("TextButton", {
			Size = UDim2.new(1 / #deps.catalog.fragmentTypes, -6, 0, 30),
			Position = UDim2.new((index - 1) / #deps.catalog.fragmentTypes, 3, 0, 34),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			Text = fragment.displayName,
			TextWrapped = true,
		}, panel)
		button:SetAttribute("Label", fragment.displayName)
		button.Activated:Connect(function()
			self.selected = fragment.id
			refresh(self)
		end)
		typeButtons[fragment.id] = button
	end
	local chances = make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 150),
		Position = UDim2.fromOffset(8, 70),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Code,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(220, 220, 230),
		Text = "",
	}, panel)
	local rollButton = make("TextButton", {
		Size = UDim2.fromOffset(200, 38),
		Position = UDim2.new(0.5, -100, 0, 226),
		Text = "Rolar",
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		BackgroundColor3 = Color3.fromRGB(43, 227, 107),
		TextColor3 = Color3.new(0, 0, 0),
	}, panel)
	local status = make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 34),
		Position = UDim2.fromOffset(8, 268),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
	}, panel)
	make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 20),
		Position = UDim2.fromOffset(8, 304),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(180, 180, 190),
		Text = "Seus poderes (botões 1/2/3 = espaço equipado; teclas 1/2/3 trocam o poder ativo):",
	}, panel)
	local list = make("ScrollingFrame", {
		Size = UDim2.new(1, -16, 0, 130),
		Position = UDim2.fromOffset(8, 326),
		BackgroundColor3 = Color3.fromRGB(32, 32, 42),
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
	}, panel)
	make("UIListLayout", {}, list)
	self.widgets = { chances = chances, status = status, list = list, typeButtons = typeButtons }

	local function toggle()
		self.open = not self.open
		panel.Visible = self.open
		refresh(self)
	end
	openButton.Activated:Connect(toggle)
	make("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -32, 0, 2),
		Text = "X",
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		BackgroundColor3 = Color3.fromRGB(150, 50, 60),
		TextColor3 = Color3.new(1, 1, 1),
	}, panel).Activated:Connect(toggle)
	rollButton.Activated:Connect(function()
		if self.busy then
			return
		end
		self.busy = true
		self.timedOut = false
		self.pending = nil
		deps.roll(self.selected)
		startReveal(self)
	end)
	deps.onResult(function(kind: string, payload: any)
		if kind == "Roll" then
			if self.timedOut then
				self.timedOut = false
				showResult(self, payload)
			else
				self.pending = payload
			end
		elseif kind == "Denied" and payload.action == "Roll" then
			self.pending = nil
			self.busy = false
			status.Text = DENIED[payload.reason] or "Rolagem recusada."
			status.TextColor3 = Color3.fromRGB(255, 120, 120)
		elseif kind == "Announce" then
			local banner = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 40),
				Position = UDim2.fromOffset(0, 60),
				BackgroundColor3 = Color3.fromRGB(16, 12, 24),
				BackgroundTransparency = 0.2,
				Font = Enum.Font.GothamBlack,
				TextSize = 22,
				TextColor3 = Color3.new(1, 1, 1),
				Text = payload.text,
			}, gui)
			game:GetService("Debris"):AddItem(banner, 5)
		end
	end)
	for _, attribute in { "PityCount", "OwnedPowers", "Equipped" } do
		deps.player:GetAttributeChangedSignal(attribute):Connect(function()
			refresh(self)
		end)
	end
	for _, fragment in deps.catalog.fragmentTypes do
		deps.player:GetAttributeChangedSignal("Frag_" .. fragment.id):Connect(function()
			refresh(self)
		end)
	end
	refresh(self)
end

--- Builds the panel and starts listening.
function RollPanel.start(self: Internal)
	build(self)
	-- Keys 1/2/3 pick the active power (the panel does not need to be open).
	local keys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
	self.deps.input.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local slot = keys[input.KeyCode]
		if slot ~= nil and not processed then
			self.deps.setActive(slot)
		end
	end)
end

return RollPanel
