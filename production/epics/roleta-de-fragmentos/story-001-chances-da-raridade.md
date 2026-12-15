# Story 001: Chances da raridade, poção e garantia

> **Epic**: Roleta de Fragmentos
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: Todo sorteio usa o `rng: () -> number` injetado (um `Random.new()` do servidor; testes com semente fixa). Nenhum módulo chama `math.random`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (Feature Layer, onde o manifesto põe a Roleta)**:
- Required: todo sorteio pelo `rng` injetado; chances em dados
- Forbidden: `math.random`; números escritos na interface
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md`, scoped to this story:*

- [ ] **GIVEN** sem poção e `pityCount` 0, **WHEN** 1.000.000 rolagens simuladas com semente fixa, **THEN** cada raridade fica a ±0,2 ponto percentual da tabela (55/27/12/5/1).
- [ ] **GIVEN** poção ativa, **WHEN** calcula as chances, **THEN** são 50,5 / 29,7 / 13,2 / 5,5 / 1,1 e somam 100.
- [ ] **GIVEN** `pityCount` 49, com ou sem poção, **WHEN** calcula, **THEN** só Lendário e Insano entram, com 83,33% e 16,67%.

---

## Implementation Notes

- `RarityOdds.chances(pityCount, luckActive, cfg) → {[Rarity]: number}` (fórmulas 1 e 2) e `RarityOdds.pick(chances, rng)`.
- `RollConfig` em `src/shared/Config/Roll.luau`: `baseChance`, `pityThreshold` 50, `luckBonus` 1,10 (validar ≤ 1,25), `revealTime` 2,5, `revealSkipAfter` 0,8.
- Fica em `shared` de propósito: o painel mostra estes mesmos números (história 004).

---

## Out of Scope

- História 002: o contador da garantia no save.

---

## Files

- `src/shared/Config/Roll.luau`
- `src/shared/Roll/RarityOdds.luau`
- `tests/unit/roll/Roll.spec.luau`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/roll/RarityOdds.spec.luau` — must exist and pass

**Status**: [x] Criado (484 testes ok no harness local; mutações checadas)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/roleta-de-fragmentos/story-002-rolar-e-gravar.md`, `production/epics/roleta-de-fragmentos/story-003-tabela-de-chances.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 por testes unitários
**Test Evidence**: tests/unit/roll/Roll.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- A semente do teste de 1.000.000 sorteios é um gerador Park-Miller fixo (sem `Random`), para o teste rodar igual em qualquer lugar · aguardando revisão
- `Roll.check` valida baseChance somando 1, luckBonus ≤ 1,25 e revealSkipAfter < revealTime · aguardando revisão
