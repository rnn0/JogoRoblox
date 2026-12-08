# Story 005: O Colosso no mundo (Studio)

> **Epic**: Chefes
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/chefes.md`
**Requirement**: `TR-boss-001`, `TR-boss-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Orçamento de desempenho do servidor; ADR-0001: Acerto e esquiva com latência; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: O chefe roda no laço único do servidor com `PerfMonitor:measure`; o estado do aviso vai por atributos do modelo; a recompensa sai do `Killed` para Economia, Missões e Treino.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Modelo próprio do Colosso (espírito do Barão Vesper, silhueta original); testar com 2–4 clientes locais.

**Control Manifest Rules (this layer)**:
- Required: laço único; atributos para o aviso; `Killed` para recompensas
- Forbidden: script próprio dentro do modelo do chefe
- Guardrail: Inimigos e IA 3,0 ms/quadro com o chefe e 60 inimigos acordados

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** o place no Studio com 2 clientes, **WHEN** os dois entram na arena e derrotam O Colosso, **THEN** a fase 2 entra em 50%, ambos recebem a recompensa da Economia e o golpe final toca a câmera lenta.
- [ ] **GIVEN** a luta com 60 inimigos acordados no mapa, **WHEN** o `PerfMonitor` mede, **THEN** Inimigos e IA fica abaixo de 3,0 ms por quadro.

---

## Implementation Notes

- `BossSpawner` liga `BossFight`, `BossBrain`, `BossAttacks` e `BossRespawn` na raiz (`Main.server`).
- Registro das medições e capturas em `production/qa/evidence/chefes-story-005-evidence.md`.

---

## Out of Scope

- História 007: playtest com pessoas.

---

## Files

- `src/server/Systems/Boss/BossSpawner.luau`
- `production/qa/evidence/chefes-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: teste no Studio documentado em `production/qa/evidence/chefes-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/chefes/story-002-ataques-e-fases.md` a `story-004-renascer-e-aviso.md`; `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`; `production/epics/economia/story-002-recompensa-por-abate.md`
- Unlocks: `production/epics/chefes/story-007-playtest-dos-chefes.md`; `production/epics/treino-e-despertar/story-005-tempo-ate-o-despertar.md`; `production/epics/missoes-e-npc/story-006-elite-e-chefe-na-missao.md`
