# Story 006: Acampamentos, renascer e escala por jogadores

> **Epic**: Inimigos e IA
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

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

- `src/server/Enemy/CampSpawner.luau`
- `tests/unit/enemy/CampSpawner.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/CampSpawner.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`; `production/epics/inimigos-e-ia/story-002-agendador-e-dormir.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`
