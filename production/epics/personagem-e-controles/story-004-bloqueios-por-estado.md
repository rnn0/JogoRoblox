# Story 004: Atordoado, menu e preparando no cliente

> **Epic**: Personagem e controles
> **Status**: In Review
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 2); ADR-0003: Remotes e validação
**ADR Decision Summary**: O servidor escreve no personagem os atributos `CombatState` e `StunEndsAt` (hora do servidor); o cliente dono aplica o efeito (atordoado anda a 30% e não usa M1/Q/E/R/esquiva até `StunEndsAt`). O servidor continua recusando no `RemoteGate`; o bloqueio do cliente é só para a tela não mentir.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `GetAttributeChangedSignal("StunEndsAt")`; comparar com `workspace:GetServerTimeNow()`.

**Control Manifest Rules (this layer)**:
- Required: a decisão do servidor é a que vale; o cliente só espelha
- Forbidden: o servidor ler `Humanoid.WalkSpeed` ou estado do cliente
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md` (regra 6, tabela de estados), scoped to this story:*

- [ ] **GIVEN** `StunEndsAt` = agora + 0,3, **WHEN** o jogador clica, aperta Q ou Shift, **THEN** nada sai e a velocidade é 30% (4,8); depois de `StunEndsAt`, tudo volta.
- [ ] **GIVEN** a tela da roleta aberta, **WHEN** o jogador clica ou aperta Q, **THEN** nada sai, e andar continua a 16.
- [ ] **GIVEN** uma habilidade em preparação (`windup`), **WHEN** o jogador aperta outra habilidade ou Shift, **THEN** nada sai; durante o fim de um M1, Shift sai.

---

## Implementation Notes

- `ActionGate.can(action, snapshot, now): boolean` é pura; `snapshot` = `{ combatState, stunEndsAt, menuOpen, windupEndsAt, m1Active }`.
- `Morto` bloqueia tudo; `Atacando (M1)` anda a 50% (tabela de estados do GDD).
- O `CharacterController` do cliente aplica `WalkSpeed` a partir de `ActionGate.walkFactor(snapshot, now)` e de `ControlsConfig.walkSpeed`.

---

## Out of Scope

- Épico Combate: `CombatState` no servidor e a recusa no `RemoteGate`.
- Épico HUD: abrir e fechar a roleta (aqui só se lê `menuOpen`).

---

## Files

- `src/shared/Input/ActionGate.luau`
- `src/client/Input/CharacterController.luau`
- `src/client/Main.client.luau`
- `tests/unit/input/ActionGate.spec.luau`
- `production/qa/evidence/personagem-story-004-005-evidence.md`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/input/ActionGate.spec.luau` — must exist and pass

**Status**: [x] Criado (462 testes ok no harness local; mutações checadas; falta o teste no Studio)

---

## Dependencies

- Depends on: `production/epics/personagem-e-controles/story-002-combo-e-fila.md`
- Unlocks: `production/epics/personagem-e-controles/story-005-esquiva.md`

## Completion Notes
**Completed**: aguardando o teste no Studio (production/qa/evidence/personagem-story-004-005-evidence.md)
**Criteria**: 3/3 por testes unitários (ActionGate); a velocidade e o bloqueio na tela só se veem no Studio
**Deviations**: nenhuma
**Test Evidence**: tests/unit/input/ActionGate.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- `ActionGate` mora em src/shared/Input (não em src/client) para os testes do servidor alcançarem · aguardando revisão
- Bater anda a 50% (`m1WalkFactor` em Config/Controls) pelo tempo de `m1Cooldown` depois de cada golpe · aguardando revisão
- `menuOpen` e `windupEndsAt` ficam fixos (falso/nil) até HUD e Habilidades; o bloqueio de habilidade em preparo está na lógica e testado · aguardando revisão
