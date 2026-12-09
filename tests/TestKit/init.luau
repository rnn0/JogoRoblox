--!strict
--[[
	TestKit: a small test runner for pure Luau modules (ADR-0006).

	Each spec is a ModuleScript named `<Module>.spec` that returns
	`function(t: TestKit.Kit)`. Inside it use `t.describe`, `t.it` and
	`t.expect`. `TestKit.run(specs)` runs every spec and returns the counts and
	the failure messages; it never throws.
]]

export type Expect = {
	toBe: (self: Expect, expected: any) -> (),
	toEqual: (self: Expect, expected: any) -> (),
	toBeNear: (self: Expect, expected: number, eps: number?) -> (),
	toBeTruthy: (self: Expect) -> (),
	toThrow: (self: Expect) -> (),
}

export type Kit = {
	describe: (name: string, body: () -> ()) -> (),
	it: (name: string, body: () -> ()) -> (),
	expect: (value: any) -> Expect,
}

export type Spec = (Kit) -> ()

local DEFAULT_EPS = 1e-6

-- pcall that always gives (ok, error message) even when the callee returns nothing.
local function protect(fn: (...any) -> ...any, ...: any): (boolean, any)
	local ok, err = pcall(fn, ...)
	return ok, err
end

local TestKit = {}

--[[
	Deep equality for tables (same keys, equal values), plain equality otherwise.
	NaN is equal to NaN here so tests can assert on it.
]]
local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) == "number" and type(b) == "number" then
		return a ~= a and b ~= b
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in a do
		if not deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
TestKit.deepEqual = deepEqual

local function show(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function fail(message: string): never
	error(message, 3)
end

--[[ Builds the `expect(value)` object; each matcher throws on failure. ]]
function TestKit.expect(value: any): Expect
	local self = {}

	function self.toBe(_: Expect, expected: any)
		if value ~= expected then
			fail(`expected {show(expected)}, got {show(value)}`)
		end
	end

	function self.toEqual(_: Expect, expected: any)
		if not deepEqual(value, expected) then
			fail(`expected tables to be equal (got {show(value)})`)
		end
	end

	function self.toBeNear(_: Expect, expected: number, eps: number?)
		local tolerance = eps or DEFAULT_EPS
		if type(value) ~= "number" or math.abs(value - expected) > tolerance then
			fail(`expected {show(expected)} ± {tolerance}, got {show(value)}`)
		end
	end

	function self.toBeTruthy(_: Expect)
		if not value then
			fail(`expected a truthy value, got {show(value)}`)
		end
	end

	function self.toThrow(_: Expect)
		if type(value) ~= "function" then
			fail("toThrow needs a function")
		end
		local ok = pcall(value)
		if ok then
			fail("expected the function to throw")
		end
	end

	return (self :: any) :: Expect
end

--[[
	Runs the given specs. `name` is shown in failure messages.
	Returns passed count, failed count and one line per failure.
]]
function TestKit.runSpecs(specs: { { name: string, spec: Spec } }): (number, number, { string })
	local passed, failed = 0, 0
	local failures: { string } = {}
	local prefix: { string } = {}

	local function fullName(name: string): string
		local parts = table.clone(prefix)
		table.insert(parts, name)
		return table.concat(parts, " › ")
	end

	local kit: Kit = {
		describe = function(name: string, body: () -> ())
			table.insert(prefix, name)
			local ok, err = protect(body)
			if not ok then
				failed += 1
				table.insert(failures, `{fullName("(describe)")}: {err}`)
			end
			table.remove(prefix)
		end,
		it = function(name: string, body: () -> ())
			local ok, err = protect(body)
			if ok then
				passed += 1
			else
				failed += 1
				table.insert(failures, `{fullName(name)}: {err}`)
			end
		end,
		expect = TestKit.expect,
	}

	for _, entry in specs do
		table.clear(prefix)
		table.insert(prefix, entry.name)
		local ok, err = protect(entry.spec, kit)
		if not ok then
			failed += 1
			table.insert(failures, `{entry.name}: spec crashed: {err}`)
		end
	end

	return passed, failed, failures
end

--[[
	Requires each spec ModuleScript and runs them all.
	A spec that does not return a function counts as one failure.
]]
function TestKit.run(modules: { ModuleScript }): (number, number, { string })
	local specs: { { name: string, spec: Spec } } = {}
	local loadFailures: { string } = {}

	for _, module in modules do
		local ok, result = pcall(require, module)
		if ok and type(result) == "function" then
			table.insert(specs, { name = module.Name, spec = result :: Spec })
		else
			table.insert(loadFailures, `{module:GetFullName()}: did not load as a spec function ({result})`)
		end
	end

	local passed, failed, failures = TestKit.runSpecs(specs)
	for _, line in loadFailures do
		table.insert(failures, line)
	end
	return passed, failed + #loadFailures, failures
end

return TestKit
