--!strict
-- PlayerData: load failures and a session taken by another server
-- (story dados-do-jogador/002, ADR-0002 §3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Tests = ServerStorage:WaitForChild("Tests")
local TestKit = require(Tests:WaitForChild("TestKit"))
local FakeStore = require(Tests:WaitForChild("unit"):WaitForChild("data"):WaitForChild("FakeStore"))
local Data = ServerScriptService:WaitForChild("Server"):WaitForChild("Data")
local PlayerData = require(Data:WaitForChild("PlayerData"))
local Schema = require(Data:WaitForChild("Schema"))
local PlayerDataConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlayerData"))

local USER_ID = 4242

local function newPlayer(): Player
	return ({ UserId = USER_ID, Name = "Tester" } :: any) :: Player
end

type Kick = { message: string }

local function setup()
	local kicks: { Kick } = {}
	local now = 0
	local store = FakeStore.new(Schema.template(), nil)
	local playerData = PlayerData.new({
		store = store :: any,
		catalog = {
			isKnownPower = function(): boolean
				return true
			end,
			isKnownRarity = function(): boolean
				return true
			end,
		},
		clock = function()
			return now
		end,
		config = PlayerDataConfig,
		log = function() end,
		kick = function(_player: Player, message: string)
			table.insert(kicks, { message = message })
		end,
	})
	return {
		playerData = playerData,
		store = store,
		kicks = kicks,
		player = newPlayer(),
		advance = function(seconds: number)
			now += seconds
		end,
	}
end

return function(t: TestKit.Kit)
	t.describe("PlayerData falhas ao carregar", function()
		t.it("StartSessionAsync devolvendo nil: Failed, kick com a mensagem da regra 8 e nada gravado", function()
			local s = setup()
			-- A store that cannot open the session answers nil at once.
			s.store.beforeAnswer = function(_cancel)
				s.advance(PlayerDataConfig.loadTimeout)
			end

			local state = s.playerData:loadAsync(s.player)

			t.expect(state):toBe("Failed")
			t.expect(s.playerData:getState(s.player)):toBe("Failed")
			t.expect(#s.kicks):toBe(1)
			t.expect(s.kicks[1].message):toBe("Não conseguimos carregar seus dados. Tente entrar de novo.")
			t.expect((next(s.store.saved))):toBe(nil)
			t.expect(s.playerData:getView(s.player)):toBe(nil)
		end)

		t.it("um armazenamento mais lento que loadTimeout: Cancel devolve true e vale a regra 8", function()
			local s = setup()
			local cancelAnswers: { boolean } = {}
			s.store.beforeAnswer = function(cancel)
				table.insert(cancelAnswers, cancel())
				s.advance(PlayerDataConfig.loadTimeout - 1)
				table.insert(cancelAnswers, cancel())
				s.advance(1)
				table.insert(cancelAnswers, cancel())
			end

			local state = s.playerData:loadAsync(s.player)

			t.expect(cancelAnswers[1]):toBe(false)
			t.expect(cancelAnswers[2]):toBe(false)
			t.expect(cancelAnswers[3]):toBe(true)
			t.expect(state):toBe("Failed")
			t.expect(#s.kicks):toBe(1)
		end)

		t.it("carregamento normal não expulsa ninguém", function()
			local s = setup()

			local state = s.playerData:loadAsync(s.player)

			t.expect(state):toBe("Loaded")
			t.expect(#s.kicks):toBe(0)
		end)

		t.it("jogador que sai durante o carregamento não é expulso, e a sessão é liberada", function()
			local s = setup()
			s.store.beforeAnswer = function()
				s.playerData:release(s.player)
			end

			local state = s.playerData:loadAsync(s.player)

			t.expect(state):toBe("Leaving")
			t.expect(#s.kicks):toBe(0)
		end)
	end)

	t.describe("PlayerData sessão tomada por outro servidor", function()
		t.it("OnLastSave External: kick com a mensagem da regra 6 e nenhuma mudança aceita depois", function()
			local s = setup()
			s.playerData:loadAsync(s.player)
			local profile = s.store.lastProfile :: any

			profile:fireLastSave("External")

			t.expect(#s.kicks):toBe(1)
			t.expect(s.kicks[1].message):toBe("Seus dados foram abertos em outro servidor.")
			t.expect(s.playerData:getState(s.player)):toBe("Leaving")
			t.expect(s.playerData:getView(s.player)):toBe(nil)
		end)

		t.it("o kick sai uma vez só, mesmo que o aviso chegue de novo", function()
			local s = setup()
			s.playerData:loadAsync(s.player)
			local profile = s.store.lastProfile :: any

			profile:fireLastSave("External")
			profile:fireLastSave("External")

			t.expect(#s.kicks):toBe(1)
		end)

		t.it("Manual e Shutdown (saída normal) não expulsam", function()
			local s = setup()
			s.playerData:loadAsync(s.player)
			local profile = s.store.lastProfile :: any

			profile:fireLastSave("Manual")
			profile:fireLastSave("Shutdown")

			t.expect(#s.kicks):toBe(0)
			t.expect(s.playerData:getState(s.player)):toBe("Loaded")
		end)

		t.it("External depois que o jogador saiu não expulsa", function()
			local s = setup()
			s.playerData:loadAsync(s.player)
			local profile = s.store.lastProfile :: any
			s.playerData:release(s.player)

			profile:fireLastSave("External")

			t.expect(#s.kicks):toBe(0)
		end)
	end)
end
