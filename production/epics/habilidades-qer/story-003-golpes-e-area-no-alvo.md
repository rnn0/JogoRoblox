# Story 003: Golpes, golpes de muitos acertos e área no alvo

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-combat-001` (acerto no servidor a partir da origem aceita)
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2); ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: A habilidade usa o mesmo caminho do golpe do jogador (`PlayerStrike`): área a partir da origem aceita, inimigos rebobinados com limite, `Damage.apply` por alvo. Em `hits > 1`, só o primeiro acerto rebobina; os seguintes usam posições atuais, a cada `hitInterval`, numa fila única.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Nada novo além do `PlayerStrike` (Combate história 007).

**Control Manifest Rules (this layer)**:
- Required: o servidor decide; `hits > 1` só o primeiro rebobina; fila única
- Forbidden: `task.delay` por golpe
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md` (regras 2, 4, 7, tabelas), scoped to this story:*

- [ ] **GIVEN** a Rajada (6 × 8 em 1,2 s) num inimigo parado, **WHEN** termina, **THEN** ele levou 8 acertos de 6 e só o último atordoou (`pesado`).
- [ ] **GIVEN** o mouse a 40 studs com uma área no alvo de alcance 20, **WHEN** usa, **THEN** a área fica a 20 studs na mesma direção.
- [ ] **GIVEN** uma habilidade com `windup` 0, **WHEN** sai, **THEN** o servidor manda a área para ser mostrada por 0,15 s (todo golpe legível).

---

## Implementation Notes

- Executor `StrikeAbility` (golpe, golpe em linha, golpe em volta, área no alvo) chama `PlayerStrike` com a forma do Catálogo; direção fixada no uso.
- Broca Ascendente: lança para cima (1 s no ar) inimigos comuns; chefes não são lançados.
- A área visível sai por `Fx` (é efeito, não decisão).

---

## Out of Scope

- História 004 (projéteis) e 005 (avanços).

---

## Files

- `src/server/Abilities/StrikeAbility.luau`
- `tests/unit/abilities/StrikeAbility.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/abilities/StrikeAbility.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/combate/story-007-golpe-do-jogador.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`

## Files
- src/shared/Config/Abilities.luau
- src/server/Combat/StrikeMoves.luau (StrikeMoves.ability)
- src/shared/Input/ActiveLoadout.luau, src/shared/Input/AbilityArea.luau
- src/client/Input/AbilityInput.luau, src/client/Main.client.luau
- tests/unit/combat/StrikeMoves.spec.luau, tests/unit/input/AbilityInputLogic.spec.luau

## Completion Notes
Feito em modo automático; revisão: self, no independent review. Golpes, golpe em linha e em volta funcionam; falta "área no alvo" (nenhum poder do MVP usa) e a conferência no Studio. `maxPendingStrikes` subiu de 3 para 12 (Tempo Parado tem 10 golpes).

## Calls beyond the design
- Tempo entre os golpes: duração em `Config/Abilities.hitSpan` dividida pelo número de golpes (Rajada 0,15 s; padrão 0,4 s) · aguardando revisão
- Barra de teclas Q/E/R no rodapé com a recarga (provisória, até o HUD) · aguardando revisão
- Projéteis e avanços acertam a faixa de uma vez até as histórias 004/005 · aguardando revisão
