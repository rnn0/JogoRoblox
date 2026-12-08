# Story 002: Rolar, contar a garantia e gravar junto

> **Epic**: Roleta de Fragmentos
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-003`, `TR-roll-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: `PlayerData:applyRoll(player, fragmentType, power, newPity)` gasta o Fragmento, adiciona o poder e atualiza a garantia numa função síncrona só, e então pede gravação importante; devolve `false` fora de `Loaded`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Testado com o `FakeStore` do épico Dados do jogador.

**Control Manifest Rules (Feature Layer)**:
- Required: gasto e prêmio na mesma função do `PlayerData`; sorteio pelo `rng` injetado
- Forbidden: yield entre ler e escrever os dados
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro (por evento)

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md`, scoped to this story:*

- [ ] **GIVEN** `pityCount` 49, **WHEN** rola, **THEN** o resultado é Lendário ou Insano e `pityCount` vira 0; **GIVEN** `pityCount` 10, **WHEN** sai Lendário, **THEN** vira 0; **WHEN** sai Épico, **THEN** vira 11.
- [ ] **GIVEN** 1 Fragmento e inventário 29/30, **WHEN** rola, **THEN** gasta 1 Fragmento, o inventário fica 30/30, e Fragmento e poder estão na mesma gravação.
- [ ] **GIVEN** inventário 30/30, **WHEN** tenta rolar, **THEN** é recusado e nenhum Fragmento é gasto.
- [ ] **GIVEN** 1 Fragmento ganho e 1 comprado do mesmo tipo, **WHEN** rola, **THEN** gasta o ganho primeiro.

---

## Implementation Notes

- `RollService.new({ playerData, catalog, pools, rng, config })`: `roll(player, fragmentType) → RollOutcome | DeniedReason`; sorteia poder (Catálogo fórmula 2, `CatalogPools`) e raridade (história 001) de forma independente; `uid` novo por resultado; `fromPaid` quando o Fragmento é comprado.
- Poção: vale a do momento do sorteio no servidor.

---

## Out of Scope

- História 004: o pedido `Roll.Roll` pelo `RemoteGate` e os avisos.
- Compra de Fragmentos e a política regional (Loja, Vertical Slice).

---

## Files

- `src/server/Systems/Roll/RollService.luau`
- `tests/unit/roll/RollService.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/roll/RollService.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/roleta-de-fragmentos/story-001-chances-da-raridade.md`; `production/epics/dados-do-jogador/story-003-gravacao-importante.md`; `production/epics/catalogo-de-poderes/story-003-conjuntos-de-sorteio.md`
- Unlocks: `production/epics/roleta-de-fragmentos/story-004-pedido-e-avisos.md`, `production/epics/roleta-de-fragmentos/story-006-liberar-poder.md`
