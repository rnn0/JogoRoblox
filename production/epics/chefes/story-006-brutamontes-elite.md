# Story 006: Brutamontes Elite (mini-chefe)

> **Epic**: Chefes
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/chefes.md`
**Requirement**: `TR-boss-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate; ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: O Elite é um tipo de inimigo do `EnemyFactory` (conta nos 60 acordados) com `Poise` e um ataque à distância avisado por `Telegraph`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; a pedra é um projétil do servidor (mesmo caminho das habilidades).

**Control Manifest Rules (this layer)**:
- Required: nascer pelo `EnemyFactory`; dano pelo `Damage.apply`
- Forbidden: inimigo fora do agendador
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** o tipo `brutamontes_elite`, **WHEN** nasce para 1 jogador, **THEN** tem 900 de vida, golpe de 22, tamanho 1,3× e postura com limite 180 e recuperação de 9 por segundo.
- [ ] **GIVEN** o Elite usa o Arremesso de Rocha, **WHEN** o ataque sai, **THEN** mostra o aviso em linha 25 × 4 por 1,1 s e só dá 18 de dano a quem está na linha no fim da espera.

---

## Implementation Notes

- Dados em `Config/Enemies` (tipo novo) e cérebro reaproveitando `EnemyBrain` com a ficha de ataque extra.

---

## Out of Scope

- Missões e NPC, história 006: quando e para quem o Elite nasce.

---

## Files

- `src/shared/Config/Enemies.luau` (tipo `brutamontes_elite`)
- `tests/unit/boss/EliteBrute.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/boss/EliteBrute.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/inimigos-e-ia/story-005-fichas-de-ataque.md`; `production/epics/combate/story-009-postura-de-chefe.md`; `production/epics/habilidades-qer/story-004-projeteis.md`
- Unlocks: `production/epics/missoes-e-npc/story-006-elite-e-chefe-na-missao.md`
