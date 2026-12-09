# Testes

**Engine**: Roblox (live) + Luau `--!strict`, Rojo 7.7.0
**Framework de teste**: `TestKit` (nosso, em `tests/TestKit/`), decidido no ADR-0006
**Checagem automática**: `.github/workflows/tests.yml` (formato, lint, tipos e build)
**Montado em**: 2026-12-08

## Pastas

```
tests/
  TestKit/        # executor: describe, it, expect (toBe, toEqual, toBeNear, toBeTruthy, toThrow)
  runner/         # TestRunner.server.luau: só existe no lugar de teste
  unit/<sistema>/<Modulo>.spec.luau   # testes de módulos puros, espelham src/
  integration/<sistema>/              # o que precisa do Roblox de verdade (lugar publicado)
  smoke/          # lista dos caminhos críticos para o /smoke-check
```

```
production/qa/
  evidence/       # capturas de tela e assinaturas dos testes manuais
```

> Evidência manual (capturas, relatórios de playtest) fica em `production/qa/evidence/`, não em `tests/`.

## Rodar os testes (no PC, com Roblox Studio)

1. Uma vez: instalar o Rokit (github.com/rojo-rbx/rokit, instalador do Windows) e reabrir o terminal (ou o GitHub Desktop) para ele aparecer.
2. Uma vez: `rokit install` na pasta do projeto (instala rojo, selene, stylua e luau-lsp).
3. `rojo build test.project.json -o test.rbxlx` (o arquivo fica na raiz do projeto e fora do Git; o Rojo não cria pastas, então não use `build/` se ela não existir).
4. Abrir `test.rbxlx` no Studio e apertar **Run** (não precisa de Play com personagem).
5. O Output mostra `[Testes] N ok, M falharam (K arquivos de teste)`. Cada falha aparece antes, em amarelo, com `[Testes] FALHOU:`.

`0 arquivos de teste` não é aprovação: quer dizer que nenhum spec foi achado.

O lugar de teste marca `TestMode = true` no `ServerScriptService` e no `ReplicatedStorage`, então o `Main.server` e o `Main.client` saem sem iniciar o jogo. **Nunca** rode `rojo serve test.project.json` com o `place/Despertar.rbxl` aberto: os testes iriam junto na publicação.

## Escrever um teste

Arquivo `tests/unit/<sistema>/<Modulo>.spec.luau`, que devolve uma função:

```lua
--!strict
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local HitShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HitShapes"))

return function(t: TestKit.Kit)
	t.describe("circle", function()
		t.it("acerta um alvo dentro do raio", function()
			-- Arrange
			local center, radius = Vector3.zero, 5
			-- Act
			local hit = HitShapes.circle(center, radius, Vector3.new(3, 0, 0))
			-- Assert
			t.expect(hit):toBe(true)
		end)
	end)
end
```

Regras (`.claude/rules/test-standards.md`):
- O nome do `it` diz o cenário e o resultado esperado, em português simples.
- Arrange / Act / Assert claros.
- Nada de aleatório sem semente, nada de tempo real: injete `rng` e `clock`.
- Cada teste monta o próprio estado; sem DataStore, rede ou arquivo (use `FakeStore` e falsos).
- Teste de correção de bug: veja o teste falhar no código antigo antes de confiar nele.

## Tipo de história → evidência

| Tipo | Evidência exigida | Onde |
|---|---|---|
| Logic | Teste de unidade passando | `tests/unit/<sistema>/` |
| Integration | Teste de integração OU playtest documentado | `tests/integration/<sistema>/` ou `production/qa/evidence/` |
| Visual/Feel | Captura + ok do responsável | `production/qa/evidence/` |
| UI | Captura de cada tela mexida | `production/qa/evidence/` |
| Config/Data | Smoke check | `production/qa/smoke-*.md` |

## Checagem no GitHub

A cada push na `main` e em cada PR o GitHub roda, nesta ordem: `stylua --check`, `selene`, `luau-lsp analyze` (tipos, com o sourcemap do `test.project.json`) e `rojo build` dos dois projetos. Se falhar, o PR não entra.

**Os testes de unidade não rodam no GitHub no MVP** (precisam do Studio; exceção registrada no ADR-0006). Rode-os no Studio antes de fechar cada história. Reavaliar no Vertical Slice (ex.: rodar os specs puros com Lune).
