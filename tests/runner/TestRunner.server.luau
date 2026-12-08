--!strict
--[[
	Test place entry point (test.project.json only, ADR-0006).
	Finds every ModuleScript under ServerStorage.Tests whose name ends in
	".spec", runs them with TestKit and prints "[Testes] N ok, M falharam".
]]

local ServerStorage = game:GetService("ServerStorage")

local testsRoot = ServerStorage:WaitForChild("Tests")
local TestKit = require(testsRoot:WaitForChild("TestKit"))

local modules: { ModuleScript } = {}
for _, descendant in testsRoot:GetDescendants() do
	if descendant:IsA("ModuleScript") and string.sub(descendant.Name, -5) == ".spec" then
		table.insert(modules, descendant)
	end
end
table.sort(modules, function(a: ModuleScript, b: ModuleScript): boolean
	return a:GetFullName() < b:GetFullName()
end)

local passed, failed, failures = TestKit.run(modules)

for _, line in failures do
	warn(`[Testes] FALHOU: {line}`)
end
print(`[Testes] {passed} ok, {failed} falharam ({#modules} arquivos de teste)`)
