# Story 001: Relógio comum e compensação de lag

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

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

- `src/server/Combat/LagComp.luau`
- `src/server/Combat/RttEstimator.luau`
- `src/server/Combat/PingService.luau`
- `src/shared/Config/LagComp.luau`
- `tests/unit/combat/LagComp.spec.luau`
- `tests/unit/combat/RttEstimator.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/LagComp.spec.luau` e `tests/unit/combat/RttEstimator.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`, `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`, `production/epics/personagem-e-controles/story-005-esquiva.md`
