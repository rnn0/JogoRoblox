# Story 005: Lotação do servidor e streaming

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Config/Data
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-001`, `TR-world-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: 16 jogadores por servidor e no máximo 60 inimigos acordados + chefe. `StreamingEnabled` desligado no MVP (mapa pequeno); quando ligar no Vertical Slice, `StreamingTargetRadius` precisa cobrir o maior aviso de inimigo + a distância de aproximação dele.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `Players.MaxPlayers` é definido nas configurações do jogo publicado (Creator Hub), não só no lugar; conferir os dois.

**Control Manifest Rules (this layer)**:
- Required: números de desempenho em `PerfConfig`
- Forbidden: nenhum específico
- Guardrail: servidor ≥ 58 quadros/s em média com 16 jogadores

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md` (regras 8 e 15), scoped to this story:*

- [ ] **GIVEN** o `place/Despertar.rbxl`, **WHEN** roda a checagem de configuração, **THEN** `Workspace.StreamingEnabled` é falso e `Players.MaxPlayers` é 16.
- [ ] **GIVEN** o jogo publicado, **WHEN** se olha o número de jogadores por servidor no Creator Hub, **THEN** é 16.

---

## Implementation Notes

- A checagem entra no mesmo script de conferência da história 002 (`tools/check-world-markers.server.luau`) ou num irmão dele, e o resultado vai para `production/qa/smoke-[data].md`.
- Deixar uma nota em `PerfConfig` lembrando a regra do `StreamingTargetRadius` para o Vertical Slice.

---

## Out of Scope

- Épico Inimigos e IA: o limite de 60 acordados.
- Vertical Slice: ligar o streaming para o celular.

---

## Files

- `place/Despertar.rbxl` (propriedades)
- `tools/check-place-settings.server.luau`
- `production/qa/smoke-[data].md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**:
- Config/Data: smoke check registrado em `production/qa/smoke-[data].md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`
- Unlocks: nenhuma
