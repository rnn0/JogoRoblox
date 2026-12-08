# Story 006: Playtest dos efeitos (enjoo e esquiva perfeita)

> **Epic**: Efeitos e sons de combate
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Requirement**: `TR-fx-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: Ajustes do playtest vão para `Config/Fx` (orçamento, tremor, câmera lenta), não para as regras.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Jogo publicado em PC. O teste de 30 fps no celular de entrada fica para o playtest do Vertical Slice (o Renan não tem celular que rode o Roblox).

**Control Manifest Rules (this layer)**:
- Required: ajustes só em dados
- Forbidden: desligar o aviso vermelho para ganhar fps
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters, **WHEN** jogam 10 min, **THEN** ninguém reclama de enjoo e todos dizem quando foi uma esquiva perfeita.

---

## Implementation Notes

- Registro com `/playtest-report`. O critério do GDD "celular de entrada acima de 30 fps com 8 jogadores" fica anotado como pendente para o Vertical Slice.

---

## Out of Scope

- Teste no celular (Vertical Slice).

---

## Files

- `production/qa/evidence/efeitos-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: relatório + ok do Renan em `production/qa/evidence/efeitos-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/efeitos-e-sons/story-004-efeitos-dos-outros-jogadores.md`; `production/epics/efeitos-e-sons/story-005-impactos-e-momentos.md`
- Unlocks: nenhuma
