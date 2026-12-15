# Story 007: Inimigo de verdade no mundo

> **Epic**: Inimigos e IA
> **Status**: In Review
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2); ADR-0005: Orçamento de desempenho do servidor; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: Inimigos usam `Humanoid` + `MoveTo` com os estados não usados desligados ao nascer; `HumanoidRootPart:SetNetworkOwner(nil)` ao nascer e ao acordar, depois de desancorar; dormindo = raiz ancorada. Vida em `Health`, estado `Dead` do `Humanoid` desligado no servidor, morte por `Damage.apply` → `Killed`, some em 1 s. Posição gravada no `PositionHistory` só acordado.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Conferir no Studio, com um cliente perto, que `GetNetworkOwner()` do inimigo continua `nil` (servidor) depois de acordar. Custo de 60 `Humanoid` é risco do ADR-0005 (teste de carga).

**Control Manifest Rules (Feature Layer)**:
- Required: `Humanoid` + `MoveTo`; estados desligados; `SetNetworkOwner(nil)` ao nascer e acordar; aviso por `Telegraph`
- Forbidden: deixar a engine passar o inimigo para um cliente; `SetNetworkOwner` em peça ancorada; `TweenService` no servidor em peça que se move
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md` (regra 12) e ADR-0005, scoped to this story:*

- [ ] **GIVEN** um Capanga que nasceu e acordou com um jogador perto, **WHEN** se olha no Studio, **THEN** o dono da física é o servidor.
- [ ] **GIVEN** um Capanga que pega ficha, **WHEN** ataca, **THEN** o aviso vermelho aparece por 0,6 s e quem fica na área leva 12.
- [ ] **GIVEN** um Capanga com vida 0, **WHEN** morre, **THEN** sai `CombatEvents.Killed`, o modelo some em 1 s e ele renasce pela fila.

---

## Implementation Notes

- `EnemyFactory.spawn(type, point)`: clona o modelo (placeholder até a arte), registra `Health`, `CombatState`, `PositionHistory`, `EnemyScheduler`, e liga o `EnemyBrain` (história 004) ao `EnemyHandle` que executa `moveTo`, `startAttack` (via `Telegraph.start` + `DefenderQueue`), `return`, `sleep`, `wake`.
- Nascer: estados `Climbing`, `Swimming`, `Seated`, `FallingDown`, `Ragdoll`, `Flying`, `PlatformStanding` e `Dead` desligados.

---

## Out of Scope

- Épico Chefes: o Colosso.
- Épico Efeitos: animações e som.

---

## Files

- `src/shared/Config/Enemy.luau`
- `src/server/Enemy/EnemyHandle.luau`
- `src/server/Enemy/EnemyWorld.luau`
- `src/server/Enemy/EnemyBodies.luau`
- `src/server/Config/DebugCamps.luau`
- `src/server/Main.server.luau`
- `tests/unit/enemy/EnemyHandle.spec.luau`
- `tests/unit/enemy/EnemyWorld.spec.luau`
- `production/qa/evidence/inimigos-story-007-evidence.md`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/enemy/EnemyHandle.spec.luau` passando + playtest no Studio em `production/qa/evidence/inimigos-story-007-evidence.md`

**Status**: [x] Testes unitários criados (387 ok no harness local); [ ] playtest no Studio aguardando o Renan (production/qa/evidence/inimigos-story-007-evidence.md)

---

## Dependencies

- Depends on: `production/epics/inimigos-e-ia/story-004-cerebro-e-ameaca.md`; `production/epics/inimigos-e-ia/story-005-fichas-de-ataque.md`; `production/epics/inimigos-e-ia/story-006-acampamentos-e-renascer.md`; `production/epics/combate/story-002-historico-e-formas.md`; `production/epics/combate/story-006-credito-e-abate.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`, `production/epics/combate/story-010-aviso-na-tela-e-teste.md`, `production/epics/inimigos-e-ia/story-008-teste-dos-inimigos.md`

## Implementation Notes (2026-12-15)
**Status**: In Review. Código e testes prontos; falta o playtest no Studio (Network Owner, aviso, morte).
**Deviations**: a fábrica ficou dividida: `EnemyHandle` (decisões, testado), `EnemyWorld` (nascer, acordar, avisos, mortes, testado com corpos falsos) e `EnemyBodies` (modelo real, só conferido no Studio). Sem `PathQueue` ligada: o inimigo anda em linha reta por enquanto (`pathBlocked` sempre falso). Camp de teste provisório em `Config/DebugCamps` até o mapa da Área 1. O aviso desenhado e a vida do jogador dependem de outras histórias (combate/010, personagem/003).

## Calls beyond the design
- Os inimigos ganham ids negativos (-1, -2, ...) para nunca coincidirem com o UserId de um jogador · mantida 2026-12-15 (aguarda revisão)
- O golpe só conta como feito 0,1 s depois do fim do aviso (`strikeFinishMargin`), para a fila de defensores processar antes · aguardando revisão
- Ameaça por dano nos últimos 10 s fica em 0 por enquanto (só a proximidade conta) até haver janela de dano · aguardando revisão
- Inimigo que volta ao acampamento fica no estado "Returning" (invencível) e recupera a vida toda só ao chegar · aguardando revisão
- Inimigo dorme (e congela no meio da volta) quando nenhum jogador está a menos de 120 studs · aguardando revisão
- Corpo roxo/azul/cinza placeholder (sem vermelho: vermelho é só perigo) · aguardando revisão
