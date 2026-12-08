# Story 003: Tabela de chances (Detalhes)

> **Epic**: Roleta de Fragmentos
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes; ADR-0003: Remotes e validação
**ADR Decision Summary**: Catálogo e tabela de raridade ficam em `src/shared` (o cliente pode ver); o painel calcula as chances com o mesmo módulo que o servidor usa, e o estado que muda as chances (poção, garantia) chega pelo `State`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (Feature Layer)**:
- Required: números da tela do mesmo dado do servidor
- Forbidden: número fixo na interface
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md`, scoped to this story:*

- [ ] **GIVEN** a tabela Detalhes do Fragmento de Poder, **WHEN** soma as 20 linhas, **THEN** dá 100% (antes de arredondar) e Guardião do Tempo Insano mostra 0,25%.
- [ ] **GIVEN** `pityCount` 49, **WHEN** monta a tabela, **THEN** só aparecem linhas de Lendário e Insano e o texto diz "Lendário ou melhor garantido em 1 rolagem".

---

## Implementation Notes

- `OddsTable.build(fragmentType, catalog, pools, pityCount, luckActive, cfg) → {rows, pityText}` (fórmula 3); arredondar só para mostrar (4 dígitos depois do primeiro não-zero) com o aviso de arredondamento.

---

## Out of Scope

- História 005: o painel em si.

---

## Files

- `src/shared/Roll/OddsTable.luau`
- `tests/unit/roll/OddsTable.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/roll/OddsTable.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/roleta-de-fragmentos/story-001-chances-da-raridade.md`; `production/epics/catalogo-de-poderes/story-003-conjuntos-de-sorteio.md`
- Unlocks: `production/epics/roleta-de-fragmentos/story-005-painel-e-revelacao.md`
