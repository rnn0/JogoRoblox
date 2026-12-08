# Story 001: Escala da interface e estilo base

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-???` (o registro não tem entrada para a escala e o estilo; mais perto: `TR-hud-002`)
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes (cobertura parcial: só as pastas)
**ADR Decision Summary**: A interface mora em `src/client/Hud/`, criada pela raiz `Main.client`; a escala é uma função pura testável. As regras vêm do GDD (regras 13–18, fórmula 1).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Um `UIScale` na raiz da tela; âncoras nos cantos para telas largas.

**Control Manifest Rules (this layer)**:
- Required: cores e tamanhos em `Config/Ui`; raridade com 3 sinais
- Forbidden: vermelho fora de perigo; raridade só por cor
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** uma janela de 1280 × 720, **WHEN** se calcula a escala, **THEN** `uiScale` = 0,7 e nenhum texto fica abaixo de 12 px.
- [ ] **GIVEN** uma janela de 2560 × 1440, **WHEN** se calcula a escala, **THEN** `uiScale` ≈ 1,33 e o texto mínimo fica ≈ 18,6 px.

---

## Implementation Notes

- `UiScale.compute(w, h, sizeOption, cfg)` e `UiTheme` (painel `#1F2533`, base `#141824`, texto `#F2F0EA`, cantos chanfrados, destaque = cor do estilo ativo).

---

## Out of Scope

- História 004: o HUD de luta.

---

## Files

- `src/shared/Config/Ui.luau`
- `src/client/Hud/UiScale.luau`
- `src/client/Hud/UiTheme.luau`
- `tests/unit/hud/UiScale.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/hud/UiScale.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/hud-e-interface/story-004-hud-de-luta.md`
