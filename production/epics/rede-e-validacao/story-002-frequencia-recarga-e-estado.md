# Story 002: Limite de frequência, recargas no relógio do servidor e checagem de estado

> **Epic**: Rede e validação no servidor
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-09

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

- `src/server/Net/TokenBucket.luau` (new: balde de fichas puro, fórmula 1)
- `src/server/Net/Cooldowns.luau` (new: recargas no relógio do servidor com `cooldownGrace`, fórmula 2)
- `src/server/Net/RemoteGate.luau` (modified: passo de frequência com +2 de suspeita acima de 3x, passo de estado com `Result("Denied")`, `forget`)
- `src/shared/Config/Net.luau` (modified: `cooldownGrace`, `rateAbuseFactor`, `rateAbuseWindow`, `rateAbusePoints`)
- `src/server/Main.server.luau` (modified: gate criado depois do PlayerData, relógio `GetServerTimeNow`, `forget` ao sair)
- `tests/unit/net/TokenBucket.spec.luau` (new: 6 testes)
- `tests/unit/net/Cooldowns.spec.luau` (new: 6 testes)
- `tests/unit/net/RemoteGate.spec.luau` (modified: 12 testes novos de frequência, estado e canais só-servidor)

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file paths**: `tests/unit/net/TokenBucket.spec.luau`, `tests/unit/net/Cooldowns.spec.luau`, `tests/unit/net/RemoteGate.spec.luau`
**What to test**:
- Limitador do M1 (4 fichas, 5/s): 100 pedidos em 1 s, no máximo 9 passam.
- Recarga de 4 s usada em 10,00: aceito em 13,95 (com a folga do GDD); negado sem suspeita em 13,90.
- Pedido antes de "Carregado": descartado sem suspeita.

**Edge cases to cover**:
- Relógio injetado: o limitador repõe fichas com o tempo e nunca passa de 4.
- Jogador morto com pedido a caminho: descartado pela checagem de estado.
- Servidor lento: um salto grande do relógio não pune (só fica mais tolerante).

**Estimated test count**: ~8

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/net/TokenBucket.spec.luau`, `tests/unit/net/Cooldowns.spec.luau` — must exist and pass

**Status**: [x] Criado e passando (24 testes novos; Studio 118 ok, `production/qa/evidence/story-002-frequencia-recarga-e-estado/studio-118-ok.png`)

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`, `production/epics/dados-do-jogador/story-001-criar-carregar-e-validar.md`
- Unlocks: `production/epics/rede-e-validacao/story-003-suspeita-e-kick.md`

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 3/3 passing (nenhum adiado)
**Deviations**: None
**Test Evidence**: `tests/unit/net/TokenBucket.spec.luau`, `tests/unit/net/Cooldowns.spec.luau`, `tests/unit/net/RemoteGate.spec.luau`; print do Studio `production/qa/evidence/story-002-frequencia-recarga-e-estado/studio-118-ok.png` (118 ok, 0 falharam)
**Reviewed by**: /code-review nesta sessão (roblox-specialist): APPROVED WITH SUGGESTIONS; as 5 sugestões aplicadas (PR #35). Para depois: conferir o orçamento de 2 KB/s por jogador contra os baldes por ação; as stories de combate ligam `Cooldowns` (com `forget` ao sair e `cooldownEndsAt` no Denied); calibrar a suspeita por spam de várias ações na story 003.

## Calls beyond the design
- +2 de suspeita uma vez por janela de 1 s, por ação, contando todas as tentativas; janela recomeça se o relógio voltar — `src/server/Net/RemoteGate.luau` · kept 2026-12-09
- `Result("Denied", {action, reason})` com motivos loading / readOnly / notLoaded / dead — `src/server/Net/RemoteGate.luau` · kept 2026-12-09
- Sem sessão, Failed ou Leaving é negado; todos contam como vivos até o CombatState (`isAlive` opcional) — `src/server/Net/RemoteGate.luau` · kept 2026-12-09
- `Cooldowns` ainda não ligado a nenhuma ação; o `cooldownEndsAt` no Denied fica com os handlers de combate — `src/server/Net/Cooldowns.luau` · kept 2026-12-09
- Tolerância de arredondamento 1e-6 no balde — `src/server/Net/TokenBucket.luau` · kept 2026-12-09
- FireServer em State, Result ou Fx soma 1 de suspeita — `src/server/Net/RemoteGate.luau` · kept 2026-12-09
- Um balde por ação (Quest, Loadout e Npc somam mais que o número da tabela); orçamento de 2 KB/s ainda não conferido — `src/server/Net/RemoteGate.luau` · kept 2026-12-09
