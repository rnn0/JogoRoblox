# Story 008: Teste dos inimigos com jogadores

> **Epic**: Inimigos e IA
> **Status**: Ready
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: Sem caminho (`NoPath`) o inimigo vai em linha reta; o cérebro manda Retornar depois de 3 s sem conseguir chegar.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Studio ou jogo publicado privado.

**Control Manifest Rules (Feature Layer)**:
- Required: nenhuma nova
- Forbidden: nenhuma nova
- Guardrail: nenhum

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md` (playtest), scoped to this story:*

- [ ] **GIVEN** o jogador em cima de uma caixa alta, **WHEN** Capangas não conseguem subir por 3 s, **THEN** eles voltam ao acampamento e recuperam a vida.
- [ ] **GIVEN** 3 playtesters novos, **WHEN** lutam 5 min, **THEN** cada um reconhece os 3 tipos pela silhueta sem ler o nome.

---

## Implementation Notes

- A silhueta depende da arte dos 3 tipos (art bible); com placeholders, o segundo critério espera os modelos finais.
- Registro com `/playtest-report`.

---

## Out of Scope

- Balanceamento de dano (feito nas fórmulas).

---

## Files

- `production/qa/evidence/inimigos-story-008-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas + relatório + ok do Renan em `production/qa/evidence/inimigos-story-008-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`; `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`
- Unlocks: nenhuma
