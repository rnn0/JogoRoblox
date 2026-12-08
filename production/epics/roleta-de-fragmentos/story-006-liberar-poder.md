# Story 006: Liberar um poder por MultiChips

> **Epic**: Roleta de Fragmentos
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-???` — o registro não tem entrada para Liberar (regra 14).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: `PlayerData:releasePower(player, uid, value)` tira o poder e soma a moeda na mesma função síncrona; maestria e Despertar ficam no `powerId` e não são apagados.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`.

**Control Manifest Rules (Feature Layer)**:
- Required: mudança atômica no `PlayerData`; valor em dados (Economia)
- Forbidden: yield no meio da mudança
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md` (regra 14, Edge Cases), scoped to this story:*

- [ ] **GIVEN** um poder Raro não equipado, **WHEN** o jogador libera, **THEN** o poder sai do inventário, ele ganha o `releaseValue` de Raro em MultiChips e a maestria do `powerId` continua igual.
- [ ] **GIVEN** o único poder equipado, **WHEN** tenta liberar, **THEN** é recusado.
- [ ] **GIVEN** um poder Lendário, **WHEN** pede para liberar sem confirmação, **THEN** o servidor recusa; com `confirmed = true`, aceita.

---

## Implementation Notes

- Handler `Roll.Release(uid, confirmed)` no `NetSchema`; `releaseValue` por raridade vem da Economia (`src/shared/Config/Economy.luau`); enquanto a Economia não existir, usar valores provisórios marcados no arquivo.
- Liberar está na lista de corte do MVP (último item): se o prazo apertar, esta história é a primeira a sair.

---

## Out of Scope

- Épico Economia: definir os valores finais.

---

## Files

- `src/server/Systems/Roll/ReleaseHandler.luau`
- `tests/unit/roll/ReleaseHandler.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/roll/ReleaseHandler.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/roleta-de-fragmentos/story-002-rolar-e-gravar.md`; `production/epics/nivel-e-espacos/story-002-espacos-e-equipar.md`
- Unlocks: nenhuma
