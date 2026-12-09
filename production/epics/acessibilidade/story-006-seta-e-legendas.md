# Story 006: Seta de ameaça e legendas de sons

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Auditory Accessibility, Gameplay-Critical SFX Audit)
**Requirement**: `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: O aviso de ataque chega por atributos do inimigo com o relógio do servidor; o cliente sabe quem é o alvo e desenha a seta quando o aviso está fora da câmera.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `Camera:WorldToViewportPoint` para saber se está fora da tela.

**Control Manifest Rules (this layer)**:
- Required: aviso pelos atributos (sem remote novo)
- Forbidden: legenda no retângulo central
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** um inimigo atrás do jogador começa um ataque nele, **WHEN** o aviso está fora da tela, **THEN** uma seta vermelha aparece na borda apontando para ele até o golpe sair.
- [ ] **GIVEN** as legendas de sons ligadas, **WHEN** o chefe ruge e carrega o Golpe Supremo, **THEN** aparecem `[RUGIDO]` e `[GOLPE SUPREMO]` no centro alto, fora do retângulo central.
- [ ] **GIVEN** o som do jogo desligado, **WHEN** 5 playtesters lutam contra o chefe, **THEN** todos acham o anel seguro e esquivam do rugido (relatório retido).

---

## Implementation Notes

- `ThreatArrows` e `SoundCaptions` no cliente; a lista de sons com legenda vem da tabela do documento de acessibilidade, em `Config/Accessibility`.

---

## Out of Scope

- Legenda personalizável (nível Exemplary).

---

## Files

- `src/client/Fx/ThreatArrows.luau`
- `src/client/Hud/SoundCaptions.luau`
- `production/qa/evidence/acessibilidade-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas + relatório do teste sem som em `production/qa/evidence/acessibilidade-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/combate/story-010-aviso-na-tela-e-teste.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
