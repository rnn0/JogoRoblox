# Story 002: Agendador da IA, dormir e limite de 60 acordados

> **Epic**: Inimigos e IA
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: Cada inimigo recebe um turno fixo (1 de 12); o `EnemyScheduler` avança um turno a cada 0,2 s / 12, então cada inimigo pensa a cada 0,2 s e cada quadro processa ~1/12 dos acordados (até 2 turnos por quadro se atrasar). No máximo 60 acordados + chefe; os mais longe de qualquer jogador dormem primeiro. Dormindo = raiz ancorada, sem pensar, sem histórico.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Acordar = desancorar e depois `SetNetworkOwner(nil)`; nunca em peça ancorada. Aqui isso fica atrás de um `EnemyHandle` falso; o real é a história 007.

**Control Manifest Rules (Feature Layer)**:
- Required: IA por turnos espalhados (12, 0,2 s); ≤ 60 acordados; números em `EnemyPerfConfig`
- Forbidden: `while true` ou `task.delay` por inimigo
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md` e ADR-0005 (Validation Criteria), scoped to this story:*

- [ ] **GIVEN** nenhum jogador a 120 studs, **WHEN** passa 1 s, **THEN** o inimigo não executou nenhuma decisão (dormindo).
- [ ] **GIVEN** 60 inimigos acordados, **WHEN** passam 12 quadros a 60 Hz, **THEN** cada quadro chama ~5 e cada inimigo pensa uma vez.
- [ ] **GIVEN** 70 inimigos com jogador perto, **WHEN** o agendador roda, **THEN** 60 ficam acordados e os 10 mais longe de qualquer jogador dormem.

---

## Implementation Notes

- Interface do ADR-0005: `EnemyScheduler.new({config, clock})`, `register`, `step(frame, players)`, `awakeCount`.
- `EnemyPerfConfig` em `src/server/Config/EnemyPerf.luau` (ou `shared` se o cliente não ganha nada sabendo).
- Chamado pelo laço único dentro de `PerfMonitor:measure("enemies")`.

---

## Out of Scope

- História 004: o que cada inimigo decide no turno.
- Modo econômico do `PerfMonitor` (fora deste épico).

---

## Files

src/server/Enemy/EnemyScheduler.luau
src/server/Config/EnemyPerf.luau
tests/unit/enemy/EnemyScheduler.spec.luau

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/EnemyScheduler.spec.luau` — must exist and pass

**Status**: [x] Criado (14 testes; 281 ok no harness local)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing (testes de unidade)
**Deviations**: ADVISORY — o agendador ainda não roda no laço do `Main.server` (sem inimigos até a história 007), e a medição no `PerfMonitor` fica para o épico de desempenho. `step` recebe o `dt` em vez do número do quadro do ADR, porque os turnos andam por tempo.
**Test Evidence**: tests/unit/enemy/EnemyScheduler.spec.luau (14 testes); 281 ok no harness local; Studio ainda não rodado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- O turno de cada inimigo é o que tem menos inimigos no momento do registro (balanceia), não rodízio (`EnemyScheduler.register`) · mantida 2026-12-15
- O chefe acorda além do limite de 60; quem fica a mais de `simRange` dorme sempre (`updateAwake`) · mantida 2026-12-15
- O atraso acumulado nunca passa de uma rodada (`thinkInterval`), para o servidor não rodar turnos em enxurrada depois de um quadro lento (`EnemyScheduler.step`) · mantida 2026-12-15
- A distância é até o jogador mais perto; sem nenhum jogador no servidor todos dormem (`nearest`) · mantida 2026-12-15
- O modo econômico (45 acordados, 0,4 s) fica só como números em `EnemyPerf`; quem liga é o `PerfMonitor`, em outra história (`src/server/Config/EnemyPerf.luau`) · mantida 2026-12-15
