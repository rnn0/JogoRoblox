--!strict
-- Health: max HP, regeneration and the screen mirror (story combate/003, ADR-0007 §1).
-- Clock and mirror are injected; the Humanoid is a fake that records its writes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Health = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("Health"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Combat"))

local ID = 1
local EPS = 1e-6

-- A Health whose clock is `clock.now`; `mirrored` holds the last mirror call.
local function newHealth()
	local clock = { now = 0 }
	local mirrored = { count = 0, hp = -1, maxHp = -1 }
	local health = Health.new({
		config = Config,
		clock = function(): number
			return clock.now
		end,
		mirror = function(_id: number, hp: number, maxHp: number)
			mirrored.count += 1
			mirrored.hp = hp
			mirrored.maxHp = maxHp
		end,
	})
	return health, clock, mirrored
end

-- A player at 172 max HP (level 10) brought to `hp` by damage at time `damagedAt`.
local function damagedPlayer(hp: number, damagedAt: number)
	local health, clock, mirrored = newHealth()
	health:register(ID, Health.maxHpForLevel(10, Config), true)
	clock.now = damagedAt
	health:subtract(ID, 172 - hp)
	return health, clock, mirrored
end

-- A fake model and Humanoid that record the order of writes.
local function fakeTarget()
	local writes: { string } = {}
	local attributes: { [string]: any } = {}
	local model = {
		SetAttribute = function(_self: any, name: string, value: any)
			attributes[name] = value
			table.insert(writes, "attr:" .. name)
		end,
	}
	local values: { [string]: any } = {}
	local humanoid = setmetatable({}, {
		__newindex = function(_t: any, key: string, value: any)
			values[key] = value
			table.insert(writes, key)
		end,
	})
	return (model :: any) :: Model, (humanoid :: any) :: Humanoid, writes, attributes, values
end

local function indexOf(list: { string }, item: string): number
	return table.find(list, item) or -1
end

return function(t: TestKit.Kit)
	t.describe("Health.maxHpForLevel", function()
		t.it("nível 1 = 100, nível 10 = 172", function()
			t.expect(Health.maxHpForLevel(1, Config)):toBe(100)
			t.expect(Health.maxHpForLevel(10, Config)):toBe(172)
		end)
	end)

	t.describe("Health.stepRegen", function()
		t.it("6 s sem dano com 50/172: em 1 s sobe ~6,9 (4% de 172)", function()
			local health = damagedPlayer(50, 0)
			health:stepRegen(6)
			health:stepRegen(7)
			t.expect((health:get(ID))):toBeNear(50 + 0.04 * 172, EPS)
		end)

		t.it("dano a 5,9 s antes reinicia a espera: não regenera", function()
			local health, clock = damagedPlayer(50, 0)
			clock.now = 1.1
			health:subtract(ID, 0)
			health:stepRegen(6)
			health:stepRegen(7) -- 5,9 s depois do último dano
			t.expect((health:get(ID))):toBe(50)
		end)

		t.it("não passa da vida máxima", function()
			local health = damagedPlayer(170, 0)
			health:stepRegen(10)
			health:stepRegen(20)
			local hp, maxHp = health:get(ID)
			t.expect(hp):toBe(maxHp)
		end)

		t.it("inimigo (sem regenerates) e entidade morta não regeneram", function()
			local health, clock = newHealth()
			health:register(2, 120)
			health:register(3, 100, true)
			clock.now = 0
			health:subtract(2, 60)
			health:subtract(3, 100)
			health:stepRegen(10)
			health:stepRegen(20)
			t.expect((health:get(2))):toBe(60)
			t.expect((health:get(3))):toBe(0)
		end)

		t.it("o primeiro passo só começa a contar", function()
			local health = damagedPlayer(50, 0)
			health:stepRegen(100)
			t.expect((health:get(ID))):toBe(50)
		end)
	end)

	t.describe("Health.setMax", function()
		t.it("subir de nível enche a vida, cheia ou pela metade", function()
			local health = damagedPlayer(86, 0)
			health:setMax(ID, Health.maxHpForLevel(11, Config), true)
			local hp, maxHp = health:get(ID)
			t.expect(maxHp):toBe(180)
			t.expect(hp):toBe(180)
		end)

		t.it("sem refill a vida fica, limitada ao novo máximo", function()
			local health = damagedPlayer(150, 0)
			health:setMax(ID, 100, false)
			t.expect((health:get(ID))):toBe(100)
		end)
	end)

	t.describe("Health.subtract e heal", function()
		t.it("subtract não fica abaixo de 0 e avisa o espelho", function()
			local health, _clock, mirrored = newHealth()
			health:register(ID, 100, true)
			t.expect(health:subtract(ID, 250)):toBe(0)
			t.expect(mirrored.hp):toBe(0)
			t.expect(mirrored.maxHp):toBe(100)
		end)

		t.it("heal não cura quem está com vida 0", function()
			local health = newHealth()
			health:register(ID, 100, true)
			health:subtract(ID, 100)
			health:heal(ID, 50)
			t.expect((health:get(ID))):toBe(0)
		end)
	end)

	t.describe("Health.writeMirror", function()
		t.it("vida 0 com renascer pendente: Humanoid recebe 1, Hp recebe 0, MaxHealth antes de Health", function()
			local model, humanoid, writes, attributes, values = fakeTarget()
			Health.writeMirror(model, humanoid, 0, 172)
			t.expect(attributes.Hp):toBe(0)
			t.expect(attributes.MaxHp):toBe(172)
			t.expect(values.Health):toBe(1)
			t.expect(values.MaxHealth):toBe(172)
			t.expect(indexOf(writes, "MaxHealth") < indexOf(writes, "Health")):toBe(true)
		end)

		t.it("vida normal vai igual para o Humanoid", function()
			local model, humanoid, _writes, attributes, values = fakeTarget()
			Health.writeMirror(model, humanoid, 50, 172)
			t.expect(attributes.Hp):toBe(50)
			t.expect(values.Health):toBe(50)
		end)
	end)

	t.describe("Health espelho e NaN", function()
		t.it("regeneração manda ao espelho só os passos inteiros, arredondados para cima", function()
			local health, _clock, mirrored = damagedPlayer(50, 0)
			local before = mirrored.count
			health:stepRegen(6)
			for frame = 1, 60 do
				health:stepRegen(6 + frame / 60)
			end
			-- 1 s a 4% de 172 = +6,88: 50 → 56,88, mostrado 57, em 7 escritas e não 60
			t.expect(mirrored.hp):toBe(57)
			t.expect(mirrored.count - before):toBe(7)
		end)

		t.it("vida entre 0 e 1 aparece como 1, não como 0", function()
			local health, _clock, mirrored = newHealth()
			health:register(ID, 100, true)
			health:subtract(ID, 99.7)
			t.expect(mirrored.hp):toBe(1)
		end)

		t.it("dano ou cura NaN não mudam a vida", function()
			local health = damagedPlayer(50, 0)
			health:subtract(ID, 0 / 0)
			health:heal(ID, 0 / 0)
			t.expect((health:get(ID))):toBe(50)
		end)
	end)
end
