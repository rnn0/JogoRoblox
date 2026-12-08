# Story 004: HUD de luta

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: O HUD lê o `State` (vida, XP, recargas, moedas) e desfaz a previsão quando o servidor nega; a barra do chefe lê os atributos do chefe.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `ScreenGui` com `IgnoreGuiInset` conforme o mapa da tela do GDD; recarga como relógio escurecendo.

**Control Manifest Rules (this layer)**:
- Required: dados do `State`; estilo da história 001
- Forbidden: HUD fixo no retângulo central durante a luta
- Guardrail: HUD fixo até 15% da tela

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** a tela de luta em 1080p, **WHEN** se mede, **THEN** o HUD fixo cobre no máximo 15% e o retângulo central (60% × 60%) está livre.
- [ ] **GIVEN** a vida abaixo de 25%, **WHEN** o jogador leva dano, **THEN** o pedaço perdido fica vermelho por 0,5 s e a borda da tela pulsa com rachaduras.
- [ ] **GIVEN** o jogador na arena com luta, **WHEN** o chefe leva dano, **THEN** a barra do chefe mostra nome, vida, postura e o marcador de 50%, e "ATORDOADO" quando a postura quebra.

---

## Implementation Notes

- Componentes: `HealthXpBar`, `AbilityBar` (1/2/3, Q, E, R, Shift), `RollButton`, `Counters`, `QuestPanel` (encolhe abaixo de 1000 px), `BossBar`, `EnemyBars`, `ZoneName`, `Minimap`.
- Capturas em `production/qa/evidence/hud-story-004-evidence.md`.

---

## Out of Scope

- Combate, história 010, e Efeitos: avisos e números sobre o mundo.

---

## Files

- `src/client/Hud/Combat/` (componentes acima)
- `production/qa/evidence/hud-story-004-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas em `production/qa/evidence/hud-story-004-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-001-escala-e-estilo.md`; `production/epics/hud-e-interface/story-002-fila-de-avisos.md`; `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: `production/epics/hud-e-interface/story-008-playtest-da-interface.md`
