--!strict
-- PlayerData change functions and the write gap (stories dados-do-jogador/003 in part, roleta/002).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local FakeStore =
	require(ServerStorage:WaitForChild("Tests"):WaitForChild("unit"):WaitForChild("data"):WaitForChild("FakeStore"))
local Data = ServerScriptService:WaitForChild("Server"):WaitForChild("Data")
local PlayerData = require(Data:WaitForChild("PlayerData"))
local Schema = require(Data:WaitForChild("Schema"))
local PlayerDataConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlayerData"))

local function entry(uid: string): PlayerData.PowerEntry
	return { uid = uid, powerId = "espirito_punho", rarityId = "raro", obtainedAt = 1765000000, fromPaid = false }
end

local function saves(store: FakeStore.FakeStore): number
	return (store.lastProfile :: any).saveCount
end

local function setup(fragments: { [string]: number }?)
	local record = Schema.template()
	if fragments then
		for key, value in fragments do
			record.fragments[key] = value
		end
	end
	local store = FakeStore.new(Schema.template(), { [`{PlayerDataConfig.keyPrefix}1`] = record })
	local clock = { now = 100 }
	local playerData = PlayerData.new({
		store = store,
		catalog = {
			isKnownPower = function()
				return true
			end,
			isKnownRarity = function()
				return true
			end,
		},
		clock = function()
			return clock.now
		end,
		config = PlayerDataConfig,
		log = function() end,
		kick = function() end,
	} :: any)
	local player = ({ UserId = 1, Name = "T" } :: any) :: Player
	playerData:loadAsync(player)
	return playerData, player, store, clock
end

return function(t: TestKit.Kit)
	t.describe("PlayerData.applyRoll", function()
		t.it("gasta 1 Fragmento, guarda o poder e a garantia juntos, e grava", function()
			local pd, player, store = setup({ poder = 3 })
			t.expect(pd:applyRoll(player, "poder", entry("u1"), 11)):toBe(true)
			local view = pd:getView(player) :: any
			t.expect(view.fragments.poder):toBe(2)
			t.expect(#view.ownedPowers):toBe(1)
			t.expect(view.ownedPowers[1].uid):toBe("u1")
			t.expect(view.pityCount):toBe(11)
			t.expect(view.stats.powersRolled):toBe(1)
			t.expect(saves(store)):toBe(1)
		end)

		t.it("gasta o ganho primeiro; sem ganho, usa o comprado e marca fromPaid", function()
			local pd, player = setup({ poder = 1, poder_pago = 1 })
			pd:applyRoll(player, "poder", entry("u1"), 1)
			local view = pd:getView(player) :: any
			t.expect(view.fragments.poder):toBe(0)
			t.expect(view.fragments.poder_pago):toBe(1)
			t.expect(view.ownedPowers[1].fromPaid):toBe(false)
			pd:applyRoll(player, "poder", entry("u2"), 2)
			local after = pd:getView(player) :: any
			t.expect(after.fragments.poder_pago):toBe(0)
			t.expect(after.ownedPowers[2].fromPaid):toBe(true)
		end)

		t.it("sem Fragmento: recusa e nada muda", function()
			local pd, player = setup({ poder = 0 })
			t.expect(pd:applyRoll(player, "poder", entry("u1"), 5)):toBe(false)
			local view = pd:getView(player) :: any
			t.expect(#view.ownedPowers):toBe(0)
			t.expect(view.pityCount):toBe(0)
		end)

		t.it("jogador sem dados carregados: recusa", function()
			local pd = setup({ poder = 3 })
			local other = ({ UserId = 2, Name = "O" } :: any) :: Player
			t.expect(pd:applyRoll(other, "poder", entry("u1"), 1)):toBe(false)
		end)
	end)

	t.describe("PlayerData.setEquipped e addFragments", function()
		t.it("equipa poderes que o jogador tem (até 3, sem repetir)", function()
			local pd, player = setup({ poder = 5 })
			pd:applyRoll(player, "poder", entry("u1"), 1)
			pd:applyRoll(player, "poder", entry("u2"), 2)
			t.expect(pd:setEquipped(player, { "u2" })):toBe(true)
			t.expect((pd:getView(player) :: any).equipped[1]):toBe("u2")
			t.expect(pd:setEquipped(player, { "u1", "zzz" })):toBe(false)
			t.expect(pd:setEquipped(player, { "u1", "u1" })):toBe(false)
			t.expect(pd:setEquipped(player, { "u1", "u2", "u1", "u2" })):toBe(false)
			t.expect((pd:getView(player) :: any).equipped[1]):toBe("u2")
		end)

		t.it("addFragments soma; quantia inválida recusa", function()
			local pd, player = setup({ poder = 0 })
			t.expect(pd:addFragments(player, "mundo_espirito", 3)):toBe(true)
			t.expect((pd:getView(player) :: any).fragments.mundo_espirito):toBe(3)
			t.expect(pd:addFragments(player, "poder", 0)):toBe(false)
			t.expect(pd:addFragments(player, "poder", -1)):toBe(false)
		end)
	end)

	t.describe("PlayerData gravação importante (folga de 7 s)", function()
		t.it("dentro da folga espera; o step grava quando passa", function()
			local pd, player, store, clock = setup({ poder = 5 })
			pd:applyRoll(player, "poder", entry("u1"), 1) -- grava na hora (t = 100)
			t.expect(saves(store)):toBe(1)
			clock.now = 103
			pd:applyRoll(player, "poder", entry("u2"), 2)
			t.expect(saves(store)):toBe(1)
			clock.now = 106
			pd:step()
			t.expect(saves(store)):toBe(1)
			clock.now = 107
			pd:step()
			t.expect(saves(store)):toBe(2)
			t.expect(#store.saved[`{PlayerDataConfig.keyPrefix}1`].ownedPowers):toBe(2)
			pd:step()
			t.expect(saves(store)):toBe(2)
		end)

		t.it("vários pedidos dentro da folga viram uma gravação só", function()
			local pd, player, store, clock = setup({ poder = 9 })
			pd:applyRoll(player, "poder", entry("u1"), 1)
			clock.now = 101
			pd:applyRoll(player, "poder", entry("u2"), 2)
			pd:applyRoll(player, "poder", entry("u3"), 3)
			clock.now = 108
			pd:step()
			t.expect(saves(store)):toBe(2)
		end)
	end)
end
