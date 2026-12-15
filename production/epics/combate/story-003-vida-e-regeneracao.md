# Story 003: Vida, regeneração e espelho para a tela

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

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

src/shared/Config/Combat.luau
src/server/Combat/Health.luau
src/server/Main.server.luau
tests/unit/combat/Health.spec.luau

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/combat/Health.spec.luau`
**What to test**:
- Vida máxima: nível 1 = 100, nível 10 = 172.
- Regeneração: 6 s sem dano, 50/172, depois de 1 s sobe ~6,9 (4% de 172).
- Espelho com vida 0 e renascer pendente: o `Humanoid` recebe 1, o atributo `Hp` recebe 0, e `MaxHealth` é escrito antes de `Health`. Usar um Humanoid falso que grava a ordem das escritas.

**Edge cases to cover**:
- A regeneração não passa da vida máxima.
- Dano a 5,9 s reinicia a espera, e não há regeneração.
- Subir de nível com a vida cheia ou pela metade segue a regra do GDD.

**Estimated test count**: ~7

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/Health.spec.luau` — must exist and pass

**Status**: [x] Criado (16 testes; Studio 153 ok antes da revisão, 156 ok no harness local depois)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/combate/story-005-dano-e-critico.md`, `production/epics/personagem-e-controles/story-003-personagem-camera-e-renascer.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing
**Deviations**: ADVISORY — `stepRegen(now)` e `register(id, maxHp, regenerates?)` diferem da Key Interfaces do ADR-0007 (`stepRegen(now, inCombat)`); a espera vem do horário gravado por `subtract`. Atualizar o texto do ADR quando ele for editado.
**Test Evidence**: tests/unit/combat/Health.spec.luau (16 testes); Studio production/qa/evidence/story-003-vida-e-regeneracao/studio-1-ok.png (153 ok, antes da revisão); 156 ok no harness local depois do PR #41
**Reviewed by**: /code-review (roblox-specialist, achados conferidos) — APPROVED WITH SUGGESTIONS, 1, 2 e 4 aplicadas no PR #41
**Closed by**: Claude, no modo automático pedido pelo Renan em 2026-12-15 (escolhas abaixo aguardam a revisão dele)

## Calls beyond the design
- `subtract` grava o horário do dano; sem callback `inCombat` (`src/server/Combat/Health.luau`) · aguardando revisão
- Só entidade registrada com `regenerates` (jogador) regenera (`Health.register`) · aguardando revisão
- `heal` não cura vida 0 (renascer enche) (`Health.heal`) · aguardando revisão
- Primeiro passo da regeneração só começa a contar (`Health.stepRegen`) · aguardando revisão
- `dropLifetime` fora do CombatConfig, fica para a história do Coletar (`src/shared/Config/Combat.luau`) · aguardando revisão
- Espelho mostra a vida arredondada para cima, só quando o inteiro muda; Humanoid mostra 1 com vida 0 (`Health.changed`/`writeMirror`) · aguardando revisão
- Main já cria Health, roda `stepRegen` no laço e acha o modelo por `healthModels` (`src/server/Main.server.luau`) · aguardando revisão
