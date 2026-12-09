# Story 001: PlayerData cria, carrega e valida o registro do jogador

> **Epic**: Dados do jogador e salvamento
> **Status**: In Progress
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/gdd/dados-do-jogador.md`
**Requirement**: `TR-data-001`, `TR-data-003`, `TR-data-004`, `TR-data-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento do jogador
**ADR Decision Summary**: ProfileStore 1.0.3 (copiada para `src/packages`) cuida da trava de sessão e das gravações; o módulo nosso `PlayerData` é o único que lê e muda dados, com modelo, migrações, validação e um adaptador de armazenamento injetado (ProfileStore, `.Mock` ou `FakeStore`).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Limites do DataStore mudaram; ProfileStore usa `UpdateAsync` e `MessagingService`. Nos testes de unidade, só `FakeStore`.

**Control Manifest Rules (this layer)**:
- Required: todo acesso por `PlayerData`; `profile.Data` só com tipos simples; `PlayerData_dev` no Studio escolhido em `PlayerDataConfig`
- Forbidden: importar ProfileStore/`DataStoreService` fora do `PlayerData`; `SetAsync`
- Guardrail: save de 5–30 KB

---

## Acceptance Criteria

*From GDD `design/gdd/dados-do-jogador.md`, scoped to this story:*

- [ ] **GIVEN** um jogador sem registro, **WHEN** ele entra, **THEN** é criado um registro com nível 1, 0 MultiChips, `fragments.poder = 1`, nenhum poder e `schemaVersion = 1`.
- [ ] **GIVEN** um registro salvo com 3 poderes, **WHEN** o jogador sai e entra de novo, **THEN** os 3 poderes voltam com os mesmos `uid`, `powerId` e `rarityId`, e o mapa `mastery` volta igual.
- [ ] **GIVEN** um registro com `currency = −50`, **WHEN** carrega, **THEN** `currency` vira 0.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- Copiar `ProfileStore.luau` 1.0.3 + `LICENSE` para `src/packages/` (versão anotada no topo).
- `PlayerData.new({ store, catalog, clock, config })`; estados `Loading → Loaded / ReadOnly / Failed / Leaving`.
- Carregar: `StartSessionAsync("player_<UserId>", { Cancel })` → `AddUserId` → migrações em ordem → `Reconcile` → validação (ids desconhecidos ficam guardados; negativos viram 0) → `Loaded` → `Changed` com a cópia de exibição.
- `FakeStore` em `tests/` cumpre `StoreAdapter`/`ProfileLike` do ADR.
- Cliente recebe só a cópia de exibição (`getView`), nunca a tabela salva.

---

## Out of Scope

- Story 002: falhas ao carregar e sessão tomada.
- Story 003: gravação importante, mudanças atômicas, somente leitura.
- Story 004: testes no Studio com DataStore real.

---

## Files

- `src/packages/ProfileStore.luau` (new: biblioteca de terceiros, Apache-2.0, sem edição além do cabeçalho com origem e versão)
- `src/packages/LICENSE` (new: licença Apache-2.0 da ProfileStore)
- `src/server/Data/PlayerData.luau` (new: `new`, `loadAsync`, `release`, `getState`, `getView`, `Changed`)
- `src/server/Data/Schema.luau` (new: modelo da versão 1)
- `src/server/Data/Migrations.luau` (new: `run`, lista `steps` vazia)
- `src/server/Data/Validation.luau` (new: negativos viram 0, ids conferidos no catálogo)
- `src/shared/Config/PlayerData.luau` (new: nome do armazenamento, prazos, limite, jogador novo)
- `src/server/Main.server.luau` (modified: cria a ProfileStore e o PlayerData, carrega e solta cada jogador)
- `tests/unit/data/FakeStore.luau` (new: armazenamento falso)
- `tests/unit/data/PlayerData.spec.luau` (new: 15 testes)

---

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/data/PlayerData.spec.luau` (com o falso `tests/unit/data/FakeStore.luau`)
**What to test**:
- Jogador sem registro: nível 1, 0 MultiChips, `fragments.poder = 1`, nenhum poder, `schemaVersion = 1`.
- Ida e volta: 3 poderes voltam com os mesmos `uid`, `powerId`, `rarityId`, e `mastery` igual.
- `currency = −50` ao carregar vira 0.

**Edge cases to cover**:
- `schemaVersion` faltando: tratado como 1 e registrado no log.
- Mais poderes que `powerStorageCap`: nada é apagado.
- `powerId` ou `rarityId` desconhecido: só checar que o PlayerData chama o catálogo, porque a regra é do catalog-004, fora deste sprint.

**Estimated test count**: ~6

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/data/PlayerData.spec.luau` — must exist and pass

**Status**: [x] Criado (15 testes; 92 ok no harness local, falta o print do Studio)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (projeto Rojo e catálogo para validar ids)
- Unlocks: `production/epics/dados-do-jogador/story-002-falhas-ao-carregar.md`, `production/epics/dados-do-jogador/story-003-gravacao-importante.md`
