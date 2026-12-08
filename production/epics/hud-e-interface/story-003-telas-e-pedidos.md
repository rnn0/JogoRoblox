# Story 003: Telas, teclas e pedidos ao servidor

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: A UI só pede; o servidor decide e responde com `Result`. Sem `RemoteFunction`: o botão espera a resposta e mostra o motivo se for negado.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; o estado "em combate" vem do `State` (levou ou deu dano nos últimos 5 s).

**Control Manifest Rules (this layer)**:
- Required: toda ação é um pedido; motivo mostrado na recusa
- Forbidden: repetir pedido sozinho; `RemoteFunction`
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** o jogador em combate, **WHEN** clica em ROLAR, **THEN** nada é pedido ao servidor e aparece o motivo.
- [ ] **GIVEN** a Roleta aberta, **WHEN** o jogador aperta Tab, **THEN** a Roleta fecha e Poderes abre.
- [ ] **GIVEN** um pedido sem resposta, **WHEN** passam 5 s, **THEN** o botão mostra "Tente de novo" e nenhum pedido extra foi enviado.
- [ ] **GIVEN** uma tela aberta, **WHEN** o jogador morre ou se afasta mais de 15 studs do NPC, **THEN** a tela fecha.

---

## Implementation Notes

- `ScreenRouter` (uma tela por vez; Tab, M, Esc, F) e `RequestButton` (estado carregando/negado/tente de novo).
- Telas abertas em combate ficam semitransparentes; nenhuma abre sozinha.

---

## Out of Scope

- Histórias 005 e 006: o conteúdo de cada tela.

---

## Files

- `src/client/Hud/ScreenRouter.luau`
- `src/client/Hud/RequestButton.luau`
- `tests/unit/hud/ScreenRouter.spec.luau`
- `tests/unit/hud/RequestButton.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: os 2 arquivos de teste acima — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/hud-e-interface/story-005-tela-de-poderes.md`, `production/epics/hud-e-interface/story-006-telas-dos-npcs-e-mapa.md`, `production/epics/hud-e-interface/story-007-opcoes-e-carregamento.md`
