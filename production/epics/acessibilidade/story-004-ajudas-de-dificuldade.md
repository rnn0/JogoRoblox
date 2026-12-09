# Story 004: Ajudas de dificuldade por jogador

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Cognitive Accessibility, Motor Accessibility)
**Requirement**: `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência; ADR-0007: Vida, dano, estados e abate
**ADR Decision Summary**: A espera do defensor e a janela de esquiva já são calculadas por jogador (ADR-0001 §3); o dano recebido passa por `Damage.apply` (ADR-0007), onde entra um multiplicador por jogador. Nada muda para os outros jogadores.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; as ajudas vêm do `settings` do save no servidor (o cliente nunca manda o valor no golpe).

**Control Manifest Rules (this layer)**:
- Required: ajuda lida do `PlayerData` no servidor; dano só pelo `Damage.apply`
- Forbidden: ajuda à venda; ajuda que muda o inimigo para todos
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

- [ ] **GIVEN** a ajuda "Janela maior" ligada, **WHEN** o jogador esquiva, **THEN** a janela de esquiva perfeita é 1,5× a normal só para ele.
- [ ] **GIVEN** a ajuda "Aviso mais longo" ligada, **WHEN** um ataque inimigo chega nele, **THEN** a espera do defensor dele ganha +0,1 s, sem passar o limite do ADR-0001, e outro jogador no mesmo ataque não muda.
- [ ] **GIVEN** a ajuda "Menos dano recebido" ligada, **WHEN** leva um golpe de 40, **THEN** perde 30; as recompensas são as mesmas de quem não usa ajuda.
- [ ] **GIVEN** as 3 ajudas ligadas, **WHEN** o jogador está fazendo a Prova do Despertar, **THEN** nenhuma ajuda vale até a Prova acabar, e um aviso diz isso antes de começar.

---

## Implementation Notes

- Valores (×1,5, +0,1 s, −25%) em `Config/Accessibility`.
- **Decisão do Renan (2026-12-09, cartão): as ajudas ficam desligadas na Prova do Despertar.** Durante a luta da Prova, os modificadores voltam a 1,0 para o dono da Prova, e a tela avisa isso antes de começar.

---

## Out of Scope

- A tela das opções (HUD, história 007).

---

## Files

- `src/shared/Config/Accessibility.luau`
- `src/server/Combat/AssistModifiers.luau`
- `tests/unit/a11y/AssistModifiers.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/a11y/AssistModifiers.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/treino-e-despertar/story-002-prova-do-despertar.md`; `production/epics/combate/story-005-dano-e-critico.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`; `production/epics/personagem-e-controles/story-005-esquiva.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
