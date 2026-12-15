# Story 006: Tempo Parado e Lento

> **Epic**: Habilidades Q/E/R
> **Status**: In Review
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seções 3 e 6)
**ADR Decision Summary**: Congelado = `rate 0` no aviso; o dano levado vai para `storedDamage` (passo 5 do `Damage.apply`) e é aplicado todo de uma vez ao descongelar, com reação `pesado`. Lento = `rate × (1 − slow)`. Cada mudança de ritmo regrava os atributos e reagenda a decisão do golpe.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Congelado também para o `Humanoid` (`MoveTo` parado) e a IA não pensa; a raiz não precisa ancorar.

**Control Manifest Rules (this layer)**:
- Required: `Telegraph.setRate`; reagendar a decisão; dano pelo `Damage.apply`
- Forbidden: pausar apagando e recriando o aviso
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md`, scoped to this story:*

- [ ] **GIVEN** 3 inimigos a 10 studs e 1 chefe a 12 studs, **WHEN** o Tempo Parado é usado, **THEN** os 3 inimigos ficam parados por 2,0 s e o chefe fica 50% mais lento por 2,0 s.
- [ ] **GIVEN** um inimigo congelado que levou 70 de dano, **WHEN** o tempo volta, **THEN** a vida cai 70 de uma vez, sai um número único de 70 e ele fica imune a congelamento por 4 s.
- [ ] **GIVEN** um inimigo congelado no meio de um aviso a 40%, **WHEN** o tempo volta, **THEN** o aviso continua de 40%.
- [ ] **GIVEN** dois Tempo Parado juntos, **WHEN** o segundo pega o mesmo inimigo, **THEN** não acumula nem renova; e se quem parou o tempo morre, o tempo volta na hora.

---

## Implementation Notes

- `TimeControl.new(deps)`: `freeze(enemyId, until, ownerId)`, `slow(enemyId, factor, until)`, `step(now)` para soltar; ao soltar chama `Damage` com o `storedDamage` e marca `freezeImmuneUntil`.
- Soco Temporal: Lento 40% por 2 s (andar e aviso). Chefes: Lento 50% em vez de congelar.
- O espírito soca durante o congelamento: 8 × 10, cada acerto passa pelo `Damage.apply` (crítico por acerto).

---

## Out of Scope

- Épico Efeitos: o efeito de "tempo parado" na tela.

---

## Files

- `src/server/Abilities/TimeControl.luau`
- `tests/unit/abilities/TimeControl.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/abilities/TimeControl.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-001-ciclo-da-habilidade.md`; `production/epics/combate/story-005-dano-e-critico.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`
- Unlocks: `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`

## Files
- src/server/Combat/TimeControl.luau
- src/server/Combat/PlayerStrike.luau, StrikeMoves.luau, Damage.luau (noCrit)
- src/server/Enemy/EnemyHandle.luau, EnemyBodies.luau (setTimeScale)
- src/shared/Config/Abilities.luau, Combat.luau
- src/server/Main.server.luau
- tests/unit/combat/TimeControl.spec.luau (+ StrikeMoves, PlayerStrike, Damage, EnemyHandle)

## Completion Notes
Corrige o relato do Renan (2026-12-15): o Tempo Parado só dava dano e não congelava. Agora congela inimigos comuns por 2 s (corpo e aviso param), guarda o dano e o aplica de uma vez, pesado, sem novo crítico; imunidade de 4 s; chefe só fica 50% mais lento; Soco Temporal deixa lento 40% por 2 s; se quem parou morre ou sai, o tempo volta. Revisão: self, no independent review. Falta conferir no Studio. Não há número de dano único na tela (Efeitos).

## Calls beyond the design
- O congelamento atinge quem a primeira pancada do Tempo Parado toca (esfera de 14 studs) · aguardando revisão
- O dano guardado solta empurrando o inimigo para longe de quem usou · aguardando revisão
