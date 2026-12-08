# Story 002: Ataques, fase 2 e fúria

> **Epic**: Chefes
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/chefes.md`
**Requirement**: `TR-boss-001`, `TR-boss-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência; ADR-0004: Quem manda no movimento do personagem; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: Cada ataque do chefe é um `Telegraph` com espera do defensor (ADR-0001 §3, com `rate` do ADR-0007); o rugido empurra 6 studs e dá ao `MovementGuard` uma permissão (grant) para o deslocamento não ser corrigido.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: O empurrão é aplicado no cliente dono do personagem e permitido pelo servidor (ADR-0004).

**Control Manifest Rules (this layer)**:
- Required: ataque pelo `Telegraph`; dano pelo `Damage.apply`; empurrão com grant
- Forbidden: dois avisos do chefe ao mesmo tempo; `math.random`
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/chefes.md`, scoped to this story:*

- [ ] **GIVEN** o chefe chega a 50% da vida, **WHEN** a fase muda, **THEN** ele ruge (empurra 6 studs, sem dano), chama 2 Capangas e faz o Golpe Supremo 5 s depois.
- [ ] **GIVEN** qualquer momento da luta, **WHEN** o chefe escolhe ataques por 1.000 ciclos com semente fixa, **THEN** nunca há dois avisos ativos ao mesmo tempo.
- [ ] **GIVEN** a luta passa de 240 s, **WHEN** entra a fúria, **THEN** as recargas caem 30% e o dano sobe 20%.

---

## Implementation Notes

- `BossBrain` escolhe o ataque pela tabela de pesos da fase (fórmula 2 do GDD), com `rng` injetado e recarga por ataque.
- O Golpe Supremo tem uma faixa segura (anel) tratada na história 003.

---

## Out of Scope

- História 003: postura e anel seguro.
- Épico Efeitos: som e brilho dos ataques.

---

## Files

- `src/server/Systems/Boss/BossBrain.luau`
- `tests/unit/boss/BossBrain.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/boss/BossBrain.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/chefes/story-001-vida-por-grupo-e-reinicio.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`; `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`
- Unlocks: `production/epics/chefes/story-003-postura-e-anel-seguro.md`, `production/epics/chefes/story-005-colosso-no-mundo.md`
