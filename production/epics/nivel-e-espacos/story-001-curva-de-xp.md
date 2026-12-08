# Story 001: Curva de XP e subir de nível

> **Epic**: Nível do personagem e espaços de poder
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/nivel-e-espacos.md`
**Requirement**: `TR-level-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: Nível e XP só mudam por uma função síncrona do `PlayerData`; o servidor decide tudo.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: A lista de funções do ADR-0002 não tem uma para XP de personagem; esta história acrescenta `PlayerData:addCharacterXp(player, xp, reason)` no mesmo padrão (síncrona, `false` fora de `Loaded`).

**Control Manifest Rules (Feature Layer)**:
- Required: mudança só pelo `PlayerData`; curva em dados
- Forbidden: yield no meio da mudança
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/nivel-e-espacos.md`, scoped to this story:*

- [ ] **GIVEN** nível 1 com 0 XP, **WHEN** ganha 100 XP, **THEN** vai para o nível 2 com 0 XP; e `xp_to_next(10)` é 3.162.
- [ ] **GIVEN** nível 1 com 0 XP, **WHEN** ganha 11.106 XP de uma vez, **THEN** fica no nível 10, o 2º espaço é liberado e saem 9 avisos de nível em sequência.
- [ ] **GIVEN** nível 20 (máximo), **WHEN** ganha 500 XP, **THEN** o nível e o XP de personagem não mudam; um save com nível acima do máximo fica como está.

---

## Implementation Notes

- `LevelMath.xpToNext(L, cfg)`, `LevelMath.apply(level, xp, gained, cfg) → (newLevel, newXp, levelsGained)` puras.
- `LevelConfig` em `src/shared/Config/Level.luau`: `xpBase` 100, `xpExponent` 1,5, `levelCap` 20, `slotUnlockLevels` {1, 10, 25}.
- Subir de nível chama `Health:setMax(..., fill = true)` (Combate história 003) e emite um sinal `LevelUp` para HUD e Efeitos.

---

## Out of Scope

- Épico Economia: de onde vem o XP e a Poção de XP.

---

## Files

- `src/shared/Level/LevelMath.luau`
- `src/shared/Config/Level.luau`
- `src/server/Systems/Level/LevelService.luau`
- `tests/unit/level/LevelMath.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/level/LevelMath.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/dados-do-jogador/story-003-gravacao-importante.md`
- Unlocks: `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`, `production/epics/nivel-e-espacos/story-003-vida-e-soco-basico.md`
