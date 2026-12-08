# Story 001: Aceitar, desistir e entregar missões

> **Epic**: Missões e NPC
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/missoes-e-npc.md`
**Requirement**: `TR-quest-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0004: Autoridade do movimento; ADR-0002: Salvamento dos dados do jogador
**ADR Decision Summary**: `Quest.Accept`, `Quest.Abandon` e `Quest.Deliver` passam no `RemoteGate`; o servidor confere a distância ao NPC (até 12 studs) com a posição que o `MovementGuard` validou; o progresso mora no save (`PlayerData:updateQuest`) e é contado só no servidor.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro com `FakeStore`; posição injetada.

**Control Manifest Rules (this layer)**:
- Required: remotes no `NetSchema`; distância pela posição do servidor; mudança pelo `PlayerData`
- Forbidden: progresso vindo do cliente
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md`, scoped to this story:*

- [ ] **GIVEN** um jogador com uma missão normal ativa, **WHEN** tenta aceitar outra, **THEN** é recusado com "Termine ou desista da missão atual".
- [ ] **GIVEN** um pedido de entrega a 20 studs do NPC, **WHEN** o servidor confere, **THEN** é descartado.
- [ ] **GIVEN** um jogador nível 3, **WHEN** fala com a Lina, **THEN** ela não oferece missão e mostra o nível 4.

---

## Implementation Notes

- `QuestService.new({ playerData, catalog = QuestCatalog, positions, config })` com os estados da tabela do GDD (Bloqueada → Disponível → Ativa → Pronta → Concluída; contrato → Espera).
- Prova do Despertar e missão de boas-vindas não ocupam o espaço de missão normal.
- O contador de Fragmento só muda na conclusão (desistir não mexe).

---

## Out of Scope

- Histórias 002 e 003: contar objetivos.
- História 004: recompensa.

---

## Files

- `src/server/Systems/Quest/QuestService.luau`
- `src/shared/Net/NetSchema.luau` (entradas `Quest.*`)
- `tests/unit/quest/QuestService.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/QuestService.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/dados-do-jogador/story-003-gravacao-importante.md`; `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/missoes-e-npc/story-007-dados-das-missoes.md`
- Unlocks: `production/epics/missoes-e-npc/story-002-derrotar-explorar-tecnica.md`, `production/epics/missoes-e-npc/story-004-recompensa-e-contador.md`
