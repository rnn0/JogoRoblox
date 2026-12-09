# Story 002: Modo daltônico e sinal da fúria

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Visual Accessibility, Color-as-Only-Indicator Audit)
**Requirement**: `TR-hud-003`, `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: A paleta escolhida é uma opção do `settings`; o cliente troca as cores de raridade, estilo e aviso pela paleta.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: As cores vêm de `Config/Ui` por paleta; nenhum componente guarda cor própria.

**Control Manifest Rules (this layer)**:
- Required: cores só em `Config/Ui`; raridade com 3 sinais
- Forbidden: esconder o aviso de perigo em qualquer paleta
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** cada paleta (normal, protanopia, deuteranopia, tritanopia), **WHEN** se tiram capturas do HUD, da tela Poderes e de uma luta com aviso, **THEN** num simulador de daltonismo as 5 raridades e o aviso de perigo continuam distintos.
- [ ] **GIVEN** a fúria do chefe começa, **WHEN** a barra muda, **THEN** aparece também um ícone de fúria (corrige a lacuna da auditoria "só cor").

---

## Implementation Notes

- `Palettes` em `Config/Ui` com as 4 paletas; o aviso de perigo ganha uma cor alternativa de alto contraste, sempre com hachura.

---

## Out of Scope

- Alto contraste completo (nível Exemplary).

---

## Files

- `src/shared/Config/Ui.luau` (paletas)
- `src/client/Hud/UiTheme.luau`
- `production/qa/evidence/acessibilidade-story-002-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas de cada paleta em `production/qa/evidence/acessibilidade-story-002-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-001-escala-e-estilo.md`; `production/epics/hud-e-interface/story-004-hud-de-luta.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
