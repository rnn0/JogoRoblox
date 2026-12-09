--!strict
-- Format validators V (story rede-e-validacao/001, GDD rule 6, ADR-0003 §2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local V = require(Shared:WaitForChild("Net"):WaitForChild("Validators"))
local NetConfig = require(Shared:WaitForChild("Config"):WaitForChild("Net"))

local NAN = 0 / 0
local INF = math.huge

local function accepts(validator: V.Validator, value: any): boolean
	local ok = validator(value)
	return ok
end

return function(t: TestKit.Kit)
	t.describe("V.unitVector", function()
		t.it("aceita um vetor de tamanho 1 e devolve normalizado", function()
			local ok, clean = V.unitVector(Vector3.new(0, 0, -1))
			t.expect(ok):toBe(true)
			t.expect(clean.Magnitude):toBeNear(1, 1e-6)
		end)

		t.it("aceita os limites exatos 0,9 e 1,1 e normaliza", function()
			local okLow, cleanLow = V.unitVector(Vector3.new(NetConfig.unitLengthMin, 0, 0))
			local okHigh = V.unitVector(Vector3.new(0, NetConfig.unitLengthMax, 0))
			t.expect(okLow):toBe(true)
			t.expect(okHigh):toBe(true)
			t.expect(cleanLow.X):toBeNear(1, 1e-6)
		end)

		t.it("recusa 0,89 e 1,11", function()
			t.expect(accepts(V.unitVector, Vector3.new(0.89, 0, 0))):toBe(false)
			t.expect(accepts(V.unitVector, Vector3.new(1.11, 0, 0))):toBe(false)
		end)

		t.it("recusa tamanho 50", function()
			t.expect(accepts(V.unitVector, Vector3.new(50, 0, 0))):toBe(false)
		end)

		t.it("recusa NaN e infinito em qualquer eixo", function()
			t.expect(accepts(V.unitVector, Vector3.new(NAN, 0, 0))):toBe(false)
			t.expect(accepts(V.unitVector, Vector3.new(0, INF, 0))):toBe(false)
			t.expect(accepts(V.unitVector, Vector3.new(0, 0, -INF))):toBe(false)
		end)

		t.it("recusa o que não é Vector3: string, número, tabela, nil", function()
			t.expect(accepts(V.unitVector, "1,0,0")):toBe(false)
			t.expect(accepts(V.unitVector, 1)):toBe(false)
			t.expect(accepts(V.unitVector, { X = 1, Y = 0, Z = 0, Magnitude = 1 })):toBe(false)
			t.expect(accepts(V.unitVector, nil)):toBe(false)
		end)
	end)

	t.describe("V.position", function()
		t.it("aceita uma posição dentro do mundo", function()
			t.expect(accepts(V.position, Vector3.new(120, 5, -300))):toBe(true)
		end)

		t.it("recusa um eixo além de worldBound", function()
			t.expect(accepts(V.position, Vector3.new(NetConfig.worldBound + 1, 0, 0))):toBe(false)
		end)

		t.it("recusa NaN e tipo errado", function()
			t.expect(accepts(V.position, Vector3.new(NAN, 0, 0))):toBe(false)
			t.expect(accepts(V.position, { 0, 0, 0 })):toBe(false)
		end)
	end)

	t.describe("V.serverTime", function()
		t.it("aceita um número finito", function()
			t.expect(accepts(V.serverTime, 1733750000.25)):toBe(true)
		end)

		t.it("recusa NaN, infinito, string e tabela", function()
			t.expect(accepts(V.serverTime, NAN)):toBe(false)
			t.expect(accepts(V.serverTime, INF)):toBe(false)
			t.expect(accepts(V.serverTime, "10")):toBe(false)
			t.expect(accepts(V.serverTime, { 10 })):toBe(false)
		end)
	end)

	t.describe("V.enum", function()
		local slot = V.enum({ "Q", "E", "R" })

		t.it("aceita Q, E e R", function()
			t.expect(accepts(slot, "Q")):toBe(true)
			t.expect(accepts(slot, "E")):toBe(true)
			t.expect(accepts(slot, "R")):toBe(true)
		end)

		t.it("recusa X, minúscula e número", function()
			t.expect(accepts(slot, "X")):toBe(false)
			t.expect(accepts(slot, "q")):toBe(false)
			t.expect(accepts(slot, 1)):toBe(false)
		end)
	end)

	t.describe("V.idIn", function()
		local fragment = V.idIn({ "comum", "mundo_espirito" })

		t.it("aceita um id da lista", function()
			t.expect(accepts(fragment, "mundo_espirito")):toBe(true)
		end)

		t.it("recusa um id que não está na lista", function()
			t.expect(accepts(fragment, "mundo_inventado")):toBe(false)
		end)

		t.it("recusa string longa demais e tabela", function()
			t.expect(accepts(fragment, string.rep("a", NetConfig.maxIdLength + 1))):toBe(false)
			t.expect(accepts(fragment, { "comum" })):toBe(false)
		end)
	end)

	t.describe("V.id e V.uid", function()
		t.it("aceitam letras, números, _ e -", function()
			t.expect(accepts(V.id, "quest_duda-1")):toBe(true)
			t.expect(accepts(V.uid, "a1B2-c3_d4")):toBe(true)
		end)

		t.it("recusam espaço, vazio e string longa demais", function()
			t.expect(accepts(V.id, "quest duda")):toBe(false)
			t.expect(accepts(V.uid, "")):toBe(false)
			t.expect(accepts(V.uid, string.rep("a", NetConfig.maxUidLength + 1))):toBe(false)
		end)
	end)

	t.describe("V.int", function()
		local slotIndex = V.int(1, 3)

		t.it("aceita inteiros na faixa, inclusive as pontas", function()
			t.expect(accepts(slotIndex, 1)):toBe(true)
			t.expect(accepts(slotIndex, 3)):toBe(true)
		end)

		t.it("recusa fração, fora da faixa, NaN e string", function()
			t.expect(accepts(slotIndex, 1.5)):toBe(false)
			t.expect(accepts(slotIndex, 0)):toBe(false)
			t.expect(accepts(slotIndex, 4)):toBe(false)
			t.expect(accepts(slotIndex, NAN)):toBe(false)
			t.expect(accepts(slotIndex, "2")):toBe(false)
		end)
	end)
end
