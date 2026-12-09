# Story 002: Fórmula de dano de uma habilidade

> **Epic**: Catálogo de poderes
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/gdd/catalogo-de-poderes.md`
**Requirement**: `TR-catalog-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate; ADR-0006
**ADR Decision Summary**: Todo dano passa por `Damage.apply`; o valor base vem do Catálogo (base × raridade × despertar) e o crítico é sorteado depois, com `rng` injetado.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Luau puro, sem API da engine.

**Control Manifest Rules (this layer)**:
- Required: números em config; funções puras testáveis
- Forbidden: `math.random`
- Guardrail: —

---

## Acceptance Criteria

*From GDD `design/gdd/catalogo-de-poderes.md`, scoped to this story:*

- [ ] **GIVEN** uma habilidade com baseDamage 20, raridade Insano (1,25) e awakenMult 1,00, **WHEN** o dano é calculado, **THEN** o resultado é 25.
- [ ] **GIVEN** baseDamage 20, raridade Comum e awakenMult 1,50, **WHEN** o dano é calculado, **THEN** o resultado (30) é maior que o do mesmo golpe Insano não desperto (25).
- [ ] **GIVEN** baseDamage 4 (mínimo), Comum, não desperto, **WHEN** o dano é calculado, **THEN** o resultado é 4 (nunca 0).

---

## Implementation Notes

- `CatalogMath.abilityDamage(baseDamage, rarityMult, awakenMult): number` em `src/shared/Catalog/`, arredonda **só no final** (GDD fórmula 1: Insano desperto 37,5 → 38).
- O crítico **não** entra aqui (ADR-0007, `Damage.apply` passo 3).

---

## Out of Scope

- Épico Combate: `Damage.apply` e crítico.

---

## Files

- `src/shared/Catalog/CatalogMath.luau` (new: `abilityDamage`)
- `tests/unit/catalog/CatalogMath.spec.luau` (new: 5 testes)

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/catalog/CatalogMath.spec.luau`
**What to test**:
- baseDamage 20 × Insano 1,25 × awakenMult 1,00 = 25.
- baseDamage 20 × Comum × awakenMult 1,50 = 30 > 25.
- baseDamage 4, Comum, não desperto = 4 (nunca 0).

**Edge cases to cover**:
- Todas as 5 raridades (1,00 a 1,25) com baseDamage 20.
- Arredondamento: o resultado é inteiro e segue a regra do GDD; um caso que cai em ,5.

**Estimated test count**: ~5

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/catalog/CatalogMath.spec.luau` — must exist and pass

**Status**: [x] Created — 5 testes; Studio 2026-12-09: `[Testes] 43 ok, 0 falharam` (`production/qa/evidence/story-002-formula-de-dano/studio-43-ok.png`)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md`
- Unlocks: épico Combate (dano)

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 3/3 passing
**Deviations**: None
**Test Evidence**: `tests/unit/catalog/CatalogMath.spec.luau` (5 testes); Studio `[Testes] 43 ok, 0 falharam` em `production/qa/evidence/story-002-formula-de-dano/studio-43-ok.png`
**Reviewed by**: self, no independent review

## Calls beyond the design
- none beyond the design
