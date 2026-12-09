# Story 001: NetSchema, remotes por ação e validadores de formato

> **Epic**: Rede e validação no servidor
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/gdd/rede-e-validacao.md`
**Requirement**: `TR-net-001`, `TR-net-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: `RemoteEvent`/`UnreliableRemoteEvent` comuns, um remote por ação criado pelo servidor a partir do `NetSchema`; o `RemoteGate` passa todo pedido por frequência → formato → estado → handler; validadores `V` em Luau puro.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `UnreliableRemoteEvent` descarta pacote > 1000 bytes; ~500 `FireServer`/s por cliente por tipo de remote.

**Control Manifest Rules (this layer)**:
- Required: todo remote no `NetSchema`; todo pedido pelo `RemoteGate`; validadores rejeitam NaN, infinito, `table`, `Instance`, `buffer`, string longa; argumento faltando = inválido, sobrando = ignorado
- Forbidden: `RemoteFunction`; `OnServerEvent` fora do `RemoteGate`; biblioteca de rede
- Guardrail: `RemoteGate` + `PlayerData` + `State` em 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/rede-e-validacao.md`, scoped to this story:*

- [ ] **GIVEN** um pedido `Ability` com `slot = "X"`, **WHEN** chega ao servidor, **THEN** é descartado e a suspeita sobe 1.
- [ ] **GIVEN** um `aimDir` com NaN, **WHEN** chega, **THEN** é descartado antes de qualquer cálculo de acerto, +1 suspeita.
- [ ] **GIVEN** um `aimDir` de tamanho 50, **WHEN** chega, **THEN** é descartado (fora de 0,9–1,1).
- [ ] **GIVEN** um cliente que dispara `Combat.M1` com dano no argumento, **WHEN** o servidor recebe, **THEN** o argumento extra é ignorado e o handler recebe só os argumentos do esquema.

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `src/shared/NetSchema.luau` com as ações da regra 1 do GDD (Combat, Net, Roll, Quest, Loadout, Npc) e os campos `args`, `rate`, `whenDead`, `readOnlyOk`, `whenLoading`.
- Validadores `V.unitVector`, `V.position`, `V.serverTime`, `V.enum`, `V.idIn`, `V.uid`, `V.int` puros; contar argumentos com `select("#", ...)`.
- `RemoteGate:process(player, action, args): ProcessOutcome` é o núcleo puro testado; `RemoteGate:handle` registra handlers em `xpcall`.
- O 4º critério do GDD fala do dano aplicado pelo Catálogo; aqui se testa a parte da rede (o argumento extra não chega ao handler). O dano fica no épico Combate.

---

## Out of Scope

- Story 002: frequência, recargas, estado.
- Story 003: suspeita e kick (aqui só chama `Suspicion.add` falso).

---

## Files

- `src/shared/NetSchema.luau` (new: 16 ações, canais State/Result/Fx, `split`)
- `src/shared/Net/Validators.luau` (new: `V.unitVector`, `position`, `serverTime`, `enum`, `idIn`, `id`, `uid`, `int`)
- `src/shared/Config/Net.luau` (new: limites e baldes por ação)
- `src/server/Net/RemoteGate.luau` (new: `new`, `handle`, `process`, `start`)
- `src/client/Net/NetClient.luau` (new: `new`, `get`, `on`)
- `src/server/Main.server.luau` (modified: cria o RemoteGate e os remotes)
- `tests/unit/net/Validators.spec.luau` (new: 20 testes)
- `tests/unit/net/RemoteGate.spec.luau` (new: 14 testes)

---

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file paths**: `tests/unit/net/Validators.spec.luau`, `tests/unit/net/RemoteGate.spec.luau`
**What to test**:
- `Ability` com `slot = "X"`: descartado, suspeita +1.
- `aimDir` com NaN: descartado antes de qualquer cálculo, +1.
- `aimDir` de tamanho 50: descartado (fora de 0,9–1,1).
- Argumento extra (dano) em `Combat.M1`: ignorado; o handler recebe só o que o esquema define.

**Edge cases to cover**:
- `aimDir` com infinito; tamanho 0,9 e 1,1 exatos passam; 0,89 e 1,11 falham.
- Tipo errado (string no lugar de Vector3; tabela no lugar de número).
- `V.idIn` com id que não existe no catálogo.

**Estimated test count**: ~10

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/net/Validators.spec.luau`, `tests/unit/net/RemoteGate.spec.luau` — must exist and pass

**Status**: [x] Criados (33 testes). Studio: `[Testes] 76 ok, 0 falharam` em `production/qa/evidence/story-001-esquema-e-validadores/studio-76-ok.png` (2026-12-09)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (projeto e ids para `V.idIn`)
- Unlocks: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 4/4 passing
**Deviations**: None. Code-review suggestions noted for later: no rate limit or kick until net-002/net-003 (do not publish before them); confirm the UnreliableRemoteEvent size limit (900 vs 1000 bytes) when `sendFx` is built; NetSchema id sets come from Config/Catalog, not the CatalogStore.
**Test Evidence**: `tests/unit/net/Validators.spec.luau` (20), `tests/unit/net/RemoteGate.spec.luau` (14); Studio `[Testes] 76 ok, 0 falharam` in `production/qa/evidence/story-001-esquema-e-validadores/studio-76-ok.png` (taken before the review fix, which added 1 test; 77 ok in the local harness)
**Reviewed by**: /code-review in this session (roblox-specialist helper), APPROVED WITH SUGGESTIONS; suggestion 2 (traceback with non-string error) applied

## Calls beyond the design
- `V.id` checks only the shape of ids that have no catalog list yet (questId, spawnId, itemId, potionType), up to 64 chars of `[%w_-]` (`src/shared/Net/Validators.luau`) · kept 2026-12-09
- Accepted while dead: Loadout.*, Roll.Roll, Quest.Abandon, Net.Ping; the rest need a live character (`src/shared/NetSchema.luau`) · kept 2026-12-09
- Accepted in Read-only data: only Combat.* and Net.Ping (`src/shared/NetSchema.luau`) · kept 2026-12-09
- `Combat.Dodge` moveDir must be a unit vector 0.9–1.1 (`src/shared/NetSchema.luau`) · kept 2026-12-09
- `unitLengthEpsilon` 1e-4 so the exact 0.9 / 1.1 limits pass with float32 vectors (`src/shared/Config/Net.luau`) · kept 2026-12-09
- Loadout slots 1–3 and `remoteWaitWarningSeconds` 10 (`src/shared/Config/Net.luau`) · kept 2026-12-09
