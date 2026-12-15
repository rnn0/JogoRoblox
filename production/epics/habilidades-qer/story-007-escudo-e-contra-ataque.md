# Story 007: Escudo Giratório e Contra-ataque

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md` (e `design/gdd/combate.md`, regra 12)
**Requirement**: `TR-abil-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 3, passos 2 e 4); ADR-0001: Acerto e esquiva com latência (seção 3)
**ADR Decision Summary**: Escudo = `CombatState:setEffect("shield", until, 0,5)` e o `Damage.apply` multiplica por `1 − shieldReduction`. Contra-ataque = `setEffect("counter", ...)` com a mesma regra de tempo da esquiva (`acceptedTime`, `dodgeCovers`); o primeiro golpe na janela é anulado e devolve o contra-golpe.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Nada novo; tudo passa por `Damage.apply` e `DefenderQueue`.

**Control Manifest Rules (this layer)**:
- Required: todo dano pelo `Damage.apply`; tempos pelo `LagComp`
- Forbidden: um segundo caminho de dano
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md` e `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** o Escudo Giratório ativo, **WHEN** um golpe de 20 acerta, **THEN** o jogador perde 10; se ele esquiva, o escudo continua.
- [ ] **GIVEN** contra-ataque ativo, **WHEN** um inimigo ataca, **THEN** o golpe é anulado e o inimigo leva o dano do contra-ataque e fica atordoado 0,6 s.
- [ ] **GIVEN** contra-ataque ativo e dois golpes juntos, **WHEN** processa, **THEN** só o primeiro é anulado; se ele ativa nos últimos 0,15 s do aviso, sai `PerfectDodge` também.
- [ ] **GIVEN** contra-ataque sem nenhum golpe na janela, **WHEN** a janela acaba, **THEN** nada acontece e a recarga de 8 s foi gasta.

---

## Implementation Notes

- Executor `DefenseAbility`: Escudo (2 s, mais 4 × 6 em volta, raio 5) e Contra-ataque (janela 1,0 s, 40 de dano, `pesado`).
- O contra-golpe é um `DamageHit` do jogador no atacante, com crítico normal; sai `CombatEvents.CounterHit`.

---

## Out of Scope

- Épico Efeitos: "PERFEITO!" e câmera lenta.

---

## Files

- `src/server/Abilities/DefenseAbility.luau`
- `tests/unit/abilities/DefenseAbility.spec.luau`
- `production/qa/evidence/habilidades-story-007-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/abilities/DefenseAbility.spec.luau` passando + playtest no Studio em `production/qa/evidence/habilidades-story-007-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`; `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`

## Files
- src/server/Combat/StrikeMoves.luau (defense), DefenderQueue.luau (counter), src/server/Enemy/EnemyWorld.luau
- src/shared/Config/Abilities.luau (defenses), src/client/Input/AbilityInput.luau, src/client/Main.client.luau
- src/server/Main.server.luau (janela do contra-ataque, escudo)
- tests/unit/combat/StrikeMoves.spec.luau, DefenderQueue.spec.luau

## Completion Notes
Modo automático; revisão: self, no independent review. Contra-ataque (R do Guardião de Punho): janela de 1,0 s, o primeiro golpe inimigo é engolido e o inimigo leva 40 (pesado); a recarga gasta mesmo sem golpe. Escudo Giratório: 50% menos dano por 2 s mais os 6 golpes em volta; a esquiva não o desliga. Falta: o evento `PerfectDodge` e `CounterHit` (só um print no Output) e a conferência no Studio.

## Calls beyond the design
- Contra-ataque e escudo mostram um brilho (Highlight) no personagem pela duração, provisório · aguardando revisão
- A janela vale pelo momento do golpe do inimigo (não pelo momento da decisão) · aguardando revisão
