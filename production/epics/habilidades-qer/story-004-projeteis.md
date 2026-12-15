# Story 004: Projéteis simulados no servidor

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2); ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: Projéteis saem da `origin` aceita e são simulados no servidor com posições **atuais** (não rebobinam), como raios por passo, dentro do laço único; o cliente só desenha.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Raio de parede contra o grupo `Map`; teste contra inimigos com `HitShapes` (não física). Raio injetado para o spec.

**Control Manifest Rules (this layer)**:
- Required: projéteis no servidor a partir da origem aceita, posições atuais; um laço só
- Forbidden: o cliente dizer o que o projétil acertou; `task.delay` por projétil
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md` (regra 5, Edge Cases), scoped to this story:*

- [ ] **GIVEN** o Punho Foguete (20 studs, 90/s, atravessa) e 2 inimigos em linha, **WHEN** sai, **THEN** os dois levam 28, cada um uma vez.
- [ ] **GIVEN** as Lâminas Suspensas sem `pierce` e uma parede a 8 studs, **WHEN** saem, **THEN** somem na parede e ninguém atrás dela leva dano.
- [ ] **GIVEN** um projétil no ar, **WHEN** o dono morre, **THEN** ele continua e o dano conta.

---

## Implementation Notes

- `ProjectileSim.new(deps)`: lista única de projéteis vivos; `step(now, dt)` anda `speed × dt`, testa parede e inimigos no segmento, para no alcance.
- Leque de 5 lâminas em cone de 30°: 5 projéteis com direções espalhadas.

---

## Out of Scope

- Épico Efeitos: o desenho do projétil no cliente.

---

## Files

- `src/server/Abilities/ProjectileSim.luau`
- `tests/unit/abilities/ProjectileSim.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/abilities/ProjectileSim.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/combate/story-002-historico-e-formas.md`; `production/epics/combate/story-005-dano-e-critico.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`

## Files
- src/server/Combat/ProjectileSim.luau, StrikeMoves.luau, src/shared/Input/ProjectileFan.luau
- src/client/Input/AbilityInput.luau, src/server/Main.server.luau
- tests/unit/combat/ProjectileSim.spec.luau

## Completion Notes
Modo automático; revisão: self, no independent review. Lâminas Suspensas (5 em leque de 30°) e Punho Foguete (atravessa) voam no servidor, acertam uma vez por inimigo, somem na parede ou no alcance, e continuam se o dono morre. A esquiva antes do lançamento cancela. Falta conferir no Studio.

## Calls beyond the design
- Projétil que não atravessa acerta o inimigo mais perto da faixa do passo · aguardando revisão
- Projétil desenhado no cliente é só visual (tween reto até o alcance, não some ao acertar) · aguardando revisão
