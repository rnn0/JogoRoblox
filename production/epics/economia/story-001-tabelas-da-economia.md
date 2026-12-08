# Story 001: Tabelas da economia e sorteio de Fragmento por abate

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: Todas as tabelas (recompensas, preços, limites, valor de Liberar) são dados em `src/shared/Config/` lidos pelo servidor; todo sorteio usa o `rng` injetado.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (this layer)**:
- Required: números em dados; `rng` injetado
- Forbidden: `math.random`; número de jogo no código
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md`, scoped to this story:*

- [ ] **GIVEN** a tabela de recompensa do Capanga, **WHEN** calcula a recompensa, **THEN** é 10 MultiChips e 12 XP.
- [ ] **GIVEN** 100.000 abates simulados de Capanga com semente fixa, **WHEN** conta Fragmentos, **THEN** fica entre 0,36% e 0,44%.

---

## Implementation Notes

- `EconomyConfig` em `src/shared/Config/Economy.luau`: tabela de inimigos (Capanga, Arremessador, Brutamontes, Elite), chefe (500, 300, Fragmento garantido, 10% poção, `bossFragmentCooldown` 1200 s), `releaseValue` por raridade, Mercador (preços e limites), `currencyCap` 10.000.000, `mapSpawnInterval` 8–12 min, `mapSpawnLifetime` 180 s, `pickupChannel` 1,5 s, `pickupRange` 8, `pickupRecentDamage` 300 s, `potionSeconds` 900.
- `RewardTable.roll(typeId, rng, cfg) → {coins, xp, fragment?, potion?}` pura.
- A Roleta história 006 passa a ler `releaseValue` daqui.

---

## Out of Scope

- História 002: entregar a recompensa ao jogador.

---

## Files

- `src/shared/Config/Economy.luau`
- `src/shared/Economy/RewardTable.luau`
- `tests/unit/economy/RewardTable.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/economy/RewardTable.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/economia/story-002-recompensa-por-abate.md`, `production/epics/economia/story-003-mercador-e-limites.md`
