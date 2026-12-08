# Story 004: Trocar o poder ativo (1/2/3)

> **Epic**: Nível do personagem e espaços de poder
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/nivel-e-espacos.md` (regra 6) e `design/gdd/personagem-e-controles.md` (Edge Cases)
**Requirement**: `TR-level-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: `Loadout.SetActive(slot)` passa no `RemoteGate` com a regra de estado (não em `Preparing`); recargas ficam no servidor, por poder.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (Feature Layer)**:
- Required: estado conferido no servidor; recargas com `GetServerTimeNow()`
- Forbidden: zerar ou pular recarga na troca
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/nivel-e-espacos.md` e `design/gdd/personagem-e-controles.md`, scoped to this story:*

- [ ] **GIVEN** a Rajada do poder 1 com 4 s de recarga restante, **WHEN** troca para o poder 2 e volta depois de 2 s, **THEN** a Rajada ainda tem 2 s.
- [ ] **GIVEN** uma habilidade em preparação, **WHEN** pede troca, **THEN** é negado; fora dela, a troca leva 0,5 s e Q/E/R do novo poder só valem depois.
- [ ] **GIVEN** o jogador morto, **WHEN** pede troca, **THEN** é aceita.

---

## Implementation Notes

- `Loadout:setActive(player, slot, now)` com `swapEndsAt`; o `AbilityRunner` (Habilidades história 001) recusa uso até `swapEndsAt`.

---

## Out of Scope

- Épico HUD: destaque do espaço ativo.

---

## Files

- `src/server/Systems/Level/Loadout.luau`
- `tests/unit/level/LoadoutSwap.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/level/LoadoutSwap.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`; `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`
- Unlocks: nenhuma
