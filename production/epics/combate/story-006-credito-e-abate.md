# Story 006: Crédito do abate e sinal de abate

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 4)
**ADR Decision Summary**: `CreditLedger` soma o dano de cada jogador por inimigo vivo; na morte, `creditUserIds` = jogadores ainda no servidor com dano ≥ 10% da vida máxima e `killerUserId` = último golpe processado. `CombatEvents.Killed`, `PerfectDodge`, `CounterHit` e `PlayerDied` são sinais em memória (`Signal`, nosso, sem `BindableEvent`) e quem escuta não pode esperar.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; nenhuma API do Roblox.

**Control Manifest Rules (this layer)**:
- Required: sinais criados no `Main.server` e passados por `new(deps)`
- Forbidden: yield dentro de quem escuta o sinal
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** jogador A com 9% e B com 91% do dano, **WHEN** o inimigo morre, **THEN** `Killed` leva só B; **GIVEN** A com 10%, **THEN** leva os dois.
- [ ] **GIVEN** dois golpes de jogadores diferentes matam no mesmo quadro, **WHEN** processa, **THEN** os dois têm crédito (se passaram de 10%) e o `killerUserId` é o processado por último.
- [ ] **GIVEN** um jogador com 50% do dano sai do servidor, **WHEN** o inimigo morre, **THEN** ele não está no `Killed`.

---

## Implementation Notes

- `Signal.new()` com `Connect`, `Fire`, `DisconnectAll`; `Fire` chama em ordem, sem `task.spawn`.
- `CreditLedger.new({ config })`: `add(target, attacker, amount)`, `creditList(target, maxHp, presentUserIds)`, `reset(target)`; zera no renascer e na volta curada ao acampamento.
- `KillInfo` = `{ targetId, kind, killerUserId, creditUserIds, position, at }`.

---

## Out of Scope

- Economia, Missões, Treino: o que cada um faz com o `Killed`.
- Aviso "Ajude mais para ganhar recompensa" (épico HUD).

---

## Files

- `src/shared/Signal.luau`
- `src/server/Combat/CreditLedger.luau`
- `src/server/Combat/CombatEvents.luau`
- `tests/unit/combat/CreditLedger.spec.luau`
- `tests/unit/shared/Signal.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/CreditLedger.spec.luau` e `tests/unit/shared/Signal.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/combate/story-005-dano-e-critico.md`
- Unlocks: `production/epics/economia/story-002-recompensa-por-abate.md`; `production/epics/missoes-e-npc/story-002-derrotar-explorar-tecnica.md`; `production/epics/treino-e-despertar/story-001-maestria-por-poder.md`
