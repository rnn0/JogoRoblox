# Story 001: Vida por tamanho do grupo e reinício da luta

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
**ADR Decision Summary**: O chefe usa o mesmo `Health` do servidor; a vida máxima é recalculada só quando entra um jogador novo na luta e nunca cai quando alguém sai; a luta reinicia sem ninguém vivo na arena.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (this layer)**:
- Required: vida pelo `Health`; números em `Config`
- Forbidden: vida do chefe calculada no cliente
- Guardrail: o chefe fica fora do limite de 60 inimigos acordados, mas dentro dos 3,0 ms da IA

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** a vida base 3000, **WHEN** a luta começa com 1, 3 e 2 jogadores, **THEN** a vida máxima é 3000, 6600 e 5280 (fórmula 1 do GDD).
- [ ] **GIVEN** o chefe a 40% com 3 jogadores, **WHEN** 2 saem, **THEN** a vida não muda; com 8 jogadores o fator para em 4,0.
- [ ] **GIVEN** todos os jogadores mortos ou fora da arena, **WHEN** passam 10 s, **THEN** o chefe volta à vida cheia e à fase 1.

---

## Implementation Notes

- `BossFight.new({ health, clock, config = BossConfig })` com os estados Dormindo → Luta → Morto → Renascendo.
- Entrar no meio da luta aumenta a vida máxima e a atual na mesma proporção.

---

## Out of Scope

- História 002: ataques e fases.

---

## Files

- `src/shared/Config/Bosses.luau`
- `src/server/Systems/Boss/BossFight.luau`
- `tests/unit/boss/BossFight.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/boss/BossFight.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/combate/story-003-vida-e-regeneracao.md`; `production/epics/combate/story-006-credito-e-abate.md`
- Unlocks: `production/epics/chefes/story-002-ataques-e-fases.md`, `production/epics/chefes/story-004-renascer-e-aviso.md`
