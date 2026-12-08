# Story 004: Pedido de rolar e avisos no servidor

> **Epic**: Roleta de Fragmentos
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-004`, `TR-roll-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: `Roll.Roll(fragmentType)` passa no `RemoteGate` (frequência 2 por vez / 1 por s → formato → estado: `Loaded`, fora de combate → handler). O resultado vai por `Result` só depois da gravação aceita ou da 1ª tentativa falhar. Insano manda `Result("Announce", {scope = "server"})` para todos; Lendário, `scope = "near"` a 40 studs.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: O cliente põe o aviso no chat com `TextChannel:DisplaySystemMessage` (só roda no cliente). Testar com 2 clientes locais no Studio.

**Control Manifest Rules (Feature Layer)**:
- Required: remote no `NetSchema`; avisos só por `Result("Announce")`; "em combate" por `CombatState:inCombat`
- Forbidden: `RemoteFunction`; remote novo para avisos
- Guardrail: `RemoteGate` + `PlayerData` + `State` 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md`, scoped to this story:*

- [ ] **GIVEN** um jogador tira Insano, **WHEN** a animação termina, **THEN** todos os jogadores do servidor veem o aviso com o nome dele e do poder; Lendário aparece só para quem está a até 40 studs.
- [ ] **GIVEN** um jogador que levou dano há 3 s, **WHEN** pede `Roll`, **THEN** recebe `Result("Denied", {reason = "inCombat"})` e nada é gasto.
- [ ] **GIVEN** o jogador clica Rolar 5 vezes rápido, **WHEN** os pedidos chegam, **THEN** cada rolagem aceita gasta exatamente 1 Fragmento e as sobras são descartadas pelo limitador.

---

## Implementation Notes

- Handler `Roll.Roll` em `server/Systems/Roll` chama `RollService.roll` (história 002) e monta o `Result("Roll", {uid, powerId, rarity})`.
- Se o jogador sair durante a animação, o resultado já está salvo; o aviso "Você tirou [poder] enquanto estava fora" usa o `pendingReveal` do save (Rede e validação).

---

## Out of Scope

- História 005: animação e painel.
- Épico HUD: fila de avisos na tela.

---

## Files

- `src/server/Systems/Roll/RollHandler.luau`
- `src/shared/Net/NetSchema.luau` (entrada `Roll.Roll`)
- `tests/unit/roll/RollHandler.spec.luau`
- `production/qa/evidence/roleta-story-004-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/roll/RollHandler.spec.luau` passando + playtest no Studio com 2 clientes em `production/qa/evidence/roleta-story-004-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/roleta-de-fragmentos/story-002-rolar-e-gravar.md`; `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/roleta-de-fragmentos/story-005-painel-e-revelacao.md`
