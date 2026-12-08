# Story 009: Postura de chefe

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-???` — o registro não tem entrada própria para a postura (regra 6, fórmula 3); ela é o passo 6 do `Damage.apply`.
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 3, passo 6)
**ADR Decision Summary**: A postura do chefe é calculada dentro do `Damage.apply`, depois do congelado e antes de tirar vida; quebrar a postura atordoa o chefe e cancela o ataque que ele estava avisando.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (this layer)**:
- Required: valores em dados (Chefes); relógio injetado
- Forbidden: um segundo caminho de dano
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** chefe com 3.000 de vida, limite 600, recuperação 150/s, **WHEN** recebe 360/s, **THEN** a postura quebra entre 2,8 e 3,0 s; **WHEN** recebe 40/s, **THEN** nunca quebra.
- [ ] **GIVEN** a postura quebra durante um aviso do chefe, **WHEN** processa, **THEN** o ataque é cancelado (mesmo acima de 50%) e o chefe fica atordoado 2 s.

---

## Implementation Notes

- `Poise.new({ clock })`: `add(bossId, amount, now) → broke: boolean`, com `poise = max(0, poise − decay × dt) + amount`; ao quebrar, zera.
- Ligar como o gancho de postura do `Damage` (história 005); o cancelamento usa `Telegraph` e `DefenderQueue:cancel` (história 008).

---

## Out of Scope

- Épico Chefes: os valores do Colosso (450 e 30/s) e as fases.

---

## Files

- `src/server/Combat/Poise.luau`
- `tests/unit/combat/Poise.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/Poise.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/combate/story-005-dano-e-critico.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`
- Unlocks: `production/epics/chefes/story-003-postura-e-anel-seguro.md`; `production/epics/chefes/story-006-brutamontes-elite.md`
