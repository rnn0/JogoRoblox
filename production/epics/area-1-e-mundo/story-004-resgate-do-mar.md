# Story 004: Resgate do mar

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 5); ADR-0004: Autoridade do movimento
**ADR Decision Summary**: O mar é zona de resgate: peças invisíveis com tag `SeaZone` (fora do grupo `Map`, sem colisão) cobrem o mar inteiro; o estado `Swimming` do `Humanoid` fica desligado; quem fica 2 s dentro de uma `SeaZone` (conferido no laço do `MovementGuard`) volta ao ponto de orla mais perto com `MovementGuard:reset`, sem dano. Cair do penhasco da Mansão vale o mesmo.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Onde faltar `SeaZone` sobre água de Terrain, o personagem boia; conferir no Studio que o mar inteiro está coberto.

**Control Manifest Rules (this layer)**:
- Required: checagem dentro do laço único do `MovementGuard`; teleporte chama `MovementGuard:reset`; correção = `PivotTo` + `Result("Correct")`
- Forbidden: `task.delay` por jogador; dano ou suspeita por cair no mar
- Guardrail: `MovementGuard` 0,5 ms/quadro (conta de caixa, sem raio a mais)

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md` (regra 11, Edge Cases), scoped to this story:*

- [ ] **GIVEN** um jogador cai no mar, **WHEN** passam 2 s, **THEN** ele está no ponto de orla mais perto, com a mesma vida e sem suspeita.
- [ ] **GIVEN** um jogador que entra no mar e sai em 1,5 s, **WHEN** o laço roda, **THEN** nada acontece.
- [ ] **GIVEN** um jogador que cai do penhasco da Mansão, **WHEN** passam 2 s, **THEN** ele volta à orla do mesmo jeito.

---

## Implementation Notes

- `SeaRescue.new({ world, clock, cfg, reset })` com `step(player, position, now)`; guarda `enteredAt` por jogador; `seaRescueDelay` 2 s do `CombatConfig`.
- Zonas lidas de `CollectionService:GetTagged("SeaZone")` uma vez ao iniciar e guardadas como caixas (`CFrame` + `Size`); o spec usa caixas falsas.
- Ponto de volta = o mais perto de `World.shorePoints`.
- Liga ao `MovementGuard` da Rede história 004 como passo extra do mesmo laço.

---

## Out of Scope

- Rede história 004: o `MovementGuard` em si e o `killY`.
- História 002: colocar as peças `SeaZone` no mapa.

---

## Files

- `src/server/World/SeaRescue.luau`
- `tests/unit/world/SeaRescue.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/world/SeaRescue.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`; `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`
- Unlocks: `production/epics/area-1-e-mundo/story-006-teste-com-jogadores-novos.md`
