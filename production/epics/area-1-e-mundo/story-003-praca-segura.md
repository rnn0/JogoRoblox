# Story 003: Praça segura

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-???` — o registro não tem entrada para a praça segura (regra 3 e Edge Cases do GDD).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: Todo dano passa por `Damage.apply`, que primeiro confere "morto ou protegido". A praça entra como uma proteção a mais: alvo ou atacante dentro dela = sem dano.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Conta pura de caixa (sem `GetPartsInPart`); a posição é a que o servidor tem.

**Control Manifest Rules (this layer)**:
- Required: um dono por estado (vida só no `Damage`/`Health`); dependências em `new(deps)`
- Forbidden: um segundo caminho de dano fora do `Damage.apply`
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md` (regra 3, Edge Cases), scoped to this story:*

- [ ] **GIVEN** um jogador dentro da praça, **WHEN** um golpe de inimigo o atinge, **THEN** não há dano.
- [ ] **GIVEN** um jogador na borda de dentro da praça, **WHEN** ele golpeia um inimigo fora dela, **THEN** não há dano no inimigo.
- [ ] **GIVEN** um inimigo perseguindo um jogador que entra na praça, **WHEN** o jogador fica lá, **THEN** o inimigo volta antes de entrar (`leashRange` 80 < 90).

---

## Implementation Notes

- `SafeZone.new({ world })` com `contains(position): boolean` a partir de `World.plaza`.
- `Damage.apply` recebe um `isProtected(id)` injetado; aqui ele é composto com `SafeZone` no `Main.server`.
- O terceiro critério depende do `leashRange` do épico Inimigos e IA; aqui basta o spec de `WorldRules` (história 001) e o playtest quando os inimigos existirem.

---

## Out of Scope

- Épico Combate: o `Damage.apply` em si.
- Épico Inimigos e IA: a volta ao acampamento.
- Comando "Voltar para a praça" (épico HUD).

---

## Files

- `src/server/World/SafeZone.luau`
- `tests/unit/world/SafeZone.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/world/SafeZone.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`; épico Combate, história do `Damage.apply` (ainda não escrita); épico Inimigos e IA, história do `leashRange` (ainda não escrita)
- Unlocks: nenhuma
