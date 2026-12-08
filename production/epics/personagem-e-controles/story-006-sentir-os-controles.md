# Story 006: Sentir os controles no Studio

> **Epic**: Personagem e controles
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Autoridade do movimento; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: A animação e o impulso saem no cliente no mesmo quadro da tecla; o servidor confere depois. Nada espera resposta do servidor para começar a se mexer.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Gravar a tela a 60 fps para conferir o quadro.

**Control Manifest Rules (this layer)**:
- Required: o cliente mostra na hora, o servidor decide
- Forbidden: esperar `Result` para começar a animação
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md` (playtest), scoped to this story:*

- [ ] **GIVEN** o Guardião de Punho equipado, **WHEN** o jogador anda para um lado e clica do outro, **THEN** o corpo continua andando e o espírito bate na direção do mouse.
- [ ] **GIVEN** a Broca Espiral equipada, **WHEN** o jogador clica, **THEN** o corpo vira para o mouse antes do golpe.
- [ ] **GIVEN** o jogador a 7 studs de um NPC, **WHEN** olha a tela, **THEN** aparece "F — Falar"; a 9 studs, não aparece.
- [ ] **GIVEN** qualquer ação de luta, **WHEN** o botão é apertado, **THEN** a animação começa no mesmo quadro (gravação a 60 fps).

---

## Implementation Notes

- Regra 2 do GDD: estilo de perto vira o corpo (`AlignOrientation` curto); estilo a distância não vira, o espírito se posiciona.
- `InteractPrompt` no cliente mostra o aviso por distância (`interactRange` 8); o servidor confere a distância de novo ao receber o `F` (Rede regra 8).
- Evidência: capturas de cada caso e o vídeo do quadro, com o ok do Renan.

---

## Out of Scope

- Épico Habilidades Q/E/R: os golpes e habilidades em si.
- Épico Missões e NPC: o diálogo depois do F.

---

## Files

- `src/client/Input/FacingRule.luau`
- `src/client/Input/InteractPrompt.luau`
- `production/qa/evidence/personagem-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas + ok do Renan em `production/qa/evidence/personagem-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/personagem-e-controles/story-003-personagem-camera-e-renascer.md`; `production/epics/personagem-e-controles/story-005-esquiva.md`; `production/epics/combate/story-007-golpe-do-jogador.md`; épico Habilidades Q/E/R, histórias dos dois poderes (ainda não escritas)
- Unlocks: nenhuma
