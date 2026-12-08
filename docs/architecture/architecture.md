# Despertar Multiverso — Master Architecture

## Document Status
- Version: 1
- Last Updated: 2026-12-08
- Engine: Roblox (live, referência fixada em 2026-12-08), Luau `--!strict`, Rojo 7.7.0
- Workflow: standard (mapa de camadas + lista de ADRs críticos)
- GDDs Covered: os 16 sistemas MVP de `design/gdd/systems-index.md`
- ADRs Referenced: ADR-0001 a ADR-0007 (todos Accepted)
- TD-ARCHITECTURE: 2026-12-08 — skipped — Lean mode
- LP-FEASIBILITY: 2026-12-08 — skipped — Lean mode

## Engine Knowledge Gap Summary
- **MEDIUM — Rede e latência** (ADR-0001, ADR-0003): `GetServerTimeNow`, `UnreliableRemoteEvent` (limite de 1000 bytes), ping simulado do Studio. Só validado com ping baixo; ping alto, esquiva sob lag e celular ficam para o playtest do Vertical Slice.
- **MEDIUM — Movimento** (ADR-0004): personagem do cliente; `PivotTo` do servidor no dono precisa de teste. Server Authority (2026) é HIGH e foi rejeitado no MVP.
- **MEDIUM — Salvamento** (ADR-0002): ProfileStore 1.0.3 e limites atuais do DataStore.
- **MEDIUM — `Humanoid`** (ADR-0005, ADR-0007): custo de 60 inimigos com `Humanoid`; morte e regeneração automáticas desligadas no personagem.
- **LOW — Projeto e testes** (ADR-0006): Rojo 7.x, `ModuleScript`.

## System Layer Map

```
┌───────────────────────────────────────────────────────────────────────┐
│ PRESENTATION  Efeitos e sons (15) · HUD e interface (16)               │  cliente
├───────────────────────────────────────────────────────────────────────┤
│ FEATURE       Chefes (10) · Treino e Despertar (12) · Missões e NPC (13)│  servidor
│               · Economia (14)                                          │
├───────────────────────────────────────────────────────────────────────┤
│ CORE          Combate (6) · Habilidades Q/E/R (7) · Inimigos e IA (8)   │  servidor
│               · Roleta de Fragmentos (9) · Nível e espaços (11)         │
├───────────────────────────────────────────────────────────────────────┤
│ FOUNDATION    Catálogo de poderes (1) · Dados do jogador (2)            │  servidor
│               · Rede e validação (3) · Personagem e controles (4)       │  + compartilhado
│               · Área 1 e mundo (5)                                     │
├───────────────────────────────────────────────────────────────────────┤
│ PLATFORM      Roblox (DataStore, RemoteEvent, Humanoid, Pathfinding,    │  engine
│               TextChatService), ProfileStore                           │
└───────────────────────────────────────────────────────────────────────┘
```

As camadas seguem a seção Dependency Map do `systems-index.md`. Números = linha do índice.

## Module Ownership

Pastas pelo ADR-0006. "Dono" = único módulo que muda aquele estado.

| Sistema | Módulos (pasta) | É dono de | Expõe | ADRs |
|---|---|---|---|---|
| Catálogo de poderes | `shared/Config/Catalog` | estilos, poderes, habilidades, raridades, tipos de Fragmento (dados) | leitura; listas de ids para `V.idIn` | 0006 |
| Dados do jogador | `server/Data/PlayerData`, `packages/ProfileStore` | save do jogador, trava de sessão | funções de mudança; `Changed`; `getState` | 0002 |
| Rede e validação | `server/Net/RemoteGate`, `Suspicion`, `Log`; `shared/NetSchema`; `client/NetClient` | remotes, baldes, suspeita | `handle`, `sendResult`, `sendFx`; canais `State`/`Result`/`Fx`/`Ping` | 0003 |
| Personagem e controles | `client/Input`, `client/Camera`, `character/*`; `server/Movement/MovementGuard` | posição válida, folgas | `grant`, `reset`, `track` | 0004, 0007 |
| Área 1 e mundo | `place/Despertar.rbxl` (mapa); `shared/Config/World` | mapa, pontos, `SeaZone` | dados de zonas e pontos | 0006, 0007 |
| Combate | `server/Combat/*` (`LagComp`, `PositionHistory`, `RttEstimator`, `Health`, `CombatState`, `Damage`, `CreditLedger`, `Telegraph`); `shared/HitShapes` | vida, estados, crédito, acertos, avisos | `Damage:apply`, `CombatEvents`, `isAlive`, `inCombat` | 0001, 0007 |
| Habilidades Q/E/R | `server/Combat/Abilities` (handlers), `client/Input` (previsão) | recargas por jogador/poder | handlers no `RemoteGate` | 0001, 0004, 0007 |
| Inimigos e IA | `server/Enemies/*` (`EnemyScheduler`, `PathQueue`, IA) | inimigos vivos, acampamentos | `register`, `awakeCount` | 0001, 0005, 0007 |
| Roleta de Fragmentos | `server/Systems/Roll` | nada próprio (muda via `applyRoll`) | handler `Roll.Roll` | 0002, 0003, 0007 |
| Nível e espaços | `server/Systems/Level` | nada próprio (save) | handlers `Loadout.*` | 0002, 0007 |
| Chefes | `server/Enemies/Boss` | luta do chefe, fases, postura | eventos de fase | 0001, 0005, 0007 |
| Treino e Despertar | `server/Systems/Training` | nada próprio (save) | handler do Mestre | 0002, 0007 |
| Missões e NPC | `server/Systems/Quests`, `QuestDrops` | quedas de missão | handlers `Quest.*` | 0002, 0003, 0007 |
| Economia | `server/Systems/Economy`, `DayClock`, Fragmento no mapa | evento do Fragmento no mapa | recompensas; Mercador | 0002, 0007 |
| Efeitos e sons | `client/Fx` | pool de efeitos, vozes | — | 0003, 0005 |
| HUD e interface | `client/Hud` | telas, fila de avisos | — | 0003, 0007 |

```
Main.server (raiz de composição, 1 Heartbeat)
  ├─ PlayerData ◀── RemoteGate ──▶ handlers (Roll, Quest, Loadout, Npc, Combat)
  ├─ Combat: LagComp/PositionHistory → Damage → Health/CombatState/CreditLedger
  │                                        └─ CombatEvents.Killed ─▶ Economy, Quests, Training, Boss
  ├─ MovementGuard ◀── grant/reset (Combat, Abilities, Boss, respawn)
  ├─ EnemyScheduler/PathQueue → IA → Telegraph → fila de decisão (ADR-0001)
  └─ PerfMonitor (mede tudo)
Main.client → NetClient → Input, Hud, Fx, Camera (lê State, Result, Fx e atributos)
```

## Data Flow

1. **Pedido:** cliente → `RemoteGate` (frequência → formato → estado) → handler do sistema → `PlayerData` / `Damage` → `State`/`Result`/`Fx` de volta (ADR-0003).
2. **Golpe do jogador:** `Combat.M1/Ability` → `LagComp` + `HitShapes` → `Damage:apply` → atributos `Hp` + `Fx` (ADR-0001, ADR-0007).
3. **Golpe do inimigo:** IA → `Telegraph` (atributos) → fila → `T + grace` → esquiva? → `Damage:apply` no jogador (ADR-0001, ADR-0007).
4. **Abate:** `Damage:apply` → `CombatEvents.Killed` → Economia (recompensa), Missões (progresso), Treino (maestria/Prova), Chefes → `PlayerData` (ADR-0007).
5. **Salvar:** `PlayerData` → ProfileStore (automático 180 s, importante com 7 s de intervalo, saída, fechamento) (ADR-0002).

## API Boundaries
No modo `standard` as interfaces ficam nos ADRs (seções Key Interfaces) e no `docs/registry/architecture.yaml`; a regra geral é: cliente só fala com o servidor por `NetClient`, sistemas de servidor só mudam dados por `PlayerData` e vida por `Damage`, e ninguém fala com o Combate para saber de abates (só o sinal).

## ADR Audit
7 ADRs, todos Accepted, todos com Engine Compatibility e GDD Requirements Addressed; sem ciclo (`adr-dep-graph.sh`). Revisão completa: [architecture-review-2026-12-08.md](architecture-review-2026-12-08.md). Cobertura: 49 de 54 requisitos ([requirements-traceability.md](requirements-traceability.md)).

## Required ADRs
Críticos (Foundation/Core) para o MVP: **todos escritos** (0001–0007).

Ainda não escritos, fora do MVP:
- ADR da Loja e monetização (Vertical Slice): `ProcessReceipt`, `PolicyService` (TR-data-006, TR-roll-005).
- ADR da Arena PvP (Vertical Slice): reavaliar Server Authority (ADR-0004, seção 4).
- ADR de controles de celular e `StreamingEnabled` (Vertical Slice).

Pontos parciais que se resolvem nas histórias, sem ADR: carregar e validar o Catálogo ao ligar (TR-catalog-001), pool de efeitos (TR-fx-002), organização do cliente (TR-hud-002).

## Architecture Principles
1. **O servidor decide; o cliente pede e mostra.** (Pilar: anti-trapaça; ADR-0001, 0003)
2. **Um dono por estado:** save só no `PlayerData`, vida só no `Damage`/`Health`, posição válida só no `MovementGuard`.
3. **Um laço só e nada por entidade:** um `Heartbeat`, filas únicas, IA espalhada (ADR-0005).
4. **Tudo em dados, tudo injetado, tudo testável:** números em `Config/`, dependências em `new(deps)`, specs em `tests/unit/` (ADR-0006).
5. **Justo com ping, sem favorecer ninguém:** compensação limitada a 0,25 s (ADR-0001).

## Open Questions
- Ping alto, esquiva com lag e celular: validar no playtest do Vertical Slice (ADR-0001).
- Custo real de 60 `Humanoid` inimigos: teste de carga (ADR-0005).
- Testes de unidade no GitHub: reavaliar no Vertical Slice (ADR-0006).
