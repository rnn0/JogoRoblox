# Story 008: NPCs na praça e teste dos primeiros 10 minutos

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: O estado de cada NPC (missão nova, pronta, em espera) chega ao cliente pelo `State`; os balões e ícones são só tela.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `BillboardGui` para os ícones (!, ?, relógio); modelos com silhueta própria (arquétipo, sem roupa ou pose oficial).

**Control Manifest Rules (this layer)**:
- Required: estado pelo `State`
- Forbidden: copiar visual de personagem oficial
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters novos, **WHEN** jogam 10 min, **THEN** todos rolam o primeiro poder e concluem a 1ª missão do Duda.
- [ ] **GIVEN** 5 playtesters, **WHEN** fazem um contrato, **THEN** a duração média fica entre 4 e 7 min.

---

## Implementation Notes

- Capturas dos 5 NPCs com os 3 ícones; registro com `/playtest-report`.

---

## Out of Scope

- Épico HUD: painel da missão e seta.

---

## Files

- `src/client/Quest/NpcIndicators.luau`
- `production/qa/evidence/missoes-story-008-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas + relatório + ok do Renan em `production/qa/evidence/missoes-story-008-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-002-derrotar-explorar-tecnica.md` a `story-006-elite-e-chefe-na-missao.md`; `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`
- Unlocks: nenhuma
