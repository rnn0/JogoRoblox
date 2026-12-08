# Story 003: Despertar no Mestre e o que ele muda

> **Epic**: Treino e Despertar
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/treino-e-despertar.md`
**Requirement**: `TR-train-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: `PlayerData:awaken(player, powerId)` gasta `awakenCost` e marca `awakened = 1` numa função síncrona, com gravação importante. O pedido `Train.Awaken(powerId)` passa no `RemoteGate` (perto do Mestre, fora de combate).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`; o multiplicador e a escala de área entram na fórmula de dano do Catálogo (história 002 de lá) e no `HitShapes`.

**Control Manifest Rules (this layer)**:
- Required: gasto e Despertar juntos; gravação importante
- Forbidden: yield no meio da mudança
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/treino-e-despertar.md`, scoped to this story:*

- [ ] **GIVEN** maestria 10 e prova cumprida com 4.999 MultiChips, **WHEN** tenta despertar, **THEN** é recusado e mostra "Faltam 1".
- [ ] **GIVEN** um poder desperto e uma habilidade com raio 6, **WHEN** é usada, **THEN** o raio é 7,2 e o dano é ×1,5; as recargas não mudam.
- [ ] **GIVEN** Comum desperto e Insano sem despertar com o mesmo golpe de base 20, **WHEN** acertam, **THEN** o Comum dá 30 e o Insano 25.

---

## Implementation Notes

- `Awakening.new({ playerData, trial, config })` com `awaken(player, powerId) → ok | {reason, missing}`.
- A escala de área (1,2) é aplicada na hora de montar a área do golpe (`PlayerStrike`/executores de habilidade), a partir de `awakened` do `powerId`.

---

## Out of Scope

- História 004: a transformação na tela.
- 2º Despertar (Alpha).

---

## Files

- `src/server/Systems/Training/Awakening.luau`
- `tests/unit/training/Awakening.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/training/Awakening.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/treino-e-despertar/story-002-prova-do-despertar.md`; `production/epics/catalogo-de-poderes/story-002-formula-de-dano.md`
- Unlocks: `production/epics/treino-e-despertar/story-004-transformacao.md`
