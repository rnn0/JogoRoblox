--!strict
-- PlayerData creates, loads and validates the record (story dados-do-jogador/001, ADR-0002).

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

local USER_ID = 123
local KEY = `{PlayerDataConfig.keyPrefix}{USER_ID}`
local KNOWN_POWERS = { espirito_punho = true, espirito_tempo = true, broca_espiral = true, broca_nucleo = true }
local KNOWN_RARITIES = { comum = true, raro = true, epico = true, lendario = true, insano = true }

type Setup = {
	playerData: PlayerData.PlayerData,
	store: FakeStore.FakeStore,
	player: Player,
	logs: { string },
	kicks: { string },
	catalogCalls: { string },
}

local function newPlayer(): Player
	return ({ UserId = USER_ID, Name = "Tester" } :: any) :: Player
end

-- A version-1 record as a server would have saved it, with `powers` owned.
local function savedRecord(powers: { any }): { [string]: any }
	local record = Schema.template()
	record.ownedPowers = powers
	return record
end

local function power(uid: string, powerId: string, rarityId: string): { [string]: any }
	return { uid = uid, powerId = powerId, rarityId = rarityId, obtainedAt = 1765000000, fromPaid = false }
end

local function setup(saved: { [string]: any }?, extra: { [string]: any }?): Setup
	local logs: { string } = {}
	local catalogCalls: { string } = {}
	local store = FakeStore.new(Schema.template(), saved)
	local kicks: { string } = {}
	local deps: any = {
		store = store,
		catalog = {
			isKnownPower = function(id: string): boolean
				table.insert(catalogCalls, `power:{id}`)
				return KNOWN_POWERS[id] == true
			end,
			isKnownRarity = function(id: string): boolean
				table.insert(catalogCalls, `rarity:{id}`)
				return KNOWN_RARITIES[id] == true
			end,
		},
		clock = function()
			return 0
		end,
		config = PlayerDataConfig,
		log = function(message: string)
			table.insert(logs, message)
		end,
		kick = function(_player: Player, message: string)
			table.insert(kicks, message)
		end,
	}
	if extra then
		for key, value in extra do
			deps[key] = value
		end
	end
	return {
		playerData = PlayerData.new(deps),
		store = store,
		player = newPlayer(),
		logs = logs,
		kicks = kicks,
		catalogCalls = catalogCalls,
	}
end

local function contains(list: { string }, needle: string): boolean
	for _, item in list do
		if string.find(item, needle, 1, true) then
			return true
		end
	end
	return false
end

return function(t: TestKit.Kit)
	t.describe("PlayerData criar", function()
		t.it(
			"jogador sem registro recebe nível 1, 0 MultiChips, 1 Fragmento de Poder, nenhum poder, versão 1",
			function()
				local s = setup()

				local state = s.playerData:loadAsync(s.player)

				local view = s.playerData:getView(s.player) :: any
				t.expect(state):toBe("Loaded")
				t.expect(view.level):toBe(1)
				t.expect(view.currency):toBe(0)
				t.expect(view.fragments.poder):toBe(1)
				t.expect(#view.ownedPowers):toBe(0)
				t.expect(view.schemaVersion):toBe(1)
			end
		)

		t.it("usa a chave player_<UserId> e liga o UserId ao registro", function()
			local s = setup()

			s.playerData:loadAsync(s.player)

			t.expect(s.store.requestedKeys[1]):toBe(KEY)
			t.expect((s.store.lastProfile :: any).userIds[1]):toBe(USER_ID)
		end)
	end)

	t.describe("PlayerData carregar", function()
		t.it("3 poderes e a maestria voltam iguais depois de sair e entrar", function()
			local powers = {
				power("u1", "espirito_punho", "insano"),
				power("u2", "broca_espiral", "comum"),
				power("u3", "espirito_tempo", "raro"),
			}
			local record = savedRecord(powers)
			record.mastery = { espirito_punho = { level = 4, xp = 120, awakened = 0 } }
			local s = setup({ [KEY] = record })

			s.playerData:loadAsync(s.player)
			s.playerData:release(s.player)
			s.playerData:loadAsync(s.player)

			local view = s.playerData:getView(s.player) :: any
			t.expect(#view.ownedPowers):toBe(3)
			for i, expected in powers do
				t.expect(view.ownedPowers[i].uid):toBe(expected.uid)
				t.expect(view.ownedPowers[i].powerId):toBe(expected.powerId)
				t.expect(view.ownedPowers[i].rarityId):toBe(expected.rarityId)
			end
			t.expect(view.mastery):toEqual(record.mastery)
		end)

		t.it("sair grava e solta o registro", function()
			local s = setup()
			s.playerData:loadAsync(s.player)

			s.playerData:release(s.player)

			t.expect(s.store.saved[KEY] ~= nil):toBe(true)
			t.expect((s.store.lastProfile :: any).active):toBe(false)
			t.expect(s.playerData:getState(s.player)):toBe(nil)
		end)

		t.it("mais poderes que powerStorageCap: nada é apagado", function()
			local powers = {}
			for i = 1, PlayerDataConfig.powerStorageCap + 5 do
				table.insert(powers, power(`u{i}`, "broca_nucleo", "comum"))
			end
			local s = setup({ [KEY] = savedRecord(powers) })

			s.playerData:loadAsync(s.player)

			t.expect(#(s.playerData:getView(s.player) :: any).ownedPowers):toBe(PlayerDataConfig.powerStorageCap + 5)
		end)

		t.it("o jogador que sai durante o carregamento não fica com sessão", function()
			local s = setup()
			s.store.beforeAnswer = function()
				s.playerData:release(s.player)
			end

			local state = s.playerData:loadAsync(s.player)

			t.expect(state):toBe("Leaving")
			t.expect(s.playerData:getState(s.player)):toBe(nil)
		end)
	end)

	t.describe("PlayerData validar", function()
		t.it("currency −50 vira 0", function()
			local record = savedRecord({})
			record.currency = -50
			local s = setup({ [KEY] = record })

			s.playerData:loadAsync(s.player)

			t.expect((s.playerData:getView(s.player) :: any).currency):toBe(0)
		end)

		t.it("números negativos dentro de tabelas também viram 0", function()
			local record = savedRecord({})
			record.fragments.mundo_broca = -3
			local s = setup({ [KEY] = record })

			s.playerData:loadAsync(s.player)

			t.expect((s.playerData:getView(s.player) :: any).fragments.mundo_broca):toBe(0)
		end)

		t.it("schemaVersion faltando é tratado como 1 e vai para o log", function()
			local record = savedRecord({})
			record.schemaVersion = nil
			local s = setup({ [KEY] = record })

			local state = s.playerData:loadAsync(s.player)

			t.expect(state):toBe("Loaded")
			t.expect((s.playerData:getView(s.player) :: any).schemaVersion):toBe(1)
			t.expect(contains(s.logs, "schemaVersion")):toBe(true)
		end)

		t.it("confere cada powerId e rarityId no catálogo e guarda o desconhecido", function()
			local record = savedRecord({
				power("u1", "espirito_punho", "comum"),
				power("u2", "poder_que_saiu", "raridade_velha"),
			})
			local s = setup({ [KEY] = record })

			s.playerData:loadAsync(s.player)

			t.expect(contains(s.catalogCalls, "power:espirito_punho")):toBe(true)
			t.expect(contains(s.catalogCalls, "rarity:comum")):toBe(true)
			t.expect(contains(s.catalogCalls, "power:poder_que_saiu")):toBe(true)
			t.expect(contains(s.catalogCalls, "rarity:raridade_velha")):toBe(true)
			t.expect(contains(s.logs, "poder_que_saiu")):toBe(true)
			t.expect(#(s.playerData:getView(s.player) :: any).ownedPowers):toBe(2)
		end)

		t.it("ownedPowers estragado não trava o carregamento e não é apagado", function()
			local listaEstragada = savedRecord({ 5 :: any, power("u1", "espirito_punho", "raro") })
			local naoLista = savedRecord({})
			naoLista.ownedPowers = "x"
			local a = setup({ [KEY] = listaEstragada })
			local b = setup({ [KEY] = naoLista })

			local stateA = a.playerData:loadAsync(a.player)
			local stateB = b.playerData:loadAsync(b.player)

			t.expect(stateA):toBe("Loaded")
			t.expect(stateB):toBe("Loaded")
			t.expect(#(a.playerData:getView(a.player) :: any).ownedPowers):toBe(2)
			t.expect((b.playerData:getView(b.player) :: any).ownedPowers):toBe("x")
			t.expect(#a.logs):toBe(1)
			t.expect(#b.logs):toBe(1)
		end)

		t.it("campo novo do modelo que falta num registro antigo é preenchido", function()
			local record = savedRecord({})
			record.stats = nil
			local s = setup({ [KEY] = record })

			s.playerData:loadAsync(s.player)

			t.expect((s.playerData:getView(s.player) :: any).stats.powersRolled):toBe(0)
		end)
	end)

	t.describe("PlayerData migrações", function()
		t.it("aplica as migrações em ordem até a versão atual", function()
			local order: { number } = {}
			local steps = {
				[1] = function(data: any)
					table.insert(order, 1)
					data.campoDaV2 = true
				end,
				[2] = function(data: any)
					table.insert(order, 2)
					data.campoDaV3 = data.campoDaV2
				end,
			}
			local s = setup({ [KEY] = savedRecord({}) }, { migrations = steps, currentVersion = 3 })

			s.playerData:loadAsync(s.player)

			local view = s.playerData:getView(s.player) :: any
			t.expect(order):toEqual({ 1, 2 })
			t.expect(view.schemaVersion):toBe(3)
			t.expect(view.campoDaV3):toBe(true)
		end)

		t.it("migração com erro volta o registro como estava e termina em Failed", function()
			local steps = {
				[1] = function(data: any)
					data.currency = "metade"
					error("bug na migração")
				end,
			}
			local record = savedRecord({ power("u1", "espirito_punho", "raro") })
			record.currency = 40
			local s = setup({ [KEY] = record }, { migrations = steps, currentVersion = 2 })

			local state = s.playerData:loadAsync(s.player)
			s.playerData:release(s.player)

			local saved = s.store.saved[KEY]
			t.expect(state):toBe("Failed")
			t.expect(saved.currency):toBe(40)
			t.expect(saved.schemaVersion):toBe(1)
			t.expect(#saved.ownedPowers):toBe(1)
			t.expect(#s.logs > 0):toBe(true)
			t.expect(#s.kicks):toBe(1)
		end)

		t.it("registro de versão mais nova fica Somente leitura e não é mexido", function()
			local record = savedRecord({})
			record.schemaVersion = 2
			record.currency = -5
			record.stats = nil
			local s = setup({ [KEY] = record })

			local state = s.playerData:loadAsync(s.player)

			local view = s.playerData:getView(s.player) :: any
			t.expect(state):toBe("ReadOnly")
			t.expect(view.currency):toBe(-5)
			t.expect(view.stats):toBe(nil)
		end)
	end)

	t.describe("PlayerData cópia de leitura", function()
		t.it("a cópia é congelada e não é a tabela salva", function()
			local s = setup()
			s.playerData:loadAsync(s.player)

			local view = s.playerData:getView(s.player) :: any

			t.expect(table.isfrozen(view)):toBe(true)
			t.expect(table.isfrozen(view.fragments)):toBe(true)
			t.expect(view ~= (s.store.lastProfile :: any).Data):toBe(true)
			t.expect(function()
				view.currency = 999
			end):toThrow()
		end)

		t.it("Changed avisa com a cópia quando o jogador carrega", function()
			local s = setup()
			local seen: { any } = {}
			s.playerData.Changed:Connect(function(player: Player, view: any)
				table.insert(seen, { player = player, level = view.level })
			end)

			s.playerData:loadAsync(s.player)

			t.expect(#seen):toBe(1)
			t.expect(seen[1].player):toBe(s.player)
			t.expect(seen[1].level):toBe(1)
		end)
	end)
end
