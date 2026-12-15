# Modelos etapa 1: como ver no Studio

Os modelos são montados em código (`src/shared/Models/`, dados em `src/shared/Config/Models.luau`).
Para ver todos lado a lado:

1. `rojo serve` na raiz do projeto e conectar o plugin do Rojo no Studio (ou abrir um lugar construído com `rojo build default.project.json`).
2. Abrir a **barra de comandos** (View > Command Bar) e colar:

```lua
local S = game.ReplicatedStorage.Shared
local M = require(S.Config.Models)
local B = require(S.Models.ModelBuilder)
local x = 0
for _, spec in M.models do
	local m = B.build(spec, M.palette)
	m:PivotTo(CFrame.new(x, 12, 0))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.Anchored = true end
	end
	m.Parent = workspace
	x += 12
	local s = B.stats(spec, M.triEstimate)
	print(spec.id, s.parts, "partes", s.neon, "neon", s.tris, "tris est.", s.extent)
end
```

3. Enquadrar a câmera nos modelos (frente = -Z, então olhe de -Z para +Z) e salvar a captura aqui como `modelos-etapa1.png`.
4. Em Stats (Shift+Alt+F2? ou Studio > View > Stats) conferir os triângulos reais e me passar, para corrigir `triEstimate`.

Status: captura ainda NÃO feita (precisa do Studio); sem ela a etapa 1 não fecha.
