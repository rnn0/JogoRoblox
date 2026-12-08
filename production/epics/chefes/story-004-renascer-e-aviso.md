# Story 004: Renascer do chefe, aviso no servidor e arena fechada

> **Epic**: Chefes
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/chefes.md`
**Requirement**: `TR-boss-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seções 5 e 6)
**ADR Decision Summary**: O aviso para o servidor é `Result("Announce", {scope = "server"})`; ataques só acertam o chefe se o atacante estiver dentro da arena (posição do servidor).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado. Arena = cilindro em `Config/World`.

**Control Manifest Rules (this layer)**:
- Required: aviso pelo `Result("Announce")`; posição do servidor
- Forbidden: mensagem de chat do sistema direta
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** o chefe morreu, **WHEN** passam 150 s, **THEN** o servidor avisa "O Colosso desperta em 30 s"; aos 180 s ele renasce com vida cheia.
- [ ] **GIVEN** um jogador fora da arena, **WHEN** um projétil ou golpe dele chega no chefe, **THEN** não causa dano nem conta para o crédito.

---

## Implementation Notes

- `BossRespawn` no laço do servidor; os tempos ficam em `Config/Bosses`.

---

## Out of Scope

- Épico HUD: como o aviso aparece na tela.

---

## Files

- `src/server/Systems/Boss/BossRespawn.luau`
- `tests/unit/boss/BossRespawn.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/boss/BossRespawn.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/chefes/story-001-vida-por-grupo-e-reinicio.md`; `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`
- Unlocks: `production/epics/chefes/story-005-colosso-no-mundo.md`
