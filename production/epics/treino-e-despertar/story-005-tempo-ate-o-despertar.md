# Story 005: Tempo até o 1º Despertar com jogadores

> **Epic**: Treino e Despertar
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/treino-e-despertar.md`
**Requirement**: `TR-train-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — teste de ritmo com pessoas; nenhuma decisão técnica muda aqui.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Jogo publicado (privado); anotar o tempo de cada pessoa.

**Control Manifest Rules (this layer)**:
- Required: nenhuma nova
- Forbidden: nenhuma nova
- Guardrail: nenhum

---

## Acceptance Criteria

*From GDD `design/gdd/treino-e-despertar.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters, **WHEN** chegam ao 1º Despertar, **THEN** o tempo médio fica entre 3 e 6 horas.

---

## Implementation Notes

- Fora da faixa: mexer em `masteryBase`/`masteryExponent` ou `awakenCost` (dados), nunca no `awakenMult` sem voltar ao GDD (Pilar 2).
- Registro com `/playtest-report`.

---

## Out of Scope

- Balanceamento da Economia.

---

## Files

- `production/qa/evidence/treino-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: playtest documentado em `production/qa/evidence/treino-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/treino-e-despertar/story-004-transformacao.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: nenhuma
