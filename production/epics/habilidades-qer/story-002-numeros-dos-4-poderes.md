# Story 002: Números dos 4 poderes e orçamento de dano

> **Epic**: Habilidades Q/E/R
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-???` — o registro não tem entrada para os números das habilidades; o orçamento usa a fórmula 3 do Catálogo (`TR-catalog-*`).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes
**ADR Decision Summary**: Os números moram no Catálogo (`src/shared/Config/`), validado ao iniciar e testado sem o Roblox rodando.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Só dados e conta.

**Control Manifest Rules (this layer)**:
- Required: números no Catálogo; spec de dados
- Forbidden: número de jogo no código das habilidades
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md`, scoped to this story:*

- [ ] **GIVEN** os 4 poderes do MVP, **WHEN** o teste de orçamento roda, **THEN** cada um fica entre 36 e 44 de dano médio por segundo com crítico (Punho 39,8; Tempo 39,8; Broca 40,0; Núcleo 39,3).
- [ ] **GIVEN** os 4 poderes, **WHEN** calcula o ritmo (fórmula 3), **THEN** todos ficam entre 1,7 e 3,0 s (Punho 1,85; Broca 2,22).

---

## Implementation Notes

- Preencher no Catálogo as 4 tabelas do GDD (área, `windup`, dano × acertos, recarga, reação, `targetsFactor`), se a história 001 do Catálogo ainda não as tiver todas.
- O spec usa `CatalogMath` (Catálogo história 002) e soma `critChance × (critMult − 1)`.

---

## Out of Scope

- Melhorias do Despertar (épico Treino).

---

## Files

- `src/shared/Config/Catalog/` (entradas dos 4 poderes)
- `tests/unit/abilities/PowerBudget.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/abilities/PowerBudget.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-002-formula-de-dano.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`
