# Story 005: Contratos e espera entre eles

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: A espera do contrato é guardada no save como hora (`os.time()`); o sorteio do contrato usa o `rng` injetado.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (this layer)**:
- Required: datas em `os.time()` no save; `rng` injetado
- Forbidden: `math.random`
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md`, scoped to this story:*

- [ ] **GIVEN** o jogador entregou um contrato, **WHEN** tenta pegar outro 9 min depois, **THEN** é recusado; aos 10 min, aceita.
- [ ] **GIVEN** a história do Aldo terminada, **WHEN** ele sorteia contratos 1.000 vezes com semente fixa, **THEN** só saem Derrotar, Coletar, Elite e Chefe; nos outros NPCs nunca sai Chefe.

---

## Implementation Notes

- `Contracts.pick(npcId, rng, cfg)` (fórmula 2 do GDD para os números); contrato recusado não muda nada.

---

## Out of Scope

- História 006: Elite e Chefe em si.

---

## Files

- `src/server/Systems/Quest/Contracts.luau`
- `tests/unit/quest/Contracts.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/Contracts.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`
- Unlocks: `production/epics/missoes-e-npc/story-008-npcs-e-playtest.md`
