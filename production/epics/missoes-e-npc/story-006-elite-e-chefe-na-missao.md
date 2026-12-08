# Story 006: Elite e Chefe nas missões

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate; ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: O Elite nasce pelo mesmo `EnemyFactory`, conta para o limite de 60 acordados, e a missão conta pelo `Killed` com crédito.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Testar no Studio com 2 clientes.

**Control Manifest Rules (this layer)**:
- Required: nascer pelo `EnemyFactory`; abate pelo sinal
- Forbidden: inimigo criado fora do agendador
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md` (Edge Cases) e tipos Elite/Chefe, scoped to this story:*

- [ ] **GIVEN** a missão Elite aceita, **WHEN** o jogador chega ao ponto da zona, **THEN** o Elite nasce para ele; se outros o derrotarem sem crédito dele, renasce para ele 30 s depois.
- [ ] **GIVEN** o jogador desiste com o Elite vivo, **WHEN** passam 5 s, **THEN** o Elite some sem recompensa para ninguém.
- [ ] **GIVEN** a missão "Derrote O Colosso", **WHEN** o chefe morre com o jogador no crédito, **THEN** a missão fica Pronta.

---

## Implementation Notes

- `QuestEliteSpawner` pede o `brutamontes_elite` ao `EnemyFactory` com dono = jogador ou grupo da missão.

---

## Out of Scope

- Épico Chefes: o Elite e o Colosso em si.

---

## Files

- `src/server/Systems/Quest/QuestEliteSpawner.luau`
- `tests/unit/quest/QuestEliteSpawner.spec.luau`
- `production/qa/evidence/missoes-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/quest/QuestEliteSpawner.spec.luau` passando + playtest no Studio em `production/qa/evidence/missoes-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-002-derrotar-explorar-tecnica.md`; `production/epics/chefes/story-006-brutamontes-elite.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: `production/epics/missoes-e-npc/story-008-npcs-e-playtest.md`
