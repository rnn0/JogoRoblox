# Story 005: Avanços (Investida e Perfuração Total)

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Autoridade do movimento; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: O cliente move o próprio personagem com `LinearVelocity`; o handler que aceita o avanço chama `MovementGuard:grant(distância + 4)` e o servidor acerta quem estiver no caminho, de ponta a ponta, com a largura do Catálogo.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Conferir no Studio que bater na parede para o impulso sem atravessar e que o `MovementGuard` não corrige.

**Control Manifest Rules (this layer)**:
- Required: `grant` no handler que aceita; impulso com `LinearVelocity` e `MaxForce` finito
- Forbidden: `BodyVelocity`; confiar na posição final do cliente
- Guardrail: `MovementGuard` 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md` (regra 6, Edge Cases), scoped to this story:*

- [ ] **GIVEN** a Investida contra uma parede a 10 studs, **WHEN** sai, **THEN** o personagem para na parede e a checagem de movimento não gera suspeita.
- [ ] **GIVEN** 3 inimigos no caminho da Investida (28 studs, largura 5), **WHEN** sai, **THEN** os 3 levam 18 uma vez cada; um inimigo a 4 studs do lado não leva.
- [ ] **GIVEN** a Perfuração Total (12 studs, 14 × 4), **WHEN** acerta um inimigo, **THEN** ele leva 4 acertos e só o último atordoa.

---

## Implementation Notes

- Executor `DashAbility`: caminho = segmento de `origin` na direção da mira com `distance`, cortado pelo raio de parede (grupo `Map`) no servidor; acerto = caixa ao longo do segmento.
- Cliente: o mesmo `Dodge`/impulso da Personagem história 005, com outros números.

---

## Out of Scope

- Jogadores não colidem entre si no combate (configuração de grupos de colisão, épico Personagem).

---

## Files

- `src/server/Abilities/DashAbility.luau`
- `src/client/Abilities/DashMotion.luau`
- `tests/unit/abilities/DashAbility.spec.luau`
- `production/qa/evidence/habilidades-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/abilities/DashAbility.spec.luau` passando + playtest no Studio em `production/qa/evidence/habilidades-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`; `production/epics/personagem-e-controles/story-005-esquiva.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`

## Files
- src/shared/Config/Abilities.luau (dashes), src/client/Input/AbilityInput.luau, src/client/Main.client.luau

## Completion Notes
Modo automático; revisão: self, no independent review. Investida (28 studs) e Perfuração Total (12 studs): o cliente empurra o personagem logo depois do preparo e o servidor acerta toda a faixa à frente no mesmo instante. Falta: folga de movimento para o MovementGuard (ainda não ligado) e conferir no Studio.

## Calls beyond the design
- Perfuração Total anda 30 studs/s por 0,4 s (12 studs) · aguardando revisão
- A faixa inteira é acertada de uma vez no fim do preparo, não conforme o personagem avança · aguardando revisão
