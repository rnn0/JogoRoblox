# Story 001: Maestria por poder

> **Epic**: Treino e Despertar
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/treino-e-despertar.md`
**Requirement**: `TR-train-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 4)
**ADR Decision Summary**: Maestria guardada por `powerId` (`mastery = {level, xp, awakened}`), mudada só por `PlayerData:addMasteryXp`. XP de abate chega por `CombatEvents.Killed` e só conta com dano nos últimos 10 s (`CombatState.lastDamageDealtAt`, anti-AFK), conferido pelo Treino.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`.

**Control Manifest Rules (this layer)**:
- Required: abates só pelo sinal; mudança pelo `PlayerData`; curva em dados
- Forbidden: yield dentro do sinal
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro (por evento)

---

## Acceptance Criteria

*From GDD `design/gdd/treino-e-despertar.md`, scoped to this story:*

- [ ] **GIVEN** maestria 1 com 0 XP, **WHEN** o poder ativo ganha 437 XP, **THEN** fica na maestria 3.
- [ ] **GIVEN** 2 poderes equipados, **WHEN** o ativo mata um Capanga, **THEN** só o ativo ganha 12 XP de maestria; com Poção de XP, personagem e poder ativo ganham 24 cada.
- [ ] **GIVEN** um jogador que não causa dano há 10 s, **WHEN** um inimigo morre perto dele com crédito, **THEN** ele não ganha XP de poder (Combate, anti-AFK).
- [ ] **GIVEN** Broca Espiral Comum na maestria 5, **WHEN** o jogador tira Broca Espiral Lendária, **THEN** a nova cópia está na maestria 5.

---

## Implementation Notes

- `MasteryMath.toNext(M, cfg)` = `round(120 × M ^ 1,4)`; `TrainingConfig` em `src/shared/Config/Training.luau` (`masteryBase`, `masteryExponent`, `masteryCap` 10, `awakenCost` 5000, `awakenMult` 1,5, `awakenAreaScale` 1,2).
- `MasteryService` escuta o mesmo XP que a Economia dá (história 002 de lá) e o XP de missão na entrega.
- Na maestria 10 o XP para de contar até despertar.

---

## Out of Scope

- História 002: Prova do Despertar.

---

## Files

- `src/shared/Training/MasteryMath.luau`
- `src/shared/Config/Training.luau`
- `src/server/Systems/Training/MasteryService.luau`
- `tests/unit/training/MasteryService.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/training/MasteryService.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-002-recompensa-por-abate.md`; `production/epics/combate/story-004-estados-de-combate.md`; `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`
- Unlocks: `production/epics/treino-e-despertar/story-002-prova-do-despertar.md`
