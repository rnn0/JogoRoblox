--!strict
-- Seed spec: proves the runner finds specs and that TestKit's own matchers work.

local ServerStorage = game:GetService("ServerStorage")
local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))

return function(t: TestKit.Kit)
	t.describe("deepEqual", function()
		t.it("trata tabelas com as mesmas chaves como iguais", function()
			t.expect(TestKit.deepEqual({ a = 1, b = { 2, 3 } }, { a = 1, b = { 2, 3 } })):toBeTruthy()
		end)

		t.it("acha diferença numa chave a mais", function()
			t.expect(TestKit.deepEqual({ a = 1 }, { a = 1, b = 2 })):toBe(false)
		end)
	end)

	t.describe("matchers", function()
		t.it("toBeNear aceita diferença menor que eps", function()
			t.expect(0.1 + 0.2):toBeNear(0.3)
		end)

		t.it("toThrow pega uma função que dá erro", function()
			t.expect(function()
				error("boom")
			end):toThrow()
		end)
	end)

	t.describe("runSpecs", function()
		t.it("conta um teste que passa e um que falha", function()
			local passed, failed, failures = TestKit.runSpecs({
				{
					name = "fake",
					spec = function(inner: TestKit.Kit)
						inner.it("passa", function() end)
						inner.it("falha", function()
							inner.expect(1):toBe(2)
						end)
					end,
				},
			})
			t.expect(passed):toBe(1)
			t.expect(failed):toBe(1)
			t.expect(#failures):toBe(1)
		end)
	end)
end
