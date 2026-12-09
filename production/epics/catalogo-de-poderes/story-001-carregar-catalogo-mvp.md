# Story 001: Projeto Rojo e catálogo do MVP carregando com validação

> **Epic**: Catálogo de poderes
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/gdd/catalogo-de-poderes.md`
**Requirement**: `TR-catalog-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes
**ADR Decision Summary**: Projeto Rojo com `src/server`, `src/client`, `src/shared`, `src/packages`; um único script de entrada por lado; valores de jogo em `src/shared/Config/`; testes `*.spec.luau` em `tests/` com o `TestKit`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Rojo 7.7.0 via Rokit; `require` por instância, sem `require` por texto.

**Control Manifest Rules (this layer)**:
- Required: só `Main.server.luau`/`Main.client.luau` como scripts; módulos com estado recebem `new(deps)`; valores em `src/shared/Config/`; todo módulo de lógica com `.spec.luau`
- Forbidden: `require` de `prototypes/`; instâncias criadas à mão nas pastas do Rojo
- Guardrail: o catálogo carrega uma vez ao ligar o servidor; nada por quadro

---

## Acceptance Criteria

*From GDD `design/gdd/catalogo-de-poderes.md`, scoped to this story (e ADR-0006 Validation Criteria para o projeto):*

- [ ] `rojo build default.project.json` e `rojo build test.project.json` funcionam; o lugar de teste imprime `[Testes] N ok, 0 falharam` ao apertar Run (ADR-0006).
- [ ] **GIVEN** o catálogo do MVP, **WHEN** o servidor liga, **THEN** ele carrega 2 estilos, 4 poderes, 12 habilidades e 5 raridades, sem erro no Output.
- [ ] **GIVEN** um catálogo com uma habilidade de cooldown 0, **WHEN** o servidor tenta carregar, **THEN** ele recusa a versão nova, mantém a anterior e mostra o erro.
- [ ] **GIVEN** cada poder ativo, **WHEN** o teste de orçamento roda, **THEN** `power_dps` fica entre 36 e 44.

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- O esqueleto do projeto já existe (criado pelo `/test-setup`): `default.project.json`, `test.project.json`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `tests/TestKit/` e `tests/runner/TestRunner.server.luau`. Esta história confere que os dois builds funcionam no PC do Renan e acrescenta o catálogo.
- Catálogo como dados em `src/shared/Config/Catalog.luau` (estilos, poderes, habilidades, raridades, tipos de Fragmento), com os valores das tabelas do GDD e de `habilidades-qer.md`.
- Um módulo puro `CatalogValidator` confere: ids únicos; `cooldown > 0`, `baseDamage > 0`, `rarityMult > 0`, `rollWeight > 0`; toda habilidade de dano tem forma de área. Recusa o catálogo inteiro se algo falha (Edge Cases do GDD) e mantém o anterior.
- `power_dps` (fórmula 3 do Catálogo) calculado num helper puro, usado só no teste de orçamento.
- Ids nunca mudam nem são apagados (regra 6).

---

## Out of Scope

- Story 002: fórmula de dano.
- Story 003: conjuntos de sorteio.
- Story 004: ids desconhecidos no save.

---

## Files

- `src/shared/Catalog/CatalogTypes.luau` (new: tipos do catálogo)
- `src/shared/Catalog/CatalogValidator.luau` (new: validação, orçamento de dano)
- `src/shared/Catalog/CatalogStore.luau` (new: guarda o catálogo e mantém o anterior se o novo for inválido)
- `src/shared/Config/Catalog.luau` (new: dados do MVP)
- `src/server/Main.server.luau` (modified: carrega o catálogo ao ligar)
- `tests/unit/catalog/CatalogValidator.spec.luau` (new: 26 testes)
- `tests/unit/catalog/CatalogStore.spec.luau` (new: 6 testes)

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/catalog/CatalogValidator.spec.luau`
**What to test**:
- Catálogo do MVP válido: 2 estilos, 4 poderes, 12 habilidades, 5 raridades, sem erro.
- Valor fora do intervalo é recusado e a versão anterior continua valendo: `cooldown` 0 (e < 2), `baseDamage` ≤ 0, `rollWeight` ≤ 0, raridade sem cor.
- Orçamento (fórmula 3): cada poder ativo tem `power_dps` entre 36 e 44.
- Aviso (não erro) para poder ativo sem forma de Despertar.

**Edge cases to cover**:
- Limites do orçamento: `power_dps` exatamente 36 e 44 passam; 35,9 e 44,1 falham (catálogo de teste montado no spec).
- `cooldown` exatamente 2 passa.
- Catálogo vazio ou sem raridades é recusado.

**Estimated test count**: ~8

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/catalog/CatalogValidator.spec.luau` — must exist and pass

**Status**: [x] Created — 32 testes novos; Studio 2026-12-09: `[Testes] 37 ok, 0 falharam` (`production/qa/evidence/story-001-carregar-catalogo-mvp/studio-37-ok.png`)

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/catalogo-de-poderes/story-002-formula-de-dano.md`, `production/epics/catalogo-de-poderes/story-003-conjuntos-de-sorteio.md`

---

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 4/4 passing
**Deviations**: None. Extra files beyond the story's list: `CatalogTypes.luau`, `CatalogStore.luau` (needed to keep the previous valid catalog) and the `Main.server.luau` wiring.
**Test Evidence**: `tests/unit/catalog/CatalogValidator.spec.luau`, `tests/unit/catalog/CatalogStore.spec.luau`; Studio run `production/qa/evidence/story-001-carregar-catalogo-mvp/studio-37-ok.png` (37 ok, taken before the review added 1 test; 38 now)
**Reviewed by**: /code-review (roblox-specialist engine review; 3 findings fixed)

## Calls beyond the design
- Projectile hit widths: Lâminas Suspensas 2, Punho Foguete 3 (`src/shared/Config/Catalog.luau`) · kept 2026-12-09
- Short descriptions of the 4 powers (`src/shared/Config/Catalog.luau`) · kept 2026-12-09
- Awakening form ids `<powerId>_desperto` (`src/shared/Config/Catalog.luau`) · kept 2026-12-09
