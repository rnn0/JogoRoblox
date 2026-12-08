# Story 006: Telas do Mercador, do Mestre, das missões e do Mapa

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: Comprar, despertar e aceitar/entregar missão são pedidos (`Shop.Buy`, `Train.Awaken`, `Quest.*`); "Voltar para a praça" também é pedido.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Abrem com F perto do NPC (até 15 studs) ou M para o Mapa.

**Control Manifest Rules (this layer)**:
- Required: ações por pedido; motivo na recusa
- Forbidden: preço ou limite calculado no cliente
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** cada tela (Mercador, Mestre, NPC de missão, Mapa), **WHEN** aberta, **THEN** há uma captura retida com o conteúdo da tabela de telas do GDD.
- [ ] **GIVEN** o Mestre com a Prova não feita, **WHEN** a tela abre, **THEN** o botão Despertar está cinza e mostra o que falta.

---

## Implementation Notes

- Mercador e poções estão na lista de cortes: se forem cortados, a tela do Mercador sai desta história.

---

## Out of Scope

- Missões e NPC, história 008: ícones sobre os NPCs.

---

## Files

- `src/client/Hud/Screens/ShopScreen.luau`
- `src/client/Hud/Screens/MasterScreen.luau`
- `src/client/Hud/Screens/QuestDialog.luau`
- `src/client/Hud/Screens/MapScreen.luau`
- `production/qa/evidence/hud-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: capturas retidas em `production/qa/evidence/hud-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-003-telas-e-pedidos.md`; `production/epics/economia/story-003-mercador-e-limites.md`; `production/epics/treino-e-despertar/story-003-despertar-no-mestre.md`; `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`
- Unlocks: `production/epics/hud-e-interface/story-008-playtest-da-interface.md`
