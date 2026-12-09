--!strict
-- TokenBucket (story rede-e-validacao/002, GDD formula 1). The clock is a number
-- passed in, never the real time.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local TokenBucket = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Net"):WaitForChild("TokenBucket"))

-- The M1 bucket from the GDD example (Config/Net rates.M1).
local M1_SIZE = 4
local M1_RATE = 5

return function(t: TestKit.Kit)
	t.describe("TokenBucket", function()
		t.it("balde cheio deixa passar bucketSize pedidos de uma vez e depois barra", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 0)
			local passed = 0
			for _ = 1, 10 do
				if bucket:take(0) then
					passed += 1
				end
			end
			t.expect(passed):toBe(M1_SIZE)
		end)

		t.it("100 pedidos espalhados em 1 s: passam no máximo 4 + 5 = 9", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 0)
			local passed = 0
			for i = 1, 100 do
				if bucket:take(i / 100) then
					passed += 1
				end
			end
			-- The bucket is full at the start, so the first 0.01 s of refill is lost: 8.
			t.expect(passed <= 9):toBe(true)
			t.expect(passed >= 8):toBe(true)
		end)

		t.it("balde vazio: 0,6 s depois passam exatamente 3 (5/s x 0,6 s)", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 0)
			for _ = 1, M1_SIZE do
				bucket:take(0)
			end
			local passed = 0
			for _ = 1, 10 do
				if bucket:take(0.6) then
					passed += 1
				end
			end
			t.expect(passed):toBe(3)
		end)

		t.it("repõe fichas com o tempo e nunca passa de bucketSize", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 0)
			for _ = 1, M1_SIZE do
				bucket:take(0)
			end
			t.expect(bucket:tokens(0.2)):toBeNear(1, 1e-9)
			t.expect(bucket:tokens(60)):toBe(M1_SIZE)
		end)

		t.it("salto grande do relógio (servidor lento) só enche o balde", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 0)
			for _ = 1, M1_SIZE do
				bucket:take(0)
			end
			t.expect(bucket:take(1000)):toBe(true)
			t.expect(bucket:tokens(1000)):toBe(M1_SIZE - 1)
		end)

		t.it("relógio que volta não cria fichas", function()
			local bucket = TokenBucket.new(M1_SIZE, M1_RATE, 10)
			for _ = 1, M1_SIZE do
				bucket:take(10)
			end
			t.expect(bucket:take(5)):toBe(false)
			t.expect(bucket:tokens(10)):toBe(0)
		end)
	end)
end
