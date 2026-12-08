# Story 004: Poções de sorte e de XP

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: Poções guardam `remainingSeconds`, que só desconta com o jogador no jogo (o laço desconta; o `PlayerData` grava o valor). Poção não acaba com o jogador fora.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; o laço chama `step(dt)` uma vez por segundo para todos.

**Control Manifest Rules (this layer)**:
- Required: `remainingSeconds` só desconta online; um laço só
- Forbidden: `task.delay` por poção
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md` e ADR-0007, scoped to this story:*

- [ ] **GIVEN** uma Poção de sorte com 600 s, **WHEN** o jogador sai por 1 h e volta, **THEN** ainda tem 600 s.
- [ ] **GIVEN** uma Poção de sorte ativa, **WHEN** tenta usar outra, **THEN** é recusado; a Poção de XP pode estar ativa ao mesmo tempo.
- [ ] **GIVEN** a Poção de XP ativa, **WHEN** termina, **THEN** o XP volta a 1× no próximo abate.

---

## Implementation Notes

- `Potions.new({ playerData })`: `use(player, kind)`, `isActive(player, kind)`, `step(dt)`; a Roleta lê `isActive("luck")` no momento do sorteio.

---

## Out of Scope

- Épico HUD: ícone e tempo da poção na tela.

---

## Files

- `src/server/Systems/Economy/Potions.luau`
- `tests/unit/economy/Potions.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/economy/Potions.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-003-mercador-e-limites.md`
- Unlocks: nenhuma
