# Story 003: Fila de busca de caminho

> **Epic**: Inimigos e IA
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: `ComputeAsync` só quando não há linha de visão até o alvo e só pela `PathQueue`: ≤ 1 por inimigo a cada 1 s, ≤ 8/s no servidor, ≤ 4 ao mesmo tempo, cada um numa tarefa da fila dentro de `pcall`; `NoPath` é resultado normal (linha reta); sem vaga, caminho velho ou linha reta.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `ComputeAsync` espera (yield) e pode falhar; `MoveTo` desiste sozinho em ~8 s, então chamar de novo a cada ponto. O cálculo real é injetado (`compute`) para o spec.

**Control Manifest Rules (Feature Layer)**:
- Required: `ComputeAsync` só pela `PathQueue`, em `pcall`; ≤ 8/s, ≤ 4 em voo, ≤ 1/s por inimigo
- Forbidden: tarefa por inimigo fora da `PathQueue`
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From ADR-0005 (Validation Criteria) e GDD `design/gdd/inimigos-e-ia.md` regra 3, scoped to this story:*

- [ ] **GIVEN** 30 pedidos no mesmo segundo, **WHEN** a fila roda, **THEN** no máximo 8 cálculos começam nesse segundo e nunca mais de 4 ao mesmo tempo.
- [ ] **GIVEN** um inimigo que pediu há 0,5 s, **WHEN** pede de novo, **THEN** o pedido é ignorado.
- [ ] **GIVEN** um cálculo que dá erro ou `NoPath`, **WHEN** termina, **THEN** o inimigo segue em linha reta e nada quebra.

---

## Implementation Notes

- `PathQueue.new({ config, clock, compute })` com `request(enemy, goal)` e `step(now)`; resultado volta por callback no `EnemyHandle`.

---

## Out of Scope

- História 004: quando pedir caminho e o "3 s sem caminho → Retornar".

---

## Files

- `src/server/Enemy/PathQueue.luau`
- `tests/unit/enemy/PathQueue.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/PathQueue.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/inimigos-e-ia/story-002-agendador-e-dormir.md`
- Unlocks: `production/epics/inimigos-e-ia/story-004-cerebro-e-ameaca.md`
