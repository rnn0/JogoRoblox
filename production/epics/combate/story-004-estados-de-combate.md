# Story 004: Estados de combate no servidor

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-004` (e `TR-char-003`, do épico Personagem)
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 2); ADR-0003: Remotes e validação
**ADR Decision Summary**: `CombatState` guarda estado, `stunEndsAt`, `lastDamageTakenAt`, `lastDamageDealtAt` e efeitos com fim (`iframes`, `shield`, `counter`, `spawnProtect`, `frozen`, `slow`). "Em combate" = dano nos últimos 5 s. O servidor escreve os atributos `CombatState` e `StunEndsAt`; o `RemoteGate` recusa ataque e esquiva de quem está `Stunned` ou `Dead`; `isAlive` do ADR-0003 vem daqui.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Relógio injetado (`GetServerTimeNow` no jogo).

**Control Manifest Rules (this layer)**:
- Required: atordoado e morto conferidos no servidor; cliente só aplica velocidade e bloqueio
- Forbidden: ler `Humanoid` do cliente para decidir estado
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md` e ADR-0007, scoped to this story:*

- [ ] **GIVEN** um jogador atingido por dois golpes no mesmo quadro com atordoamento 0,3 e 0,6, **WHEN** aplica, **THEN** `StunEndsAt` = agora + 0,6 (vale o mais longo, não soma).
- [ ] **GIVEN** um jogador que levou dano há 4,9 s, **WHEN** pergunta `inCombat`, **THEN** é verdadeiro; a 5,1 s, falso.
- [ ] **GIVEN** um jogador `Stunned`, **WHEN** manda `Combat.M1` ou `Combat.Dodge`, **THEN** o `RemoteGate` responde `Result("Denied")` e o handler não roda.

---

## Implementation Notes

- `CombatState.new({ clock, attrWriter })` com a interface do ADR-0007 (`get`, `isAlive`, `inCombat`, `applyStun`, `setEffect`) mais `noteDamage(target, attacker, now)`.
- Ligar `isAlive`/`isStunned` na regra de estado do `RemoteGate` (Rede história 002) no `Main.server`.

---

## Out of Scope

- Personagem história 004: o efeito no cliente.
- Habilidades: escudo, contra-ataque, congelar e lento usam `setEffect`, mas as regras são de lá.

---

## Files

src/server/Combat/CombatState.luau
src/server/Net/RemoteGate.luau
src/shared/NetSchema.luau
src/server/Main.server.luau
tests/unit/combat/CombatState.spec.luau

## QA Test Cases

*From `production/qa/qa-plan-sprint-001-2026-12-09.md` (/qa-plan, 2026-12-09):*

**Test file path**: `tests/unit/combat/CombatState.spec.luau`
**What to test**:
- Atordoamentos de 0,3 e 0,6 no mesmo quadro: `StunEndsAt` = agora + 0,6 (vale o mais longo, não soma).
- `inCombat`: verdadeiro a 4,9 s do último dano, falso a 5,1 s.
- `Stunned` mandando `Combat.M1` ou `Combat.Dodge`: `Result("Denied")`, e o handler não roda.

**Edge cases to cover**:
- Atordoamento menor chegando depois de um maior não encurta o maior.
- Exatamente 5,0 s segue a regra do GDD (anotar qual borda vale).

**Estimated test count**: ~6

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/CombatState.spec.luau` — must exist and pass

**Status**: [x] Criado (9 testes; 165 ok no harness local; Studio ainda não rodado)

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`
- Unlocks: `production/epics/combate/story-005-dano-e-critico.md`, `production/epics/personagem-e-controles/story-004-bloqueios-por-estado.md`, `production/epics/personagem-e-controles/story-005-esquiva.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing (testes de unidade; borda de 5,0 s anotada abaixo)
**Deviations**: ADVISORY — `isStunned` e `refusedWhenStunned` são extensões do RemoteGate/NetSchema que o ADR-0003 não nomeia (a regra vem do ADR-0007 §2); os motivos de Denied agora incluem `stunned`.
**Test Evidence**: tests/unit/combat/CombatState.spec.luau (9 testes); 165 ok no harness local; print do Studio ainda não enviado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Exatamente 5,0 s depois do dano já está fora de combate (`inCombat` usa `<`) (`src/server/Combat/CombatState.luau`) · aguardando revisão
- Quando o atordoamento acaba o estado volta a Free, no `step` do laço (`CombatState.step`) · aguardando revisão
- Quem está Dead não é atordoado; outro estado que não Stunned encerra o atordoamento (`CombatState.applyStun`/`setState`) · aguardando revisão
- Só Combat.M1, Combat.Ability e Combat.Dodge são recusados quando atordoado; ações de interface passam (`src/shared/NetSchema.luau`) · aguardando revisão
- Motivo do Denied atordoado = `stunned` (`src/server/Net/RemoteGate.luau`) · aguardando revisão
- Main guarda os modelos de todas as entidades num só `entityModels`, usado pelo espelho de vida e pelos atributos de estado (`src/server/Main.server.luau`) · aguardando revisão
