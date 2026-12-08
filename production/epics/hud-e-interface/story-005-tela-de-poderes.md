# Story 005: Tela de Poderes (inventário)

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: Equipar, trocar de espaço e Liberar são pedidos (`Loadout.Equip`, `Roll.Release`); a tela só mostra o que o `State` diz.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Cartões em `ScrollingFrame`; arrastar ou clicar para os espaços 1/2/3.

**Control Manifest Rules (this layer)**:
- Required: ações por pedido; raridade com 3 sinais
- Forbidden: mudar o equipado em combate
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** um poder Insano no inventário, **WHEN** a tela Poderes mostra o cartão, **THEN** ele tem moldura entalhada invertida e 5 estrelas, além da cor.
- [ ] **GIVEN** a tela aberta em combate, **WHEN** o jogador tenta equipar, **THEN** o botão está cinza com o motivo; trocar o ativo com 1/2/3 continua funcionando.
- [ ] **GIVEN** a tela Poderes aberta, **WHEN** se tira a captura, **THEN** ela fica retida com cartões de cada raridade.

---

## Implementation Notes

- Nome longo corta com "…" e mostra inteiro ao passar o mouse; Liberar pede confirmação em Lendário ou melhor (Roleta, regra 14).

---

## Out of Scope

- Roleta, história 005: o painel da roleta e a revelação.

---

## Files

- `src/client/Hud/Screens/PowersScreen.luau`
- `src/client/Hud/Screens/PowerCard.luau`
- `production/qa/evidence/hud-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas em `production/qa/evidence/hud-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-003-telas-e-pedidos.md`; `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`; `production/epics/roleta-de-fragmentos/story-006-liberar-poder.md`
- Unlocks: `production/epics/hud-e-interface/story-008-playtest-da-interface.md`
