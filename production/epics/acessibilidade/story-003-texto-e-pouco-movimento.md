# Story 003: Texto maior, fundo opaco e pouco movimento

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Visual Accessibility, Platform Accessibility API Integration)
**Requirement**: `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: As configurações do Roblox (`GuiService`) são lidas no cliente e combinadas com as opções salvas do jogo; a mais forte vale.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `GuiService.ReducedMotionEnabled`, `GuiService.PreferredTextSize` e `GuiService.PreferredTransparency` (creator-docs, accessibility). Texto que cresce não pode usar `TextScaled`.

**Control Manifest Rules (this layer)**:
- Required: ler as preferências do Roblox por injeção (testável)
- Forbidden: `TextScaled` em texto de menu
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** `ReducedMotionEnabled` verdadeiro **OR** a opção do jogo ligada, **WHEN** o modo é calculado, **THEN** tremor = 0, câmera lenta sem zoom e transições de tela viram fade.
- [ ] **GIVEN** `PreferredTransparency` = 0, **WHEN** um painel é desenhado, **THEN** o fundo fica totalmente opaco.
- [ ] **GIVEN** `PreferredTextSize` = Largest em 1280 × 720, **WHEN** a tela Poderes abre, **THEN** nenhum texto fica cortado (captura retida).

---

## Implementation Notes

- `AccessibilityPrefs.new({ guiService, settings })` com `reducedMotion()`, `panelTransparency(base)` e um sinal de mudança; usado por `CameraShake`, `SlowMo` e `ScreenRouter`.

---

## Out of Scope

- História 002: cores.

---

## Files

- `src/client/Hud/AccessibilityPrefs.luau`
- `tests/unit/a11y/AccessibilityPrefs.spec.luau`
- `production/qa/evidence/acessibilidade-story-003-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/a11y/AccessibilityPrefs.spec.luau` — must exist and pass (+ captura do 3º critério)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/efeitos-e-sons/story-002-tremor-numeros-e-camera-lenta.md`; `production/epics/hud-e-interface/story-003-telas-e-pedidos.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
