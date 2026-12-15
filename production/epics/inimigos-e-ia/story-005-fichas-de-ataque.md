# Story 005: Fichas de ataque

> **Epic**: Inimigos e IA
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-???` — o registro não tem entrada para as fichas de ataque (regra 7).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — regra de jogo pura, sem decisão técnica própria; segue o padrão `new(deps)` do ADR-0006.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (Feature Layer)**:
- Required: valor `attackTokens` em dados
- Forbidden: nenhum específico
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md`, scoped to this story:*

- [ ] **GIVEN** 4 Capangas perseguindo o mesmo jogador, **WHEN** todos estão ao alcance com recarga pronta, **THEN** no máximo 2 mostram aviso ao mesmo tempo.
- [ ] **GIVEN** 2 jogadores e 6 inimigos, **WHEN** todos querem atacar, **THEN** até 4 atacam (2 em cada jogador).
- [ ] **GIVEN** um inimigo com ficha que é congelado no meio do aviso, **WHEN** fica congelado, **THEN** a ficha continua com ele; ao morrer ou retornar, a ficha volta.

---

## Implementation Notes

- `AttackTokens.new({ config })`: `tryTake(playerId, enemyId)`, `release(enemyId)`, `releaseAllFor(playerId)` (jogador morreu ou saiu).

---

## Out of Scope

- História 004: rondar a 6–8 studs quem ficou sem ficha.

---

## Files

- `src/server/Enemy/AttackTokens.luau`
- `tests/unit/enemy/AttackTokens.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/AttackTokens.spec.luau` — must exist and pass

**Status**: [x] Criado (341 testes ok no harness local; mutações checadas)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 (os dois primeiros por teste direto; o terceiro porque a ficha só sai por release/releaseEnemy/releaseAllFor, nunca por congelar)
**Deviations**: `release(playerId, enemyId)` leva o jogador, para casar com a interface que o EnemyBrain já usa; `releaseEnemy(enemyId)` e `held` foram acrescentados. Não ligado ao Main (história 007).
**Test Evidence**: tests/unit/enemy/AttackTokens.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Cada inimigo segura no máximo uma ficha; pedir de outro jogador com a ficha na mão falha · aguardando revisão
