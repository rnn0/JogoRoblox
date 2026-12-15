# Story 006: Acampamentos, renascer e escala por jogadores

> **Epic**: Inimigos e IA
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 5)
**ADR Decision Summary**: Inimigo morto renasce pela fila do `EnemyScheduler` depois de `enemyRespawn`, com 1 s de proteção de nascimento; os extras de escala não nascem enquanto o limite de 60 acordados estiver cheio.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; pontos e composição vêm de `shared/Config/World` (Área 1 história 001).

**Control Manifest Rules (Feature Layer)**:
- Required: renascer numa fila única; extras param com o limite cheio
- Forbidden: `task.delay` por inimigo
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md`, scoped to this story:*

- [ ] **GIVEN** um Capanga morto, **WHEN** passam 15 s sem jogador a 15 studs do ponto, **THEN** ele renasce; **GIVEN** um jogador a 10 studs do ponto, **THEN** espera.
- [ ] **GIVEN** 5 jogadores em combate perto de um acampamento de 4, **WHEN** os inimigos renascem, **THEN** o acampamento tem 7 (4 + 3, limite).
- [ ] **GIVEN** um inimigo que cai do mapa, **WHEN** passa do `killY`, **THEN** morre sem recompensa (sem `Killed` com crédito) e renasce no ponto.

---

## Implementation Notes

- `CampSpawner.new({ world, clock, config, scheduler })`: `step(now, players)` decide quem renasce e quantos extras; devolve pedidos de nascimento que a história 007 executa.
- "Em combate perto" = jogador com `CombatState:inCombat` a até `aggroRange` do acampamento.

---

## Out of Scope

- Épico Economia: recompensa de cada abate.

---

## Files

- `src/shared/Config/Enemy.luau`
- `src/server/Enemy/CampSpawner.luau`
- `tests/unit/enemy/CampSpawner.spec.luau`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/CampSpawner.spec.luau` — must exist and pass

**Status**: [x] Criado (356 testes ok no harness local; mutações checadas)

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`; `production/epics/inimigos-e-ia/story-002-agendador-e-dormir.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 por testes unitários
**Deviations**: a história pedia `world` e `scheduler`; como os dados do mapa (Área 1 história 001) ainda não existem, o spawner recebe a lista de acampamentos (`camps`, com `slots` de tipo e ponto) e uma função `hasRoom` que a história 007 liga ao EnemyScheduler. Não ligado ao Main.
**Test Evidence**: tests/unit/enemy/CampSpawner.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- No primeiro passo todos os pontos nascem, mesmo com jogador em cima (a espera de 15 s só vale depois de uma morte) · mantida 2026-12-15
- O extra usa o tipo e o ponto dos inimigos fixos em rodízio; o extra que morre depois da luta não renasce · mantida 2026-12-15
- "Em combate perto" = a até aggroRange (40) do centro do acampamento, medido sem altura · mantida 2026-12-15
- Mais de 2 jogadores (`extraFightersFrom`) e queda abaixo de Y = -100 (`killY`) em Config/Enemy · mantida 2026-12-15
