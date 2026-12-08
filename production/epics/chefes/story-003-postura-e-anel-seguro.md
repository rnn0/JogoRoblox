# Story 003: Postura quebrada e anel seguro do Golpe Supremo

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

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: A postura usa o módulo `Poise` do Combate; o anel seguro é uma forma de acerto (`HitShapes`) com raio interno e externo, conferida na posição do jogador no fim da espera do defensor.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (this layer)**:
- Required: `Poise` e `HitShapes` do Combate
- Forbidden: forma de acerto própria do chefe fora do `HitShapes`
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** a postura do chefe quebra, **WHEN** os jogadores batem durante o atordoamento, **THEN** o dano é +20% e a postura fica travada por 6 s depois de levantar.
- [ ] **GIVEN** o Golpe Supremo com anel seguro entre 8 e 14 studs do centro, **WHEN** jogadores estão a 4, 10 e 20 studs do centro, **THEN** quem está a 10 não sofre nada e quem está a 4 ou 20 leva 45.

---

## Implementation Notes

- Raios e dano em `Config/Bosses`; a esquiva perfeita dentro do aviso também evita o golpe (regra do Combate).

---

## Out of Scope

- Épico Efeitos: o desenho do anel no chão.

---

## Files

- `src/server/Systems/Boss/BossAttacks.luau`
- `tests/unit/boss/BossAttacks.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/boss/BossAttacks.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/chefes/story-002-ataques-e-fases.md`; `production/epics/combate/story-009-postura-de-chefe.md`; `production/epics/combate/story-002-historico-e-formas.md`
- Unlocks: `production/epics/chefes/story-007-playtest-dos-chefes.md`
