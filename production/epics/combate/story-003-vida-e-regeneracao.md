# Story 003: Vida, regeneração e espelho para a tela

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 1)
**ADR Decision Summary**: `Health` (servidor) guarda `hp` e `maxHp` de toda entidade por `EntityId` e é o único módulo que muda vida. A cada mudança escreve os atributos `Hp`/`MaxHp` e copia para `Humanoid.MaxHealth` e depois `Health`, nunca abaixo de 1 com renascer pendente, e nunca lê de volta. Vida máxima = `baseHp + hpPerLevel × (level − 1)`; subir de nível enche a vida. Regeneração numa só passada no laço.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: `Humanoid.Health` é limitado por `MaxHealth`: sempre escrever `MaxHealth` primeiro. O espelho é injetado (`mirror`) para o spec rodar sem Roblox.

**Control Manifest Rules (this layer)**:
- Required: vida só em `Health`; atributos `Hp`/`MaxHp` espelham
- Forbidden: escrever `hp`, `Hp` ou `Humanoid.Health` fora de `Damage.apply`/`Health:heal`/`Health:setMax`; ler `Humanoid.Health` para decidir algo; `humanoid:TakeDamage`
- Guardrail: regeneração numa passada só, dentro do orçamento de Combate (1,5 ms)

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** nível 1, **WHEN** calcula a vida máxima, **THEN** é 100; **GIVEN** nível 10, **THEN** 172.
- [ ] **GIVEN** jogador sem levar dano há 6 s com 50/172 de vida, **WHEN** passa 1 s, **THEN** a vida sobe ~6,9 (4% de 172).
- [ ] **GIVEN** vida 0 com renascer pendente, **WHEN** o espelho escreve, **THEN** o `Humanoid` recebe 1 e o atributo `Hp` recebe 0; `MaxHealth` é escrito antes de `Health`.

---

## Implementation Notes

- `Health.new({ clock, config, mirror })`: `register(id, maxHp)`, `get(id)`, `setMax(id, maxHp, fill?)`, `heal(id, amount)`, `regenStep(now, lastDamageTakenAt)`; a função que tira vida é chamada só por `Damage` (história 005).
- `CombatConfig` em `src/shared/Config/Combat.luau` com os valores da seção "CombatConfig" do ADR-0007.

---

## Out of Scope

- História 005: tirar vida.
- Épico Nível: avisar a mudança de nível (aqui só `setMax(..., fill = true)`).

---

## Files

- `src/server/Combat/Health.luau`
- `src/shared/Config/Combat.luau`
- `tests/unit/combat/Health.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/Health.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/combate/story-005-dano-e-critico.md`, `production/epics/personagem-e-controles/story-003-personagem-camera-e-renascer.md`
