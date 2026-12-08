# Story 002: Combo M1 e fila de entrada

> **Epic**: Personagem e controles
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-???` — o registro não tem entrada para o combo e a fila; são regras do cliente. O `pressTime` que sai daqui alimenta `TR-char-001` (esquiva justa com ping).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: Todo pedido de luta leva o `pressTime` (hora do servidor em que a tecla foi apertada); o servidor aceita `clamp(pressTime, receiveTime − playerRewind, receiveTime)`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `pressTime` = `workspace:GetServerTimeNow()` no momento do `InputBegan`; entradas com `gameProcessedEvent` (clique na interface) são ignoradas.

**Control Manifest Rules (this layer)**:
- Required: tempo de combate em `GetServerTimeNow()`; valores em `ControlsConfig`; relógio injetado nos specs
- Forbidden: mandar dano ou alvo do cliente
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md`, scoped to this story:*

- [ ] **GIVEN** combo no 2º golpe, **WHEN** passam 1,1 s sem clique e o jogador clica, **THEN** sai o 1º golpe.
- [ ] **GIVEN** Shift e Q no mesmo frame, **WHEN** a entrada é processada, **THEN** a esquiva sai e o Q é descartado.
- [ ] **GIVEN** Q apertado 0,10 s antes do fim da esquiva, **WHEN** a esquiva termina, **THEN** o Q sai na hora.

---

## Implementation Notes

- `ComboTracker.new({ clock, cfg })`: `next(now) → step (1..4)`; volta a 1 se `now − lastAt > comboReset`; segurar o botão repete no ritmo de `m1Cooldown`.
- `InputBuffer.new({ clock, cfg })`: guarda só a **última** entrada apertada até `inputBuffer` (0,15 s) antes do fim da ação atual; mais cedo que isso é descartada. Esquiva tem prioridade sobre Q/E/R no mesmo frame.
- Esquiva pode cancelar o fim de um M1, mas não uma habilidade em preparação (a checagem de estado fica na história 004).
- Ao perder o foco da janela (`WindowFocusReleased`), soltar todas as entradas seguradas.

---

## Out of Scope

- História 004: bloqueios por estado (atordoado, menu, preparando).
- História 005: impulso da esquiva.
- Épico Combate: o servidor decidir se o golpe acertou.

---

## Files

- `src/client/Input/ComboTracker.luau`
- `src/client/Input/InputBuffer.luau`
- `tests/unit/input/ComboTracker.spec.luau`
- `tests/unit/input/InputBuffer.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/input/ComboTracker.spec.luau` e `tests/unit/input/InputBuffer.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/personagem-e-controles/story-001-mira-e-valores.md`
- Unlocks: `production/epics/personagem-e-controles/story-004-bloqueios-por-estado.md`, `production/epics/personagem-e-controles/story-005-esquiva.md`
