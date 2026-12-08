# Story 005: Tempo até o 2º espaço com jogadores novos

> **Epic**: Nível do personagem e espaços de poder
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/nivel-e-espacos.md`
**Requirement**: `TR-level-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — teste de ritmo com pessoas; nenhuma decisão técnica muda aqui.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Jogo publicado (privado) ou Team Test; anotar o tempo de cada pessoa.

**Control Manifest Rules (Feature Layer)**:
- Required: nenhuma nova
- Forbidden: nenhuma nova
- Guardrail: nenhum

---

## Acceptance Criteria

*From GDD `design/gdd/nivel-e-espacos.md` (playtest), scoped to this story:*

- [ ] **GIVEN** 5 playtesters novos, **WHEN** jogam até o 2º espaço, **THEN** o tempo médio fica entre 2 e 4 horas.

---

## Implementation Notes

- Se ficar fora da faixa, mexer em `xpBase`/`xpExponent` ou nas fontes de XP da Economia, nunca no nível do espaço sem voltar ao GDD.
- Registro com `/playtest-report`.

---

## Out of Scope

- Balanceamento da Economia em si.

---

## Files

- `production/qa/evidence/nivel-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: playtest documentado em `production/qa/evidence/nivel-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`; `production/epics/economia/story-002-recompensa-por-abate.md`; `production/epics/missoes-e-npc/story-004-recompensa-e-contador.md`
- Unlocks: nenhuma
