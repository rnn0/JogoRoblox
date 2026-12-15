# Story 006: Crédito do abate e sinal de abate

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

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

src/shared/Signal.luau
src/shared/Types/Combat.luau
src/server/Combat/CreditLedger.luau
src/server/Combat/CombatEvents.luau
tests/unit/combat/CreditLedger.spec.luau
tests/unit/shared/Signal.spec.luau

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/CreditLedger.spec.luau` e `tests/unit/shared/Signal.spec.luau` — must exist and pass

**Status**: [x] Criado (7 + 5 testes; 199 ok no harness local)

---

## Dependencies

- Depends on: `production/epics/combate/story-005-dano-e-critico.md`
- Unlocks: `production/epics/economia/story-002-recompensa-por-abate.md`; `production/epics/missoes-e-npc/story-002-derrotar-explorar-tecnica.md`; `production/epics/treino-e-despertar/story-001-maestria-por-poder.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing (testes de unidade)
**Deviations**: ADVISORY — `CreditLedger` e `CombatEvents` ainda não estão criados no `Main.server` (evita variáveis sem uso); a história combate/007 liga os dois ao `Damage.apply`.
**Test Evidence**: tests/unit/combat/CreditLedger.spec.luau (7) e tests/unit/shared/Signal.spec.luau (5); 199 ok no harness local; Studio ainda não rodado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- `KillInfo` segue a história (`targetId, kind, killerUserId, creditUserIds, position, at`), não o texto do ADR (`targetType, isBoss`) (`src/shared/Types/Combat.luau`) · mantida 2026-12-15
- A lista de crédito sai em ordem crescente de userId; 10% exatos contam (com folga de 1e-9) (`CreditLedger.creditList`) · mantida 2026-12-15
- O assassino é o autor do último golpe válido; dano NaN, 0 ou negativo é ignorado (`CreditLedger.add`) · mantida 2026-12-15
- Um ouvinte do sinal que dá erro não impede os outros; o erro vai para o log da rede (`Signal.Fire`) · mantida 2026-12-15
- Ouvinte ligado durante um `Fire` só é chamado no próximo; desligado durante o `Fire` é pulado (`Signal.Fire`) · mantida 2026-12-15
