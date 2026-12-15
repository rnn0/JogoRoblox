# Story 001: Ciclo de uma habilidade (preparar, sair, recarregar)

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-???` — o registro não tem entrada para o ciclo comum das habilidades (regras 1–3, tabela de estados).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: `Combat.Ability(slot, aimDir, origin, pressTime)` passa no `RemoteGate`; a recarga é conferida no servidor com `GetServerTimeNow()` e começa quando o uso é aceito; negado responde `Result("Denied", {action, reason, cooldownEndsAt})`; `hitTime = acceptedTime + windup`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (this layer)**:
- Required: o servidor decide; recargas com `GetServerTimeNow()`; números do Catálogo
- Forbidden: `RemoteFunction`; confiar em recarga do cliente
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md`, scoped to this story:*

- [ ] **GIVEN** a Rajada usada em 10 s, **WHEN** o jogador pede de novo em 15,9 s, **THEN** é negado; em 16,0 s, aceito.
- [ ] **GIVEN** uma habilidade em preparação, **WHEN** o jogador pede outra habilidade ou M1, **THEN** é negado.
- [ ] **GIVEN** uma habilidade em preparação, **WHEN** o jogador esquiva, **THEN** a habilidade é cancelada sem golpe e a recarga continua contando.

---

## Implementation Notes

- `AbilityRunner.new({ clock, catalog, state, cooldowns })` por jogador: `Ready → Preparing → Active → Cooldown`; atordoamento e morte também cancelam a preparação.
- Cada tipo (golpe, projétil, avanço, área no alvo, defesa, controle) é um "executor" plugado no runner (histórias 003–007).
- Recargas separadas por poder (trocar de poder não zera, Personagem Edge Cases).

---

## Out of Scope

- Histórias 003–007: o que cada tipo faz quando sai.

---

## Files

- `src/server/Abilities/AbilityRunner.luau`
- `tests/unit/abilities/AbilityRunner.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/abilities/AbilityRunner.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/combate/story-004-estados-de-combate.md`; `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md`
- Unlocks: `production/epics/habilidades-qer/story-003-golpes-e-area-no-alvo.md` a `story-007-escudo-e-contra-ataque.md`

## Files
- src/server/Combat/AbilityState.luau
- src/server/Main.server.luau (Combat.Ability, trava do M1, cancelar com esquiva)
- src/shared/Input/ActionGate.luau (esquiva pode cancelar o preparo)
- tests/unit/combat/AbilityState.spec.luau

## Completion Notes
Feito em modo automático (Renan, 2026-12-15); revisão: self, no independent review. Falta a conferência no Studio (production/qa/evidence/habilidades-qer 001/003 evidence). Atordoamento não cancela o preparo ainda (só a morte e a esquiva).

## Calls beyond the design
- A esquiva cancela a habilidade em preparo (GDD Habilidades regra 3 e esta história); o GDD de Personagem dizia o contrário e foi ajustado · aguardando revisão
- Recarga por `poder.tecla`, gasta ao aceitar, mesmo se a esquiva cancelar · aguardando revisão
