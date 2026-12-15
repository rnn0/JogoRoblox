# Story 003: Conjuntos de sorteio de cada Fragmento e poderes retirados

> **Epic**: Catálogo de poderes
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/catalogo-de-poderes.md`
**Requirement**: `TR-catalog-001`, `TR-roll-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006; ADR-0003: Remotes e validação
**ADR Decision Summary**: O catálogo fica em `src/shared/Config` (o cliente vê as mesmas chances que o servidor usa); o servidor decide; recusas vão por `Result("Denied")`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Luau puro.

**Control Manifest Rules (this layer)**:
- Required: negado por regra responde `Result("Denied", {action, reason})`
- Forbidden: números escritos à mão na interface
- Guardrail: —

---

## Acceptance Criteria

*From GDD `design/gdd/catalogo-de-poderes.md`, scoped to this story:*

- [ ] **GIVEN** 4 poderes ativos com rollWeight 1, **WHEN** o Fragmento de Poder pede as chances, **THEN** cada poder tem 25% e a soma é 100%.
- [ ] **GIVEN** o Fragmento do mundo do Espírito, **WHEN** pede o conjunto, **THEN** só aparecem `espirito_punho` e `espirito_tempo`, 50% cada.
- [ ] **GIVEN** todos os poderes de um estilo com `active = false`, **WHEN** o Fragmento daquele mundo é usado, **THEN** o uso é recusado, o Fragmento não é gasto e a mensagem "Nenhum poder disponível para este Fragmento" é enviada.
- [ ] **GIVEN** um poder retirado que o jogador já tem, **WHEN** o jogador o equipa, **THEN** ele funciona normalmente, e ele não aparece em nenhum conjunto de sorteio.

---

## Implementation Notes

- `CatalogPools.poolFor(catalog, fragmentType): {PowerEntry}` e `CatalogPools.chances(pool): {[powerId]: number}` (fórmula 2), puros.
- Conjunto vazio = Fragmento bloqueado (sem divisão por zero); a Roleta usa isso para recusar antes de gastar.
- Equipar valida só se o id existe no catálogo (ativo ou não), nunca se está ativo (regra 7).

---

## Out of Scope

- Épico Roleta: sorteio da raridade, garantia, poção e gasto do Fragmento.

---

## Files

- `src/shared/Catalog/CatalogPools.luau`
- `tests/unit/roll/Roll.spec.luau`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/catalog/CatalogPools.spec.luau` — must exist and pass

**Status**: [x] Criado (testes em tests/unit/roll/Roll.spec.luau)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md`
- Unlocks: épico Roleta de Fragmentos

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 4/4 por testes unitários
**Test Evidence**: tests/unit/roll/Roll.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- `CatalogPools.pick` devolve nil para conjunto vazio e o último poder se o número sorteado estourar por arredondamento · aguardando revisão
