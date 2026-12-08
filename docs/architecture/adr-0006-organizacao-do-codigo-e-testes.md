# ADR-0006: Organização do código e testes

## Status
Accepted

> Aceito por Renan em 2026-12-08. A primeira história de código cria os dois `project.json`, o `TestKit`, o workflow e o `place/Despertar.rbxl` (ver Migration Plan).

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
Os ADRs 0001–0005 criaram vários módulos (`LagComp`, `RemoteGate`, `PlayerData`, `MovementGuard`, `PerfMonitor`...) sem dizer onde cada arquivo mora, como o jogo liga tudo e como os testes rodam. Decidido: um projeto Rojo na raiz com quatro pastas de código (`src/server`, `src/client`, `src/shared`, `src/packages`), **um único script de entrada** em cada lado que monta os módulos e roda o `Heartbeat` do jogo, o mapa feito no Studio num arquivo de lugar guardado no repositório, e testes de unidade `*.spec.luau` em `tests/` rodando num lugar de teste do Studio com um executor pequeno nosso (`TestKit`), mais uma checagem automática no GitHub (formato, lint, tipos e build).

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Core (projeto, build, testes) |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW — Rojo 7.x e `ModuleScript` são estáveis; MEDIUM só para as ferramentas de checagem (versões mudam) |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md` (Rojo 7.7.0), `rokit.toml`, `.claude/rules/luau-code.md`, `src/CLAUDE.md`, `prototypes/teste-lag-spike/` (o executor de testes do protótipo rodou 37 testes no Studio do Renan), [Jest Lua](https://github.com/jsdotlua/jest-lua), [Require-by-String](https://devforum.roblox.com/t/introducing-require-by-string/3405078) |
| **Post-Cutoff APIs Used** | Nenhuma. `require` por instância (`script.Parent.X`, `ReplicatedStorage.Shared.X`); não usamos `require` por texto ainda |
| **Verification Required** | (1) `rojo build default.project.json` e `rojo build test.project.json` funcionam no PC do Renan com o Rokit; (2) o lugar de teste roda os specs ao apertar Play e mostra "N ok, 0 falharam" no Output |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005 (Accepted: os módulos e caminhos que este ADR organiza) |
| **Enables** | Primeiras histórias de código (`/create-epics`, `/create-stories`), `/test-setup` |
| **Blocks** | Todo épico de código: nenhum arquivo em `src/` antes deste ADR ser Accepted |
| **Ordering Note** | Último ADR da lista do gate. Depois dele: `/architecture-review` numa sessão nova e `/create-control-manifest` |

## Context

### Problem Statement
Cada ADR citou caminhos soltos (`ReplicatedStorage/Shared/NetSchema`, `ServerStorage` para a ProfileStore, `ReplicatedStorage/Config/LagComp`), e o ADR-0005 exige um só `Heartbeat` de jogo. Sem uma estrutura fixa, cada história criaria seus próprios scripts, cada um com seu laço e seu jeito de pegar dependências, e os testes do protótipo (que rodam no início do servidor) iriam junto para o jogo. As regras do projeto também pedem testes para toda lógica e uma checagem automática a cada push.

### Constraints
- Renan está aprendendo Rojo, no Windows, com o Rokit já configurado (`rokit.toml`).
- O ambiente de nuvem não baixa binários nem compila Luau: o primeiro teste de verdade é sempre no Studio do Renan.
- O mapa é construído à mão no Studio (Área 1).
- Testes não podem precisar de 16 pessoas nem de internet.

### Requirements
- Um lugar para cada coisa, previsível para quem lê.
- Dependências injetadas (regra de código), para testar sem Roblox rodando.
- Testes fáceis de rodar no Studio e fora do jogo publicado.
- Alguma checagem automática no GitHub a cada push.

## Decision

### 1. Estrutura de pastas

```
default.project.json        jogo (código + pacotes)
test.project.json           jogo + tests/ + executor de testes
rokit.toml                  rojo, selene, stylua, luau-lsp (versões fixas)
selene.toml, stylua.toml    regras de lint e formato
place/Despertar.rbxl        lugar do Studio com o mapa (Rojo só sincroniza o código)
src/
  server/      → ServerScriptService.Server
    Main.server.luau        ÚNICO Script do servidor: monta tudo e roda o Heartbeat
    Net/        RemoteGate, Suspicion, Log                         (ADR-0003)
    Data/       PlayerData, migrações, FakeStore só nos testes    (ADR-0002)
    Combat/     LagComp, PositionHistory, RttEstimator, handlers   (ADR-0001)
    Movement/   MovementGuard                                      (ADR-0004)
    Enemies/    EnemyScheduler, PathQueue, IA                      (ADR-0005)
    Perf/       PerfMonitor, StressTest (só Studio)                (ADR-0005)
    Systems/    Roleta, Economia, Missões, Nível, Treino, Chefes
  client/      → StarterPlayer.StarterPlayerScripts.Client
    Main.client.luau        ÚNICO LocalScript: monta os controladores
    Input/, Hud/, Fx/, Camera/
  shared/      → ReplicatedStorage.Shared
    NetSchema.luau, Types.luau, HitShapes.luau
    Config/     LagComp, Net, Movement, Perf, Catalog, Economy... (só dados, nada secreto)
  packages/    → ServerStorage.Packages
    ProfileStore.luau + LICENSE                                    (ADR-0002)
tests/
  unit/<sistema>/<Modulo>.spec.luau      espelha src/
  integration/<sistema>/...              precisa de Roblox rodando (Studio)
  TestKit/     executor + describe/it/expect
  runner/TestRunner.server.luau          só no test.project.json, mapeado à parte em ServerScriptService
```

- Os nomes de pasta do ADR-0003 (`ReplicatedStorage/Shared/NetSchema`) e do ADR-0004 (`Shared/Config/Movement`) ficam como estão. Dois caminhos mudam: o exemplo do ADR-0001 (`ReplicatedStorage/Config/LagComp`) passa a ser `ReplicatedStorage/Shared/Config/LagComp`, e o `PlayerData` do ADR-0002 ("ServerStorage") passa a ser `ServerScriptService.Server.Data.PlayerData`. A ProfileStore continua em `ServerStorage.Packages`.
- **O Rojo apaga** o que for criado no Studio dentro das quatro pastas que ele controla (`Server`, `Client`, `Shared`, `Packages`). Nada deve ser criado à mão ali; o resto do lugar (mapa no `Workspace`, iluminação) fica intocado.
- `prototypes/` nunca é usado por `src/`; código útil de protótipo é **copiado** e revisado (ex.: `LagComp`, `HitShapes`).

### 2. Um script de entrada por lado
- `Main.server.luau` é a raiz de composição: cria `Log`, `PerfMonitor`, `PlayerData` (com a ProfileStore), `Suspicion`, `RemoteGate`, `MovementGuard`, `EnemyScheduler` e os sistemas, passando as dependências por parâmetro (`X.new(deps)`), registra os handlers e conecta **um** `Heartbeat` que chama os sistemas em ordem dentro de `PerfMonitor:measure` (ADR-0005).
- `Main.client.luau` faz o mesmo no cliente (entrada, HUD, efeitos, câmera).
- Todo o resto é `ModuleScript`. Nenhum outro `Script` ou `LocalScript` em `src/`.
- Módulos não pegam outros módulos de jogo por `require` global quando a dependência tem estado: recebem em `new(deps)`. `require` direto só para módulos sem estado (tipos, configuração, `HitShapes`, funções puras).

### 3. Mapa e lugar
- O mapa da Área 1 é feito no Studio e salvo em `place/Despertar.rbxl` no repositório. Para trabalhar: abrir esse arquivo no Studio e rodar `rojo serve` (o Rojo só mexe nas pastas do código; o mapa fica intocado).
- Publicar é pelo Studio (Arquivo → Publicar no Roblox) a partir desse lugar com o código sincronizado. Salvar o lugar guarda uma cópia do código; o `rojo serve` seguinte sobrescreve. **Nunca** rodar `rojo serve test.project.json` com o `Despertar.rbxl` aberto, senão os testes iriam junto na publicação.
- `rojo build default.project.json -o build/game.rbxlx` gera um lugar só com código, usado pela checagem automática (`build/` fica no `.gitignore`).

### 4. Testes
- **Executor:** `TestKit`, um módulo nosso pequeno (`describe`, `it`, `expect(x).toBe/toEqual/toBeNear/toBeTruthy/toThrow`), do mesmo tipo do que rodou no protótipo. Sem gerenciador de pacotes.
- **Specs:** `tests/unit/<sistema>/<Modulo>.spec.luau`, cada um devolve uma função que recebe o `TestKit`. Testam módulos puros com dependências falsas (relógio, armazenamento, raios, `PlayerLike` do ADR-0005). Seguem as regras de teste do projeto: sem aleatório sem semente, sem tempo real, cada teste monta o próprio estado.
- **Rodar no Studio:** `rojo build test.project.json -o build/test.rbxlx`, abrir e apertar **Run**. O `TestRunner` acha todos os `ModuleScript` com nome terminando em `.spec` (o Rojo tira o `.luau`), roda e imprime no Output `[Testes] N ok, M falharam` e a lista das falhas. O jogo publicado nunca contém `tests/` (só o `test.project.json` inclui).
- **O jogo não liga no lugar de teste:** o `test.project.json` põe o atributo `TestMode = true` no `ServerScriptService` (campo `$attributes` do Rojo 7), e o `Main.server.luau` e o `Main.client.luau` saem logo no início quando o veem. Assim ProfileStore, `Heartbeat` e remotes não rodam durante os specs.
- **Integração** (`tests/integration/`): o que precisa do Roblox de verdade roda no lugar **publicado** (`Despertar.rbxl`, com "Permitir acesso do Studio aos serviços de API" ligado), porque um lugar feito por `rojo build` não é publicado e o DataStore não funciona nele (a ProfileStore cairia no modo em memória). Ex.: ProfileStore com `PlayerData_dev`, teste de carga do ADR-0005. Só os specs puros usam o `build/test.rbxlx`.
- **Evidência visual:** prints de tela de cada história visível vão para `production/qa/evidence/` (regra do projeto).

### 5. Checagem automática no GitHub
- Um workflow do GitHub Actions a cada push e PR, nesta ordem:
  1. instala as ferramentas pelo Rokit (ação `CompeyDev/setup-rokit`, com `GITHUB_TOKEN` para não bater no limite de downloads); no `rokit.toml`: `Kampfkarren/selene`, `JohnnyMorganz/StyLua`, `JohnnyMorganz/luau-lsp`, todos com versão fixa;
  2. `stylua --check src tests`;
  3. `selene src tests` (`selene.toml` com `std = "roblox"`; na primeira vez o selene baixa a lista de APIs, então precisa de rede);
  4. `rojo sourcemap test.project.json --output sourcemap.json` (o projeto de teste contém tudo, então os specs também resolvem) e `luau-lsp analyze --sourcemap=sourcemap.json --definitions=<arquivo de tipos do Roblox fixado, do repositório do luau-lsp> src tests`, ignorando `src/packages` (código de terceiros). `sourcemap.json` fica no `.gitignore`. Peças do mapa não estão no sourcemap: o código pega com `WaitForChild` e tipa na mão;
  5. `rojo build` dos dois projetos.
  Falhou, o PR não entra.
- Os testes de unidade **não** rodam no GitHub no MVP (precisam do Studio). Reavaliar no Vertical Slice: rodar os specs puros fora do Studio (ex.: Lune) ou trocar para Jest Lua com um executor em nuvem.

### Architecture Diagram

```
Studio (PC do Renan)
  place/Despertar.rbxl (mapa) ◀── rojo serve ── src/server  → ServerScriptService.Server
                                              src/client  → StarterPlayerScripts.Client
                                              src/shared  → ReplicatedStorage.Shared
                                              src/packages→ ServerStorage.Packages
  build/test.rbxlx ◀── rojo build test.project.json (src + tests) ── Play → "[Testes] N ok"

GitHub (cada push/PR)
  stylua --check · selene · luau-lsp analyze · rojo build (jogo e teste)

Servidor em jogo
  Main.server.luau ─ new(deps) ─▶ Log, PerfMonitor, PlayerData, Suspicion, RemoteGate,
                                   MovementGuard, EnemyScheduler, sistemas
                   └─ 1 Heartbeat ─▶ PerfMonitor:measure(sistema...)
```

### Key Interfaces

```lua
--!strict
-- tests/TestKit
export type Expect = {
    toBe: (self: Expect, expected: any) -> (),
    toEqual: (self: Expect, expected: any) -> (),        -- comparação profunda de tabelas
    toBeNear: (self: Expect, expected: number, eps: number?) -> (),
    toBeTruthy: (self: Expect) -> (),
    toThrow: (self: Expect) -> (),
}
export type TestKit = {
    describe: (name: string, body: () -> ()) -> (),
    it: (name: string, body: () -> ()) -> (),
    expect: (value: any) -> Expect,
}
TestKit.run(specs: { ModuleScript }): (passed: number, failed: number, failures: { string })

-- tests/unit/net/RemoteGate.spec.luau
return function(t: TestKit)
    t.describe("frequência", function()
        t.it("100 M1 em 1 s deixa passar no máximo 9", function() ... end)
    end)
end

-- Padrão de módulo com estado (src/...)
local X = {}
X.__index = X
export type Deps = { clock: () -> number, ... }
function X.new(deps: Deps) ... end
return X
```

### Implementation Guidelines
- Todo arquivo de código **must** começar com `--!strict` e ficar numa das quatro pastas de `src/` conforme o lado em que roda.
- `src/` **must** ter só dois scripts que rodam sozinhos: `Main.server.luau` e `Main.client.luau`; todo o resto **must** ser `ModuleScript`.
- Módulos com estado **must** receber dependências em `new(deps)`; **must never** buscar outro módulo com estado por `require` ou por variável global.
- Código e dados do servidor **must** ficar em `src/server` ou `src/packages`; `src/shared` **must** ter só o que o cliente pode ver.
- Valores de jogo **must** ficar em `src/shared/Config/` (ou `src/server/` se forem segredo), nunca no meio da lógica.
- Testes **must** ficar em `tests/`, nunca em `src/`, e o projeto do jogo (`default.project.json`) **must never** incluir `tests/`.
- `Main.server.luau` e `Main.client.luau` **must** sair sem iniciar nada quando `ServerScriptService` tem o atributo `TestMode`.
- Ninguém **must ever** criar instâncias à mão no Studio dentro de `Server`, `Client`, `Shared` ou `Packages` (o Rojo apaga).
- Todo módulo de lógica **must** ter um `*.spec.luau` em `tests/unit/` antes da história fechar.
- `src/` **must never** fazer `require` de algo em `prototypes/`.
- Um PR **must** passar formato, lint, tipos e build no GitHub antes do merge.

## Alternatives Considered

### Alternative 1: Jest Lua (com Wally ou pesde)
- **Description**: o framework de testes do próprio Roblox, instalado por gerenciador de pacotes.
- **Pros**: completo (mocks, snapshots, relatórios); padrão em estúdios.
- **Cons**: mais uma ferramenta (gerenciador de pacotes) e mais passos de instalação para o Renan; a parte que mais usaríamos (`expect` simples) cabe em ~150 linhas; também precisa do Studio ou de um executor em nuvem para rodar.
- **Rejection Reason**: custo de configuração maior que o ganho no MVP. Reavaliar no Vertical Slice ou quando os specs passarem de ~300.

### Alternative 2: Vários scripts soltos (um por sistema)
- **Description**: cada sistema com seu `Script` em `ServerScriptService`.
- **Pros**: é como a maioria dos tutoriais faz.
- **Cons**: ordem de início imprevisível, cada um com seu laço (quebra o ADR-0005), dependências escondidas, difícil de testar.
- **Rejection Reason**: contradiz a injeção de dependência e o `Heartbeat` único.

### Alternative 3: Rojo gerenciando tudo (mapa em `.rbxm` no repositório)
- **Description**: exportar o mapa como modelos e montar o lugar inteiro pelo Rojo.
- **Pros**: o lugar inteiro sai de um `rojo build`.
- **Cons**: o Renan teria de exportar o mapa a cada mudança no Studio; fácil esquecer e perder trabalho.
- **Rejection Reason**: o lugar com o mapa no repositório é mais simples para quem constrói o mapa à mão.

### Alternative 4: Rodar os testes fora do Studio (Lune) desde já
- **Description**: executar os specs puros com Lune no GitHub.
- **Pros**: testes de verdade a cada push.
- **Cons**: `require` por instância não funciona fora do Roblox; exigiria `require` por texto em todo o código e adaptar tipos do Roblox (`Vector3`, `CFrame`); mais coisa para aprender agora.
- **Rejection Reason**: adiado para o Vertical Slice; a checagem de tipos e build já pega boa parte dos erros.

## Consequences

### Positive
- Qualquer pessoa (ou agente) sabe onde criar e achar cada coisa.
- Uma raiz de composição deixa a ordem de início e as dependências explícitas.
- Testes rodam com um Play no Studio, como o Renan já fez no protótipo.
- O GitHub barra código mal formatado, com erro de tipo ou que não monta.

### Negative
- Os testes de unidade não rodam sozinhos a cada push no MVP (alguém precisa apertar Play no lugar de teste). Isso fica abaixo da regra "testes no CI a cada push" do projeto: exceção registrada aqui até o Vertical Slice.
- O arquivo `place/Despertar.rbxl` é binário: o Git não mostra o que mudou no mapa e dois PRs mexendo no mapa dão conflito (aceito: só o Renan mexe no mapa).
- Mais três ferramentas no `rokit.toml` (selene, stylua, luau-lsp), usadas principalmente pelo GitHub.

## Risks
- **Esquecer de rodar os testes antes do merge.** Mitigação: o modelo de PR pede o print "[Testes] N ok"; `/story-done` confere a evidência.
- **`place/Despertar.rbxl` crescer demais** (o GitHub avisa acima de 50 MB e recusa acima de 100 MB). Mitigação: peças repetidas como pacotes; se passar de 50 MB, mover para Git LFS.
- **Versões de ferramentas mudarem** e o GitHub quebrar. Mitigação: versões fixas no `rokit.toml`.
- **Publicar com os testes dentro** (serve do projeto errado no lugar do mapa). Mitigação: regra na seção 3; o `TestRunner` só existe no `test.project.json` e o `Main` não liga com `TestMode`.
- **`luau-lsp` precisar das definições do Roblox** atualizadas. Mitigação: o workflow baixa a versão fixada das definições; se falhar, o passo de tipos vira aviso até corrigir (nunca desligado em silêncio).

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| rede-e-validacao.md | Regra 4: lógica e dados no servidor; cliente só com cópias | `src/server` e `src/packages` só no servidor; `src/shared` sem segredo |
| dados-do-jogador.md | Testes automáticos com DataStore falso injetado | `FakeStore` + specs em `tests/unit/data/` |
| Todos os GDDs (Acceptance Criteria automáticos) | Critérios GIVEN/WHEN/THEN testáveis | Specs `*.spec.luau` com `TestKit` |
| Padrões do projeto | Valores em dados; injeção de dependência; testes | `Config/`, `new(deps)`, `tests/` |

## Performance Implications
- **CPU**: nenhuma em jogo (testes ficam fora do jogo publicado).
- **Memory**: nenhuma.
- **Load Time**: uma raiz de composição monta tudo no início; desprezível.
- **Network**: nenhuma.

## Migration Plan
`src/` está vazio. Os módulos testados do protótipo (`LagComp`, `PositionHistory`, `RttEstimator`, `HitShapes`) são copiados para `src/server/Combat` e `src/shared`, com os 37 testes convertidos para `tests/unit/combat/` no formato do `TestKit`. `rokit.toml` ganha selene, stylua e luau-lsp; a primeira história de código cria os dois `project.json`, o `TestKit`, o workflow e o lugar `place/Despertar.rbxl`.

## Validation Criteria
- `rojo build` dos dois projetos funciona no PC do Renan e no GitHub.
- No Studio, o lugar de teste mostra `[Testes] N ok, 0 falharam` com os 37 testes do `LagComp` convertidos.
- O workflow do GitHub falha num PR de teste com um erro de formato e passa depois de corrigido.
- Uma busca em `src/` não acha nenhum `Script`/`LocalScript` além dos dois `Main`, nem `require` de `prototypes/`.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md) a [ADR-0005](adr-0005-orcamento-do-servidor.md) — módulos organizados aqui.
- `.claude/rules/luau-code.md`, `src/CLAUDE.md` — regras de código que este ADR concretiza.
