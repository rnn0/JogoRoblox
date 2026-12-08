# Story 008: Playtest da interface

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — teste com pessoas; nenhuma decisão técnica muda aqui.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Jogo publicado em PC.

**Control Manifest Rules (this layer)**:
- Required: ajustes em `Config/Ui` ou no layout, não nas regras
- Forbidden: nenhum específico
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters novos, **WHEN** pedidos para equipar um poder e achar as chances da roleta, **THEN** pelo menos 4 conseguem em menos de 30 s cada.

---

## Implementation Notes

- Registro com `/playtest-report`; anotar onde cada um clicou primeiro.

---

## Out of Scope

- Interface de celular (Vertical Slice).

---

## Files

- `production/qa/evidence/hud-story-008-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: relatório + capturas em `production/qa/evidence/hud-story-008-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-004-hud-de-luta.md` a `story-007-opcoes-e-carregamento.md`; `production/epics/roleta-de-fragmentos/story-005-painel-e-revelacao.md`
- Unlocks: nenhuma
