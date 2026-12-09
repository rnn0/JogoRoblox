# Story 008: Mover o HUD e teste de acessibilidade

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Motor Accessibility, Accessibility Test Plan)
**Requirement**: `TR-hud-003`, `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: A posição escolhida de cada elemento é uma opção do `settings`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Posições prontas (âncoras) em `Config/Ui`, sem arrastar livre.

**Control Manifest Rules (this layer)**:
- Required: retângulo central livre em qualquer posição
- Forbidden: posição que cubra o centro
- Guardrail: HUD fixo até 15% da tela

---

## Acceptance Criteria

- [ ] **GIVEN** cada uma das 3 posições do painel de missão, do minimapa e da barra de habilidades, **WHEN** se mede em 1080p, **THEN** o retângulo central continua livre e nada se sobrepõe (capturas retidas).
- [ ] **GIVEN** o plano de teste do documento de acessibilidade, **WHEN** é executado, **THEN** cada linha tem resultado registrado e a tabela "Per-Feature Accessibility Matrix" é atualizada com o status real.

---

## Implementation Notes

- Fechar o épico atualizando `design/accessibility-requirements.md` (status de cada linha e Audit History).

---

## Out of Scope

- Interface de celular (Vertical Slice).

---

## Files

- `src/client/Hud/HudLayout.luau`
- `production/qa/evidence/acessibilidade-story-008-evidence.md`
- `design/accessibility-requirements.md` (status)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas e plano executado em `production/qa/evidence/acessibilidade-story-008-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/acessibilidade/story-002-modo-daltonico.md` a `story-007-narracao-e-mono.md`; `production/epics/hud-e-interface/story-004-hud-de-luta.md`
- Unlocks: nenhuma
