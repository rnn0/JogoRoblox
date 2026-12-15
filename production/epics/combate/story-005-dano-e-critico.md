# Story 005: Aplicar dano (Damage.apply) e crítico

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-006`, `TR-combat-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seções 3 e 7)
**ADR Decision Summary**: `Damage.apply(hit)` é o único caminho para tirar vida, na ordem: morto/protegido → esquiva/contra → crítico (`rng` injetado) → escudo → congelado (guarda) → postura → vida → crédito → reação → morte. `Fx` e `Result` saem depois, com o resultado final.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `rng` = `Random.new()` do servidor; specs com semente fixa.

**Control Manifest Rules (this layer)**:
- Required: todo dano por `Damage.apply`; todo sorteio pelo `rng` injetado
- Forbidden: `math.random`; um segundo caminho de dano
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** sorteio de crítico injetado como verdadeiro e dano 25, **WHEN** o golpe acerta, **THEN** o dano é 38; **GIVEN** sorteio falso, **THEN** 25.
- [ ] **GIVEN** `critChance` 0,05 e 100.000 acertos simulados com semente fixa, **WHEN** conta os críticos, **THEN** ficam entre 4,8% e 5,2%.
- [ ] **GIVEN** uma habilidade com `hits = 5` e um inimigo que morre no 3º, **WHEN** termina, **THEN** só 3 acertos foram aplicados e nenhum dano foi para outro alvo.
- [ ] **GIVEN** um inimigo que acabou de renascer, **WHEN** leva um golpe em menos de 1 s, **THEN** não há dano (proteção de nascimento).

---

## Implementation Notes

- `Damage.new(deps)` com `health`, `state`, `credit`, `events`, `rng`, `config` e `isProtected` (a praça segura entra por aqui, Área 1 história 003).
- Passos de escudo, congelado e postura chamam ganchos vazios até as histórias que os trazem (009 para postura; Habilidades para escudo e congelar); a ordem fica fixa desde já.
- Arredondar só no fim (`round`), nunca abaixo de 0.

---

## Out of Scope

- História 006: crédito e sinal de abate (aqui só chama `credit:add`).
- História 009: postura de chefe.

---

## Files

src/server/Combat/Damage.luau
src/shared/Types/Combat.luau
src/shared/Config/Combat.luau
tests/unit/combat/Damage.spec.luau

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/combat/Damage.spec.luau`
**What to test**:
- Crítico injetado verdadeiro com dano 25 dá 38; falso dá 25.
- `critChance` 0,05 em 100.000 acertos com semente fixa: entre 4,8% e 5,2%.
- `hits = 5` com o alvo morrendo no 3º: só 3 aplicados, nenhum dano em outro alvo.
- Inimigo que acabou de renascer: sem dano antes de 1 s.

**Edge cases to cover**:
- Dois golpes de jogadores diferentes no mesmo quadro matando o alvo: os dois são registrados (o crédito é do combat-006, fora deste sprint).
- Proteção de nascimento a exatamente 1,0 s.

**Estimated test count**: ~6

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/Damage.spec.luau` — must exist and pass

**Status**: [x] Criado (12 testes; 177 ok no harness local; Studio ainda não rodado)

---

## Dependencies

- Depends on: `production/epics/combate/story-003-vida-e-regeneracao.md`; `production/epics/combate/story-004-estados-de-combate.md`; `production/epics/catalogo-de-poderes/story-002-formula-de-dano.md`
- Unlocks: `production/epics/combate/story-006-credito-e-abate.md`, `production/epics/combate/story-007-golpe-do-jogador.md`, `production/epics/area-1-e-mundo/story-003-praca-segura.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 4/4 passing (testes de unidade)
**Deviations**: ADVISORY — `Damage` não está ligado no `Main.server` ainda: não há chamador nem livro de crédito (combate 006) e a praça segura é da Área 1 003. Quem ligar (combate 006/007) cria o `Damage` com `health`, `state`, `credit`, `rng = Random.new():NextNumber`.
**Test Evidence**: tests/unit/combat/Damage.spec.luau (12 testes); 177 ok no harness local; print do Studio ainda não enviado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Hits que não passam (morto, protegido, esquiva, contra-ataque) devolvem `applied = 0` e o motivo em `blocked`; `Returning` e vida 0 contam como `dead` (`src/server/Combat/Damage.luau`) · aguardando revisão
- Arredondamento meio para cima (38 para 37,5), só no fim (`Damage.apply`) · aguardando revisão
- Golpe de jogador atordoa o inimigo 0,3 s (leve) ou 0,6 s (pesado); golpe pesado de inimigo atordoa o jogador pelo `stunPlayerHeavy`; golpe leve de inimigo não atordoa o jogador (`src/shared/Config/Combat.luau` hitstunLight/hitstunHeavy) · aguardando revisão
- Quem morre no golpe não é atordoado; a morte põe o estado Dead e chama `onKilled` uma vez (`Damage.apply`) · aguardando revisão
- Passos de congelado e postura são ganchos opcionais (`onFrozen`, `onPosture`) até as histórias deles; escudo já usa o efeito `shield` do CombatState · aguardando revisão
- Só golpe de jogador sorteia crítico e entra no crédito (`Damage.apply`) · aguardando revisão
- Tipos `DamageHit`/`DamageOutcome` em `src/shared/Types/Combat.luau` · aguardando revisão
