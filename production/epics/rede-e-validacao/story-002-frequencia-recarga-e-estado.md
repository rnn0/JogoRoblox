# Story 002: Limite de frequência, recargas no relógio do servidor e checagem de estado

> **Epic**: Rede e validação no servidor
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/rede-e-validacao.md`
**Requirement**: `TR-net-001`, `TR-net-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: Balde de fichas por jogador e por ação (sem ficha = descarta em silêncio); recargas com `workspace:GetServerTimeNow()`; estado `Loaded` (ou `Loading` só para `Net.Ping`) senão descarta sem suspeita e responde `Result("Denied")`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Relógio injetado nos testes.

**Control Manifest Rules (this layer)**:
- Required: recargas em `GetServerTimeNow`; negado por estado responde `Result("Denied")`; negado por frequência não responde
- Forbidden: `os.clock` para recarga
- Guardrail: cliente → servidor ≤ 2 KB/s

---

## Acceptance Criteria

*From GDD `design/gdd/rede-e-validacao.md`, scoped to this story:*

- [ ] **GIVEN** o limitador do M1 cheio (4 fichas, 5/s), **WHEN** chegam 100 pedidos em 1 s, **THEN** no máximo 9 passam pelo limitador.
- [ ] **GIVEN** Soco Distante usado em 10,00 s com recarga 4 s, **WHEN** um pedido chega em 13,95 s, **THEN** é aceito; **WHEN** chega em 13,90 s, **THEN** é negado sem suspeita.
- [ ] **GIVEN** um pedido de qualquer ação antes do estado "Carregado", **WHEN** chega, **THEN** é descartado sem suspeita.

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `TokenBucket` puro (GDD fórmula 1). Mais de 3× o `refillRate` em 1 s = +2 suspeita (fórmula 4).
- `Cooldowns` puro com tolerância da fórmula 2 do GDD (o exemplo de 13,95 s aceito vem dela).
- Estado pelo `PlayerData:getState` injetado; `Net.Ping` com `whenLoading = true`.
- Baldes apagados no `PlayerRemoving`.

---

## Out of Scope

- Story 003: o cálculo da suspeita e o kick.
- Épico Combate: `isAlive` vem do `CombatState` (ADR-0007).

---

## Files

- `src/server/Net/TokenBucket.luau`, `src/server/Net/Cooldowns.luau`, `src/server/Net/RemoteGate.luau`
- `tests/unit/net/TokenBucket.spec.luau`, `tests/unit/net/Cooldowns.spec.luau`, `tests/unit/net/RemoteGate.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/net/TokenBucket.spec.luau`, `tests/unit/net/Cooldowns.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`, `production/epics/dados-do-jogador/story-001-criar-carregar-e-validar.md`
- Unlocks: `production/epics/rede-e-validacao/story-003-suspeita-e-kick.md`
