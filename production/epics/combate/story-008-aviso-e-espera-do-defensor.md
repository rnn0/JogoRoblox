# Story 008: Aviso de inimigo com ritmo e espera do defensor

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 3); ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 6)
**ADR Decision Summary**: O aviso vai por atributos do inimigo com progresso e ritmo (`TelegraphShape`, `TelegraphCFrame`, `TelegraphSize`, `TelegraphProgress`, `TelegraphAt`, `TelegraphRate` e por último `TelegraphEndsAt`, `-1` se pausado). No fim (`T`) o servidor agenda cada jogador para `T + grace` numa fila única; invencível se a esquiva aceita cobre `T` (`dodgeCovers`), perfeita se começou até 0,15 s antes. Mudar o ritmo (Congelar, Lento) reagenda a decisão; uma decisão já na espera do defensor não muda.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Atributos chegam em ordem: `TelegraphEndsAt` é sempre o último escrito. Atributo pode não aceitar infinito, por isso `-1`.

**Control Manifest Rules (this layer)**:
- Required: aviso por atributos com ritmo via `Telegraph.start/setRate`; mudar o ritmo reagenda; decisão em `T + grace` numa fila única
- Forbidden: aviso por `Fx`/`UnreliableRemoteEvent`; pausar apagando e recriando o aviso; `task.delay` por golpe
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md` e ADR-0007 (Validation Criteria), scoped to this story:*

- [ ] **GIVEN** um golpe inimigo que acertaria o jogador, **WHEN** a esquiva começa 0,10 s antes do fim do aviso, **THEN** não há dano, sai `PerfectDodge` e a recarga da esquiva volta a 0.
- [ ] **GIVEN** o mesmo caso com a esquiva 0,30 s antes, **THEN** não há dano e não é perfeita; **GIVEN** um golpe que não ia acertar, **THEN** a esquiva também não é perfeita.
- [ ] **GIVEN** um aviso a 50% que é congelado por 2 s, **WHEN** descongela, **THEN** continua de 50% e a decisão do golpe é reagendada para o novo fim.

---

## Implementation Notes

- `Telegraph.start(enemy, spec, now)`, `Telegraph.setRate(enemy, rate, now)`, `Telegraph.progressAt(state, t)` (pura).
- `DefenderQueue.new(deps)`: agenda `(enemyId, strikeId, playerId, decideAt)`; `cancel(strikeId)` para reagendar; `step(now)` decide posição + esquiva e chama `Damage.apply`.
- A recarga devolvida na perfeita mexe no `Cooldowns` da Rede (história 002).

---

## Out of Scope

- História 010: o desenho do aviso no cliente.
- Épico Inimigos: quando o inimigo decide atacar.
- Épico Habilidades: Congelar e Lento (aqui só `setRate`).

---

## Files

src/server/Combat/Telegraph.luau
src/server/Combat/DefenderQueue.luau
tests/unit/combat/Telegraph.spec.luau
tests/unit/combat/DefenderQueue.spec.luau

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/combat/Telegraph.spec.luau` e `tests/unit/combat/DefenderQueue.spec.luau` — must exist and pass

**Status**: [x] Criado (22 testes; 259 ok no harness local)

---

## Dependencies

- Depends on: `production/epics/combate/story-001-relogio-e-compensacao.md`; `production/epics/combate/story-005-dano-e-critico.md`
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`, `production/epics/combate/story-010-aviso-na-tela-e-teste.md`, `production/epics/personagem-e-controles/story-005-esquiva.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing (testes de unidade)
**Deviations**: ADVISORY — `Telegraph` e `DefenderQueue` ainda não estão criados no `Main.server`: faltam o inimigo no mundo (quem decide atacar, as vítimas, o gravador de atributos) e a esquiva do personagem (hora da esquiva aceita e recarga). A ligação vem com inimigos-e-ia 007 e personagem 005. A recarga da esquiva voltando a 0 na perfeita é o gancho `perfectDodge`, que quem liga faz com o `Cooldowns`.
**Test Evidence**: tests/unit/combat/Telegraph.spec.luau (10) e tests/unit/combat/DefenderQueue.spec.luau (13); 259 ok no harness local; Studio ainda não rodado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- A posição do jogador é conferida antes da esquiva: quem saiu da área não leva dano e não conta como perfeita (`DefenderQueue.decide`) · mantida 2026-12-15
- A posição é conferida no momento da decisão (T + espera), e o tempo do golpe usado na esquiva é o fim do aviso T (`DefenderQueue.decide`) · mantida 2026-12-15
- Vários golpes vencidos no mesmo passo saem na ordem do tempo, e em empate na ordem de chegada (`DefenderQueue.step`) · mantida 2026-12-15
- Reiniciar um aviso (`start` de novo) troca o anterior; `stop` limpa os atributos com `TelegraphEndsAt` -1; duração zero, negativa ou NaN não inicia nada (`Telegraph`) · mantida 2026-12-15
- Fator de ritmo NaN, negativo ou infinito é ignorado; aviso já terminado não muda (`Telegraph.setRate`) · mantida 2026-12-15
- Quem calcula a espera de cada jogador (`grace`) é injetado; o jogo usa `LagComp.defenderGrace` com o RTT dele (`DefenderQueue.Deps`) · mantida 2026-12-15
