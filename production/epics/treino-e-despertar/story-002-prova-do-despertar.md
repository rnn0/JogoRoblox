# Story 002: Prova do Despertar

> **Epic**: Treino e Despertar
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/treino-e-despertar.md`
**Requirement**: `TR-train-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 4)
**ADR Decision Summary**: A prova é cumprida pelo `Killed` do chefe: o jogador precisa estar em `creditUserIds` e ter o poder da prova ativo no momento do golpe final.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: O `KillInfo` do ADR-0007 não traz o poder ativo de cada um; o Treino lê o poder ativo do `Loadout` no instante em que o sinal dispara (o sinal é síncrono, então é o mesmo quadro do golpe final).

**Control Manifest Rules (this layer)**:
- Required: abates só pelo sinal
- Forbidden: yield dentro do sinal
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/treino-e-despertar.md`, scoped to this story:*

- [ ] **GIVEN** a prova ativa para a Broca Espiral, **WHEN** o chefe morre com outro poder ativo no golpe final, **THEN** a prova não é cumprida.
- [ ] **GIVEN** a mesma prova, **WHEN** o chefe morre com a Broca Espiral ativa e o jogador com crédito, **THEN** a prova fica cumprida e guardada até ele pagar.

---

## Implementation Notes

- Ao chegar na maestria 10, cria a missão "Prova do Despertar" (Missões regra 13), uma por poder, que não ocupa o espaço de missão normal.

---

## Out of Scope

- Épico Missões: mostrar a prova no painel.

---

## Files

- `src/server/Systems/Training/AwakenTrial.luau`
- `tests/unit/training/AwakenTrial.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/training/AwakenTrial.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/treino-e-despertar/story-001-maestria-por-poder.md`; `production/epics/combate/story-006-credito-e-abate.md`
- Unlocks: `production/epics/treino-e-despertar/story-003-despertar-no-mestre.md`
