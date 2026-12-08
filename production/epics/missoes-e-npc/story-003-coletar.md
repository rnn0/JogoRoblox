# Story 003: Objetivo Coletar (item só para um jogador)

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 8)
**ADR Decision Summary**: A queda é um registro do servidor (`QuestDrops`: dono, posição, validade), criado a partir do `Killed`; o servidor manda `Result("Drop", {id, position})` só para o dono; pegar = `Quest.Collect(id)` pelo `RemoteGate`, conferindo dono, validade e distância (até 6 studs, posição do servidor).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; `rng` injetado para a chance de 50%.

**Control Manifest Rules (this layer)**:
- Required: `QuestDrops` no servidor; `Result("Drop")` só para o dono; `Quest.Collect` conferido
- Forbidden: item físico no `Workspace` do servidor (todos veriam e poderiam tocar)
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md` e ADR-0007, scoped to this story:*

- [ ] **GIVEN** a missão "Coletar 4 caixas" e 2 jogadores com crédito no mesmo abate, **WHEN** o item cai, **THEN** cada um tem o próprio sorteio de 50% e só vê o próprio item.
- [ ] **GIVEN** um item do jogador A, **WHEN** o jogador B manda `Quest.Collect` com o id, **THEN** é recusado.
- [ ] **GIVEN** um item que ninguém pegou, **WHEN** passa a validade, **THEN** ele some e o próximo abate pode derrubar outro.

---

## Implementation Notes

- **Conflito a resolver na implementação:** o GDD diz que o item some em 30 s (Edge Cases) e o ADR-0007 põe `dropLifetime` 60 s no `CombatConfig`. A validade fica em dados (`dropLifetime`); usar 30 s, que é o valor de design, e corrigir o exemplo do ADR numa nota quando a história fechar.
- `QuestDrops.new({ rng, clock, config })`: `onKilled(info)`, `collect(player, id, position)`.

---

## Out of Scope

- Épico Efeitos: o visual do item no cliente.

---

## Files

- `src/server/Systems/Quest/QuestDrops.luau`
- `src/client/Quest/DropRenderer.luau`
- `tests/unit/quest/QuestDrops.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/QuestDrops.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`; `production/epics/combate/story-006-credito-e-abate.md`
- Unlocks: `production/epics/missoes-e-npc/story-008-npcs-e-playtest.md`
