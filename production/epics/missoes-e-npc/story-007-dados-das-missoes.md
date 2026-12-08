# Story 007: Dados das missões e missão de boas-vindas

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

**ADR Governing Implementation**: ADR-0006: Organização do código e testes
**ADR Decision Summary**: As cadeias de missão, os contratos e as falas dos NPCs são dados em `src/shared/Config/`, validados ao iniciar e testados sem o Roblox rodando.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro.

**Control Manifest Rules (this layer)**:
- Required: dados em `Config`; spec de validação
- Forbidden: texto de missão no código
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/missoes-e-npc.md`, scoped to this story:*

- [ ] **GIVEN** jogador novo, **WHEN** termina a missão de boas-vindas, **THEN** tem 1 poder, 50 MultiChips e o contador de Fragmento em 0.
- [ ] **GIVEN** os dados das missões, **WHEN** o teste de validação roda, **THEN** as 3 cadeias têm 4 missões cada, com os tipos, zonas e níveis mínimos da tabela do GDD (Duda 1, Lina 4, Aldo 8), e nenhuma fala está vazia.

---

## Implementation Notes

- `QuestCatalog` em `src/shared/Config/Quests.luau`: boas-vindas, as 3 cadeias, conjuntos de contrato, 2–3 balões por missão (tom leve; nenhuma frase copiada de anime, Pilar 4).
- O NPC Mestre Orvalho entrega a boas-vindas; ela não conta para o contador de Fragmento.

---

## Out of Scope

- História 008: os NPCs no mapa.

---

## Files

- `src/shared/Config/Quests.luau`
- `tests/unit/quest/QuestCatalog.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/quest/QuestCatalog.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/missoes-e-npc/story-001-aceitar-e-entregar.md`
