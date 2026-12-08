# Story 003: Vida pelo nível e soco básico sem poder

> **Epic**: Nível do personagem e espaços de poder
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/nivel-e-espacos.md`
**Requirement**: `TR-level-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 1)
**ADR Decision Summary**: A vida máxima vem da fórmula 1 do Combate e é recalculada quando o nível muda (`Health:setMax`); subir de nível enche a vida.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Nada novo.

**Control Manifest Rules (Feature Layer)**:
- Required: vida só por `Health`; golpe pelo caminho do Combate
- Forbidden: escrever `Humanoid.Health` direto
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/nivel-e-espacos.md`, scoped to this story:*

- [ ] **GIVEN** nível 5, **WHEN** calcula a vida máxima, **THEN** é 132; ao subir para o 6, a vida enche em 140.
- [ ] **GIVEN** um espaço ativo vazio, **WHEN** o jogador clica, **THEN** dá um soco básico de 5 de dano de perto, e Q/E/R não fazem nada.

---

## Implementation Notes

- Soco básico = uma entrada `basic_punch` no Catálogo (M1 de perto, 5 por golpe, área pequena, sem estilo), usada quando o espaço ativo está vazio.

---

## Out of Scope

- Épico Combate: o golpe em si.

---

## Files

- `src/server/Systems/Level/LevelService.luau` (ligação com `Health`)
- `src/shared/Config/Catalog/` (entrada `basic_punch`)
- `tests/unit/level/LevelHealth.spec.luau`
- `production/qa/evidence/nivel-story-003-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/level/LevelHealth.spec.luau` passando + playtest no Studio em `production/qa/evidence/nivel-story-003-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/nivel-e-espacos/story-001-curva-de-xp.md`; `production/epics/combate/story-003-vida-e-regeneracao.md`; `production/epics/combate/story-007-golpe-do-jogador.md`
- Unlocks: nenhuma
