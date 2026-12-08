# Story 002: Histórico de posições, formas de acerto e linha de visão

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-001`, `TR-combat-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2)
**ADR Decision Summary**: O servidor grava a posição de cada inimigo a 20 Hz num buffer de 1 s (`PositionHistory`); a área do golpe (caixa, esfera, linha) é testada em Luau puro (`HitShapes`) contra a caixa orientada do alvo, na posição rebobinada **ou** na atual, com `hitTolerance` 1 stud; um raio da origem ao alvo contra o grupo `Map` precisa estar livre.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Protótipo em `prototypes/teste-lag-spike/shared/HitShapes.luau` e `server/PositionHistory.luau` (copiar e revisar). O raio de linha de visão usa `workspace:Raycast` com filtro do grupo `Map`; injetado para o spec.

**Control Manifest Rules (this layer)**:
- Required: `HitShapes` nas duas posições com `hitTolerance`; histórico num laço só a 20 Hz para todos os inimigos
- Forbidden: `GetPartBoundsInBox` para alvo rebobinado
- Guardrail: histórico ≈ 50 KB (20 amostras × ~40 inimigos)

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** um golpe de 1 acerto e 3 inimigos na área, **WHEN** o golpe sai, **THEN** a consulta devolve os 3, cada um uma vez.
- [ ] **GIVEN** um inimigo atrás de uma parede do grupo `Map`, **WHEN** está dentro da área, **THEN** não é atingido.
- [ ] **GIVEN** um inimigo que saiu da área entre a posição rebobinada e a atual, **WHEN** a área pega só a rebobinada, **THEN** ele é atingido (regra das duas posições).

---

## Implementation Notes

- `PositionHistory:sampleAt(t)` interpola; fora do buffer usa a ponta mais próxima.
- `HitQuery.new({ history, shapes, lineOfSight, cfg }):query(area, origin, viewTime, candidates) → {EntityId}` sem repetidos.
- A gravação a 20 Hz é um passo do laço de jogo dentro de `PerfMonitor:measure("combat")`.

---

## Out of Scope

- História 007: o que acontece depois do acerto.
- Épico Inimigos: `SetNetworkOwner(nil)` nos inimigos ao nascer.

---

## Files

- `src/shared/HitShapes.luau`
- `src/server/Combat/PositionHistory.luau`
- `src/server/Combat/HitQuery.luau`
- `tests/unit/combat/HitShapes.spec.luau`
- `tests/unit/combat/PositionHistory.spec.luau`
- `tests/unit/combat/HitQuery.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: os três specs acima — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (formas de área do Catálogo)
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`
