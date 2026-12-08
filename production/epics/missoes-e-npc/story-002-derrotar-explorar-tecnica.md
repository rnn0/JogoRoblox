# Story 002: Objetivos Derrotar, Explorar e Técnica

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 4)
**ADR Decision Summary**: Missões recebem abates por `CombatEvents.Killed` (com a lista de crédito e a posição) e esquivas perfeitas/contra-ataques por `PerfectDodge`/`CounterHit`; nunca esperam dentro do sinal.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Zona = retângulo de `shared/Config/World`; Explorar confere a posição do servidor a cada 0,5 s no laço (sem raio).

**Control Manifest Rules (this layer)**:
- Required: abates e eventos só pelo sinal
- Forbidden: yield no sinal; o Combate chamar Missões direto
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md`, scoped to this story:*

- [ ] **GIVEN** a missão "Derrotar 5 Capangas", **WHEN** o jogador tem crédito em 5 abates de Capanga no Calçadão, **THEN** a missão fica Pronta; abates fora da zona não contam.
- [ ] **GIVEN** a missão Técnica, **WHEN** o jogador faz 2 esquivas normais e 3 perfeitas, **THEN** a contagem é 3/3.
- [ ] **GIVEN** uma missão Explorar com 3 pistas, **WHEN** o jogador fica a até 8 studs de cada uma, **THEN** cada pista conta uma vez e a missão fica Pronta na 3ª.

---

## Implementation Notes

- `QuestObjectives` com um contador por tipo; o Duda repete a dica da Técnica a cada 60 s sem progresso (`Result("Announce", {scope = "self"})` ou balão local).

---

## Out of Scope

- História 003: Coletar.
- História 006: Elite e Chefe.

---

## Files

- `src/server/Systems/Quest/QuestObjectives.luau`
- `tests/unit/quest/QuestObjectives.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/QuestObjectives.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`; `production/epics/combate/story-006-credito-e-abate.md`; `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`
- Unlocks: `production/epics/missoes-e-npc/story-008-npcs-e-playtest.md`
