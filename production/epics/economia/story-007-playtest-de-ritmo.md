# Story 007: Playtest do ritmo de Fragmentos

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Config/Data
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes
**ADR Decision Summary**: Ajustes de ritmo são só mudança de dados em `src/shared/Config/Economy.luau`, sem mudar código.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Contar Fragmentos ganhos por log do servidor durante o teste.

**Control Manifest Rules (this layer)**:
- Required: ajuste só em dados
- Forbidden: número de jogo no código
- Guardrail: nenhum

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md` (playtest com métricas), scoped to this story:*

- [ ] **GIVEN** 5 playtesters jogando 1 h cada, **WHEN** conta os Fragmentos ganhos, **THEN** a média fica entre 3,5 e 6,5 por hora.

---

## Implementation Notes

- Um log simples por jogador (`fragmentsGained`, `minutesPlayed`) no servidor; se sair da faixa, mexer primeiro em `dropChance` e no Fragmento de missão (fórmula 1).
- Registro com `/playtest-report` e `/smoke-check` depois do ajuste.

---

## Out of Scope

- Métricas de verdade (Alpha).

---

## Files

- `production/qa/smoke-[data].md`
- `production/qa/evidence/economia-story-007-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**:
- Config/Data: smoke check em `production/qa/smoke-[data].md` + relatório do playtest

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-002-recompensa-por-abate.md`; `production/epics/missoes-e-npc/story-004-recompensa-e-contador.md`; `production/epics/economia/story-006-fragmento-no-mapa-no-studio.md`
- Unlocks: nenhuma
