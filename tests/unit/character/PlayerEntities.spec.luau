--!strict
-- PlayerEntities: the character enters the combat systems (story personagem-e-controles/003).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Server = ServerScriptService:WaitForChild("Server")
local PlayerEntities = require(Server:WaitForChild("Character"):WaitForChild("PlayerEntities"))
local Health = require(Server:WaitForChild("Combat"):WaitForChild("Health"))
local CombatState = require(Server:WaitForChild("Combat"):WaitForChild("CombatState"))
local CombatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Combat"))

local function setup(level: number)
	local clock = { now = 50 }
	local getClock = function(): number
		return clock.now
	end
	local health = Health.new({ config = CombatConfig, clock = getClock, mirror = function() end })
	local combatState = CombatState.new({ config = CombatConfig, clock = getClock, attrWriter = function() end })
	local log: { string } = {}
	local entities = PlayerEntities.new({
		config = CombatConfig,
		clock = getClock,
		health = health,
		combatState = combatState,
		maxHpFor = function(_player)
			return Health.maxHpForLevel(level, CombatConfig)
		end,
		bindModel = function(id: number, model: Instance?)
			table.insert(log, `bind{id}:{if model then "model" else "nil"}`)
		end,
		configureCharacter = function()
			table.insert(log, "configure")
		end,
	})
	return entities, health, combatState, clock, log
end

return function(t: TestKit.Kit)
	t.describe("PlayerEntities", function()
		t.it("personagem novo entra com vida cheia pelo nível, livre e protegido por 1 s", function()
			local entities, health, combatState, clock, log = setup(3)
			entities:onCharacter({ UserId = 7 }, Instance.new("Model"))
			local hp, maxHp = health:get(7)
			t.expect(maxHp):toBe(116) -- 100 + 8 * (3 - 1)
			t.expect(hp):toBe(116)
			t.expect(combatState:get(7)):toBe("Free")
			t.expect((combatState:effect(7, "spawnProtect"))):toBe(true)
			clock.now += 1
			t.expect((combatState:effect(7, "spawnProtect"))):toBe(false)
			t.expect(log[1]):toBe("configure")
			t.expect(log[2]):toBe("bind7:model")
		end)

		t.it("renascer depois de morto devolve vida cheia e estado livre", function()
			local entities, health, combatState = setup(1)
			entities:onCharacter({ UserId = 7 }, Instance.new("Model"))
			health:subtract(7, 500)
			combatState:setState(7, "Dead")
			t.expect((health:get(7))):toBe(0)
			entities:onCharacter({ UserId = 7 }, Instance.new("Model"))
			t.expect((health:get(7))):toBe(100)
			t.expect(combatState:get(7)):toBe("Free")
		end)

		t.it("a vida do jogador regenera (registrada com regeneração)", function()
			local entities, health = setup(1)
			entities:onCharacter({ UserId = 7 }, Instance.new("Model"))
			health:subtract(7, 50)
			health:stepRegen(50 + CombatConfig.regenDelay + 1)
			health:stepRegen(50 + CombatConfig.regenDelay + 2)
			t.expect((health:get(7)) > 50):toBe(true)
		end)

		t.it("ao sair, esquece vida, estado e modelo", function()
			local entities, health, combatState, _, log = setup(1)
			entities:onCharacter({ UserId = 7 }, Instance.new("Model"))
			combatState:setState(7, "Dead")
			entities:onLeaving({ UserId = 7 })
			t.expect(select(2, health:get(7))):toBe(0)
			t.expect(combatState:get(7)):toBe("Free")
			t.expect(log[#log]):toBe("bind7:nil")
		end)
	end)
end
