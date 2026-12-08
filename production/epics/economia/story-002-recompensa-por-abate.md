# Story 002: Recompensa por abate

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 4); ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: A Economia recebe abates só por `CombatEvents.Killed` (lista de crédito pronta) e nunca espera dentro do sinal; cada recompensa é uma chamada síncrona do `PlayerData` (`addCurrency`, `addFragments`, `addCharacterXp`).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore` e relógio falso.

**Control Manifest Rules (this layer)**:
- Required: abates só pelo sinal; callbacks sem yield; mudanças pelo `PlayerData`
- Forbidden: o Combate chamar a Economia direto; `BindableEvent`
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro (por evento)

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md`, scoped to this story:*

- [ ] **GIVEN** um Capanga morto por um jogador com crédito, **WHEN** a recompensa é dada, **THEN** ele ganha 10 MultiChips e 12 XP (24 XP com Poção de XP).
- [ ] **GIVEN** um jogador que ganhou o Fragmento do chefe há 10 min, **WHEN** mata o chefe de novo, **THEN** ganha 500 MultiChips e 300 XP, sem Fragmento.
- [ ] **GIVEN** 9.999.995 MultiChips, **WHEN** ganha 10, **THEN** fica em 10.000.000 e recebe o aviso do teto.

---

## Implementation Notes

- `KillRewards.new({ events, playerData, rng, clock, config, potions })` conecta em `Killed`; para cada `creditUserIds` aplica a tabela; `lastBossFragmentAt` por jogador guardado no save.
- O XP vai também para a maestria do poder ativo (Treino história 001), pelo mesmo evento.

---

## Out of Scope

- Épico Missões: recompensa de missão.
- História 004: duração das poções.

---

## Files

- `src/server/Systems/Economy/KillRewards.luau`
- `tests/unit/economy/KillRewards.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/economy/KillRewards.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-001-tabelas-da-economia.md`; `production/epics/combate/story-006-credito-e-abate.md`; `production/epics/nivel-e-espacos/story-001-curva-de-xp.md`
- Unlocks: `production/epics/economia/story-007-playtest-de-ritmo.md`, `production/epics/treino-e-despertar/story-001-maestria-por-poder.md`
