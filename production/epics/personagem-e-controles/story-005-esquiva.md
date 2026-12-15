# Story 005: Esquiva com folga do servidor

> **Epic**: Personagem e controles
> **Status**: In Review
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-001`, `TR-char-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Autoridade do movimento; ADR-0001: Acerto e esquiva com latência; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: O impulso sai na hora no cliente com `LinearVelocity` (`MaxForce` finito); o servidor aceita `Combat.Dodge(moveDir, pressTime)` no `RemoteGate`, chama `MovementGuard:grant` no mesmo handler e marca `iframes` no `CombatState` a partir do `acceptedTime`; a invencibilidade vale se `acceptedTime ≤ T + lateDodgeGrace` e `T < acceptedTime + dodgeIFrames`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `LinearVelocity` com `VelocityConstraintMode.Plane` (só horizontal); conferir no Studio que bater na parede para o impulso sem atravessar.

**Control Manifest Rules (this layer)**:
- Required: `grant` no handler que aceita; impulso com `LinearVelocity` e `MaxForce` finito; recarga com `GetServerTimeNow()`
- Forbidden: `BodyVelocity`; só `AssemblyLinearVelocity` para impulso; confiar na posição final do cliente
- Guardrail: `MovementGuard` 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md` (regra 5, fórmula 2, Edge Cases), scoped to this story:*

- [ ] **GIVEN** nenhuma tecla de movimento, **WHEN** o jogador aperta Shift, **THEN** ele vai ~13 studs para trás (60 × 0,22) e o `MovementGuard` não corrige (Studio, ping baixo).
- [ ] **GIVEN** uma esquiva aceita com `acceptedTime` t, **WHEN** um golpe bate em t + 0,35, **THEN** não há dano; em t + 0,45, há (spec com `LagComp.dodgeCovers`).
- [ ] **GIVEN** uma esquiva aceita, **WHEN** o jogador aperta Shift de novo antes de 1,2 s, **THEN** o servidor responde `Result("Denied", {action="Dodge", reason, cooldownEndsAt})` e o cliente não faz o impulso.
- [ ] **GIVEN** o jogador no ar, **WHEN** esquiva duas vezes no mesmo pulo, **THEN** só a primeira sai.

---

## Implementation Notes

- Cliente: `Dodge.start(moveDir)` cria o `LinearVelocity` por `dodgeDuration`, mostra o rastro (placeholder até o épico Efeitos) e envia `Combat.Dodge(moveDir, pressTime)`.
- Servidor: handler `Combat.Dodge` no `NetSchema`; estado: vivo, não atordoado, sem `windup`; aceita → `MovementGuard:grant(player, dodgeDistance + 4)` e `CombatState:setEffect(player, "iframes", acceptedTime + dodgeIFrames)`.
- `dodgeDistance` vem da fórmula 2; a folga de movimento é a distância da ação aceita + 4 studs (GDD de Rede).

---

## Out of Scope

- Épico Combate: esquiva perfeita ("PERFEITO!") e contra-ataque.
- Épico Efeitos e sons: rastro final na cor do estilo.

---

## Files

- `src/client/Input/Dodge.luau`
- `src/shared/Input/DodgeDirection.luau`
- `src/server/Combat/DodgeHandler.luau`
- `src/server/Main.server.luau`
- `tests/unit/combat/DodgeHandler.spec.luau`
- `tests/unit/input/ActionGate.spec.luau`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/combat/DodgeHandler.spec.luau` passando + playtest no Studio documentado em `production/qa/evidence/personagem-story-005-evidence.md`

**Status**: [x] Criado (462 testes ok no harness local; mutações checadas; falta o teste no Studio)

---

## Dependencies

- Depends on: `production/epics/personagem-e-controles/story-004-bloqueios-por-estado.md`; `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`; `production/epics/combate/story-001-relogio-e-compensacao.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/personagem-e-controles/story-006-sentir-os-controles.md`, `production/epics/rede-e-validacao/story-005-teste-com-ping-alto.md`

## Completion Notes
**Completed**: aguardando o teste no Studio (production/qa/evidence/personagem-story-004-005-evidence.md)
**Criteria**: 2/4 por testes (esquiva cobre golpe em t+0,35 e não em t+0,45: LagComp.dodgeCovers + DodgeHandler; recusa na recarga); 13 studs e parede só no Studio; o `MovementGuard` não corrige (ainda não existe)
**Deviations**: sem `MovementGuard:grant`
**Test Evidence**: tests/unit/combat/DodgeHandler.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Esquiva com `LinearVelocity` em modo Plane, força máxima 100000 (finita), vale só no plano horizontal · aguardando revisão
- Esquiva negada devolve `Result("Denied", {action, reason="cooldown", cooldownEndsAt})`; o cliente não desfaz o impulso, só segura a recarga local · aguardando revisão
- `MovementGuard:grant` ainda não existe: o impulso não tem folga no servidor (a guarda de movimento chega em outra história) · aguardando revisão
- "Só uma esquiva por pulo" vale pela recarga de 1,2 s, sem regra extra no ar · aguardando revisão
