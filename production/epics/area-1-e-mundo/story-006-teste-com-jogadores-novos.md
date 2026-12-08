# Story 006: Teste com jogadores novos

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — teste de jogo com pessoas; nenhuma decisão técnica muda aqui.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Rodar no jogo publicado (privado) ou no Team Test do Studio.

**Control Manifest Rules (this layer)**:
- Required: nenhuma
- Forbidden: nenhuma
- Guardrail: nenhum

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters novos, **WHEN** pedidos para ir ao Porto Velho sem ajuda, **THEN** pelo menos 4 chegam em menos de 60 s.
- [ ] **GIVEN** 3 pessoas que conhecem o anime de inspiração, **WHEN** veem as capturas e os nomes, **THEN** reconhecem o "clima" mas não apontam nenhum lugar ou personagem copiado (Pilar 4).

---

## Implementation Notes

- Anotar o tempo de cada pessoa e o caminho que fez; se menos de 4 chegarem, ajustar placas e o Farol antes de mexer no mapa.
- Qualquer coisa apontada como cópia vira tarefa para trocar antes do lançamento.
- Registro com `/playtest-report`.

---

## Out of Scope

- Teste de diversão da luta (épico Combate).

---

## Files

- `production/qa/evidence/area-1-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: relatório do teste + capturas retidas + ok do Renan em `production/qa/evidence/area-1-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`; `production/epics/area-1-e-mundo/story-004-resgate-do-mar.md`
- Unlocks: nenhuma
