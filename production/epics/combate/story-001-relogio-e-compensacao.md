# Story 001: Relógio comum e compensação de lag

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 1 e Key Interfaces)
**ADR Decision Summary**: Todo pedido de luta leva `pressTime`; o servidor mede o `rtt` de cada jogador com um eco próprio (`Net.Ping` a cada 2 s, média móvel 0,2), limitado no servidor publicado por `GetNetworkPing() + 0,10`; `acceptedTime = clamp(pressTime, receiveTime − playerRewind, receiveTime)`, com `playerRewind = min(rtt/2 + 0,05, 0,25)`. `pressTime` fora de `[receiveTime − 2, receiveTime + 0,5]` = formato inválido.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `GetNetworkPing` vale 0 no Studio: o limite fica desligado lá. O protótipo `prototypes/teste-lag-spike/server/LagComp.luau` e `RttEstimator.luau` já passaram nos testes; copiar e revisar, nunca dar `require` em `prototypes/`.

**Control Manifest Rules (this layer)**:
- Required: todo tempo do cliente passa por `LagComp.acceptedTime`; nunca acima de `maxRewind` 0,25 s; valores em `LagCompConfig`
- Forbidden: rebobinar sem limite ou pelo tempo que o cliente disser
- Guardrail: Combate inteiro 1,5 ms/quadro

---

## Acceptance Criteria

*From ADR-0001 (Validation Criteria) e GDD `design/gdd/combate.md` regra 8, scoped to this story:*

- [ ] **GIVEN** `rtt` 0,08 e `pressTime` = `receiveTime − 0,20`, **WHEN** calcula o tempo aceito, **THEN** é `receiveTime − 0,09` (só o que o ping explica).
- [ ] **GIVEN** `rtt` 1,0, **WHEN** calcula `playerRewind`, `viewRewind` e `defenderGrace`, **THEN** nenhum passa de 0,25.
- [ ] **GIVEN** `pressTime` 3 s no passado, **WHEN** calcula, **THEN** devolve `receiveTime` e `formatoOk = false`.
- [ ] **GIVEN** um eco que volta em 0,6 s no servidor publicado com `GetNetworkPing` 0,05, **WHEN** soma a amostra, **THEN** o `rtt` usado fica ≤ 0,15.

---

## Implementation Notes

- Módulos puros: `LagComp` (funções da Key Interfaces do ADR-0001), `RttEstimator.new(alpha)`; o limite pelo ping da engine é injetado (`netPing: () -> number?`, `nil` no Studio).
- `PingService` no servidor manda `Net.Ping(serverTime)` a cada `pingInterval` dentro do laço único; o eco passa no `RemoteGate` mesmo em `Loading` (ADR-0003).
- `LagCompConfig` em `src/shared/Config/LagComp.luau` com a tabela do ADR-0001.

---

## Out of Scope

- História 002: histórico e formas de acerto.
- História 008: espera do defensor (usa `defenderGrace` e `dodgeCovers` daqui).

---

## Files

src/shared/Config/LagComp.luau
src/server/Combat/LagComp.luau
src/server/Combat/RttEstimator.luau
src/server/Combat/PingService.luau
src/server/Main.server.luau
src/client/Main.client.luau
tests/unit/combat/LagComp.spec.luau
tests/unit/combat/RttEstimator.spec.luau

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/combat/LagComp.spec.luau`
**What to test**:
- `rtt` 0,08 e `pressTime` = `receiveTime − 0,20`: tempo aceito = `receiveTime − 0,09`.
- `rtt` 1,0: `playerRewind`, `viewRewind` e `defenderGrace` ≤ 0,25.
- `pressTime` 3 s no passado: devolve `receiveTime` e `formatoOk = false`.
- Eco de 0,6 s com `GetNetworkPing` 0,05: `rtt` usado ≤ 0,15 (com o ping injetado no teste).

**Edge cases to cover**:
- `pressTime` no futuro (maior que `receiveTime`).
- `rtt` 0.
- Primeira amostra sem histórico.

**Estimated test count**: ~7

**Verificação manual adiada**: a AC 4 também cita o servidor publicado. O teste de unidade cobre a conta. A checagem no servidor publicado fica para o playtest do Vertical Slice (risco aceito no gate, ADR-0001).

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/LagComp.spec.luau` e `tests/unit/combat/RttEstimator.spec.luau` — must exist and pass

**Status**: [x] Criados (25 testes; Studio 140 ok antes da revisão, 141 ok no harness local depois)

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`, `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`, `production/epics/personagem-e-controles/story-005-esquiva.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 4/4 passing (checagem da AC 4 no servidor publicado adiada para o playtest do Vertical Slice, risco aceito no ADR-0001)
**Deviations**: None
**Test Evidence**: tests/unit/combat/LagComp.spec.luau, tests/unit/combat/RttEstimator.spec.luau; Studio production/qa/evidence/story-001-relogio-e-compensacao/studio-2-ok.png (141 ok)
**Reviewed by**: /code-review (roblox-specialist, achados conferidos) — APPROVED WITH SUGGESTIONS, 4 aplicadas no PR #38

## Calls beyond the design
- Aquecimento rttWarmup 5 s e amostra máxima rttMaxSample 5 s, vindos do protótipo (`src/shared/Config/LagComp.luau`) · kept 2026-12-10
- Valores da esquiva (dodgeIFrames 0,4 s, perfectWindow 0,15 s, lateDodgeGrace 0,03 s) no LagCompConfig (`src/shared/Config/LagComp.luau`) · kept 2026-12-10
- Limite pelo GetNetworkPing aplicado no rtt final, não em cada amostra (`src/server/Combat/PingService.luau` getRtt) · kept 2026-12-10
- Um Ping para todos a cada 2 s no laço único do Heartbeat (`src/server/Main.server.luau`) · kept 2026-12-10
- Eco repetido ou de serverTime antigo é ignorado sem marcar suspeita (`src/server/Combat/PingService.luau` onEcho) · kept 2026-12-10
- No Studio o limite pelo GetNetworkPing fica desligado (`src/server/Main.server.luau`, RunService:IsStudio) · kept 2026-12-10
