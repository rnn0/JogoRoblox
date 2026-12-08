# Story 007: Playtest da luta contra O Colosso

> **Epic**: Chefes
> **Status**: Ready
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/chefes.md`
**Requirement**: `TR-boss-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: Confirma no jogo real que o aviso e a esquiva funcionam; ajustes vão para `Config/Bosses` e `LagCompConfig`, não para as decisões.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Jogo publicado em PC; celular fica para o playtest do Vertical Slice.

**Control Manifest Rules (this layer)**:
- Required: ajustes só em dados
- Forbidden: mudar regra no código para passar no playtest
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters com poder no nível de maestria esperado, **WHEN** lutam sozinhos, **THEN** pelo menos 3 vencem e a luta dura entre 60 e 130 s.
- [ ] **GIVEN** um vídeo do Golpe Supremo, **WHEN** 5 pessoas que não jogaram o assistem, **THEN** pelo menos 4 apontam o anel seguro antes do golpe sair.

---

## Implementation Notes

- Registro com `/playtest-report`; capturas do anel e da câmera lenta.

---

## Out of Scope

- Ajuste da Economia (Economia, história 007).

---

## Files

- `production/qa/evidence/chefes-story-007-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas + relatório + ok do Renan em `production/qa/evidence/chefes-story-007-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/chefes/story-003-postura-e-anel-seguro.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: nenhuma
