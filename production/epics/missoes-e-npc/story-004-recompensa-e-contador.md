# Story 004: Recompensa de missão e contador de Fragmento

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

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: Entregar a missão = uma função síncrona do `PlayerData` (`updateQuest` + moedas + XP + Fragmento juntos) e gravação importante; a recompensa já está em memória se a gravação falhar.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`.

**Control Manifest Rules (this layer)**:
- Required: tudo da entrega numa função só; gravação importante
- Forbidden: yield no meio
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md`, scoped to this story:*

- [ ] **GIVEN** o contador de Fragmento em 1, **WHEN** o jogador entrega uma missão tier 1, **THEN** recebe 150 MultiChips, 130 XP e 1 Fragmento do Espírito, e o contador volta a 0; a próxima dá 225 MultiChips sem Fragmento; a seguinte dá Fragmento de Poder.
- [ ] **GIVEN** um poder ativo na entrega, **WHEN** o jogador recebe 130 XP, **THEN** o poder ativo também ganha 130 XP de maestria.

---

## Implementation Notes

- `QuestRewards.compute(tier, counter, lastFragmentKind, cfg)` pura (fórmula 1 do GDD); a alternância começa pelo Fragmento de mundo.

---

## Out of Scope

- Épico Economia: as tabelas de base.

---

## Files

- `src/shared/Quest/QuestRewards.luau`
- `tests/unit/quest/QuestRewards.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/QuestRewards.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`; `production/epics/economia/story-001-tabelas-da-economia.md`; `production/epics/treino-e-despertar/story-001-maestria-por-poder.md`
- Unlocks: `production/epics/economia/story-007-playtest-de-ritmo.md`
