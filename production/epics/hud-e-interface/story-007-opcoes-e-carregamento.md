# Story 007: Opções salvas e tela de carregamento

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador; ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: As opções ficam no campo `settings` do save, mudadas só pelo `PlayerData` a partir de um pedido validado; a tela de carregamento espera o `State` inicial.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Volumes aplicados nos `SoundGroup` da história 003 de Efeitos.

**Control Manifest Rules (this layer)**:
- Required: opções pelo `PlayerData`; valores validados no servidor
- Forbidden: guardar opção só no cliente; desligar aviso vermelho ou som de aviso
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md` e Efeitos (regra 18), scoped to this story:*

- [ ] **GIVEN** o jogador muda o tremor para 50% e esconde números de aliados, **WHEN** sai e volta, **THEN** as opções continuam iguais.
- [ ] **GIVEN** a tela de Opções, **WHEN** o jogador procura desligar o aviso vermelho, **THEN** não há essa opção.
- [ ] **GIVEN** as telas de Opções e de Carregamento (com uma mensagem de erro calma), **WHEN** abertas, **THEN** há captura retida de cada uma.

---

## Implementation Notes

- Pedido `Settings.Set` no `NetSchema` com validação de faixa (tremor 1/0,5/0; tamanho 0,9/1,0/1,15).

---

## Out of Scope

- Dados do jogador, história 002: as falhas ao carregar em si.

---

## Files

- `src/client/Hud/Screens/OptionsScreen.luau`
- `src/client/Hud/Screens/LoadingScreen.luau`
- `src/shared/Net/NetSchema.luau` (entrada `Settings.Set`)
- `tests/unit/hud/SettingsValidation.spec.luau`
- `production/qa/evidence/hud-story-007-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas em `production/qa/evidence/hud-story-007-evidence.md` (e `tests/unit/hud/SettingsValidation.spec.luau` passando)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-003-telas-e-pedidos.md`; `production/epics/dados-do-jogador/story-002-falhas-ao-carregar.md`; `production/epics/efeitos-e-sons/story-003-sons-e-volume.md`
- Unlocks: `production/epics/hud-e-interface/story-008-playtest-da-interface.md`
