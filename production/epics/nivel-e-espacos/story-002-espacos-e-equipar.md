# Story 002: Espaços de poder e equipar

> **Epic**: Nível do personagem e espaços de poder
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/nivel-e-espacos.md`
**Requirement**: `TR-level-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador; ADR-0003: Remotes e validação
**ADR Decision Summary**: Equipar é `PlayerData:setEquipped(player, uids)` (síncrona); o pedido `Loadout.Equip(slot, uid)` passa no `RemoteGate` e a regra é conferida no servidor.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`.

**Control Manifest Rules (Feature Layer)**:
- Required: remote no `NetSchema`; mudança atômica no `PlayerData`
- Forbidden: confiar no cliente sobre o que está equipado
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/nivel-e-espacos.md`, scoped to this story:*

- [ ] **GIVEN** `espirito_punho` no espaço 1, **WHEN** tenta pôr outro `espirito_punho` (outra raridade) no espaço 2, **THEN** é recusado com "Esse poder já está em outro espaço".
- [ ] **GIVEN** nível 9, **WHEN** tenta equipar no espaço 2, **THEN** é recusado (bloqueado).
- [ ] **GIVEN** um save com um `uid` equipado que não existe no inventário, **WHEN** carrega, **THEN** o espaço fica vazio e o caso vai para o log.

---

## Implementation Notes

- `Loadout.canEquip(view, slot, uid, catalog, cfg) → (ok, reason)` pura; handlers `Loadout.Equip`, `Loadout.Unequip`.
- Poder retirado do catálogo (`active = false`) continua equipado e funcionando.

---

## Out of Scope

- História 004: trocar o espaço ativo com 1/2/3.
- Épico HUD: tela de poderes (Tab).

---

## Files

- `src/server/Systems/Level/Loadout.luau`
- `src/shared/Net/NetSchema.luau` (entradas `Loadout.*`)
- `tests/unit/level/Loadout.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/level/Loadout.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/nivel-e-espacos/story-001-curva-de-xp.md`; `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`
- Unlocks: `production/epics/nivel-e-espacos/story-004-trocar-poder-ativo.md`, `production/epics/roleta-de-fragmentos/story-006-liberar-poder.md`
