# Story 003: Suspeita, queda no tempo e kick

> **Epic**: Rede e validação no servidor
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/rede-e-validacao.md`
**Requirement**: `TR-net-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: `Suspicion.add(player, points, reason)` com queda no tempo (fórmula 4); passar de 20 = kick "Conexão instável detectada" e log; acima da metade, log detalhado; no Studio só log.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `Player:Kick` injetado nos testes.

**Control Manifest Rules (this layer)**:
- Required: suspeita só por `Suspicion.add`; limites em `NetConfig`
- Forbidden: banimento automático no MVP
- Guardrail: log em memória com os últimos 200 eventos

---

## Acceptance Criteria

*From GDD `design/gdd/rede-e-validacao.md`, scoped to this story:*

- [ ] **GIVEN** suspeita 19, **WHEN** um evento de +3 acontece, **THEN** o jogador é desconectado com "Conexão instável detectada" e o log registra o motivo.
- [ ] **GIVEN** suspeita 12, **WHEN** passam 120 s sem eventos, **THEN** a suspeita é 0.

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `Suspicion.new(cfg, clock, kick)`; queda pela fórmula 4 do GDD, calculada sob demanda (sem laço por jogador).
- `Log`: `warn` no Output + buffer circular de 200 eventos.
- No Studio (`RunService:IsStudio()` injetado), passar do limite só escreve no log.

---

## Out of Scope

- Painel e envio de logs para fora (Alpha, Métricas).

---

## Files

src/server/Net/Suspicion.luau
src/server/Net/Log.luau
src/shared/Config/Net.luau
src/server/Main.server.luau
tests/unit/net/Suspicion.spec.luau

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/net/Suspicion.spec.luau`
**What to test**:
- Suspeita 19 com +3: kick com "Conexão instável detectada" e motivo no log (kick e log falsos injetados).
- Suspeita 12 com 120 s sem eventos: vai a 0.

**Edge cases to cover**:
- A queda de 6 por minuto é proporcional ao tempo (30 s tira 3).
- Exatamente 20 segue a regra do GDD.

**Estimated test count**: ~4

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/net/Suspicion.spec.luau` — must exist and pass

**Status**: [x] Criado (10 testes; 187 ok no harness local; Studio ainda não rodado)

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`
- Unlocks: `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 2/2 passing (testes de unidade)
**Deviations**: None. O Main agora liga a suspeita real e o log no RemoteGate (antes só havia `warn`).
**Test Evidence**: tests/unit/net/Suspicion.spec.luau (10 testes: 8 de Suspicion e 2 de Log); 187 ok no harness local; print do Studio ainda não enviado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Exatamente 20 de suspeita não desconecta; só passar de 20 (`src/server/Net/Suspicion.luau`) · aguardando revisão
- O jogador é desconectado uma vez só; no Studio só vai para o log e não desconecta (`Suspicion.add`) · aguardando revisão
- Acima de 10 (metade do limite) cada evento entra no log em detalhe; abaixo disso a suspeita não escreve nada (`Suspicion.add`) · aguardando revisão
- Pontos NaN, zero ou negativos são ignorados (`Suspicion.add`) · aguardando revisão
- A mensagem do kick, o limite, a queda (0,1 por segundo) e os 200 eventos do log ficam em `Config/Net` (`src/shared/Config/Net.luau`) · aguardando revisão
- Todo log da rede (portão e suspeita) passa pelo mesmo buffer de 200 eventos e pelo `warn` (`src/server/Main.server.luau`) · aguardando revisão
