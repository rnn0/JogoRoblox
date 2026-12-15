# Story 007: Golpe do jogador do pedido ao dano

> **Epic**: Combate
> **Status**: In Review
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2); ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: `Combat.M1(aimDir, origin, pressTime)` passa no `RemoteGate`; a origem vale se estiver a até 6 studs da posição do servidor; `hitTime = acceptedTime + windup`; se já passou, confere na hora com os inimigos rebobinados até `viewTime`; se não, agenda na fila única e usa posições atuais. Cada alvo → `Damage.apply`; o cancelamento do aviso inimigo é lido em `hitTime`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Conferir no Studio com o painel do protótipo de lag (mesma ideia) que o número mostrado bate com a vida do inimigo.

**Control Manifest Rules (this layer)**:
- Required: o servidor decide todo acerto e dano; o cliente manda só intenções; fila única conferida a cada `Heartbeat`
- Forbidden: o cliente dizer quem acertou; `task.delay` por golpe
- Guardrail: Combate 1,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** Guardião de Punho Insano não desperto, **WHEN** o Soco Distante (base 30) acerta sem crítico, **THEN** o número mostrado é 38 e a vida do inimigo cai 38.
- [ ] **GIVEN** um inimigo avisando a 40% e um M1 leve acerta, **WHEN** processa, **THEN** o ataque inimigo é cancelado; **GIVEN** a 60%, **THEN** o ataque sai mesmo assim.
- [ ] **GIVEN** o 4º golpe do combo (`pesado`), **WHEN** acerta, **THEN** o inimigo fica atordoado 0,6 s e é empurrado para trás e para cima; os golpes 1–3 atordoam 0,3 s.

---

## Implementation Notes

- `PlayerStrike.new(deps)` junta `LagComp`, `HitQuery`, `Damage`, `Catalog`, `Telegraph` e a fila agendada (`StrikeQueue`, uma só, no laço).
- Reação: `CombatState:applyStun` + empurrão no inimigo (servidor é dono da física dele).
- Depois do `Damage.apply`: `Fx` com quantia, crítico e morte para jogadores a até `fxRadius`.

---

## Out of Scope

- Épico Habilidades: Q/E/R e o contra-ataque (usam este mesmo caminho).
- Épico Efeitos: número de dano e impacto bonitos.

---

## Files

- `src/server/Combat/PlayerStrike.luau`
- `src/server/Combat/StrikeQueue.luau`
- `src/server/Combat/M1Combo.luau`
- `src/server/Combat/StrikeMoves.luau`
- `src/server/Enemy/EnemyHandle.luau`
- `src/server/Enemy/EnemyWorld.luau`
- `src/server/Enemy/EnemyBodies.luau`
- `src/server/Main.server.luau`
- `src/shared/Config/Combat.luau`
- `src/shared/Config/Enemy.luau`
- `tests/unit/combat/PlayerStrike.spec.luau`
- `tests/unit/combat/StrikeQueue.spec.luau`
- `tests/unit/combat/M1Combo.spec.luau`
- `tests/unit/combat/StrikeMoves.spec.luau`
- `tests/unit/enemy/EnemyHandle.spec.luau`
- `tests/unit/enemy/EnemyWorld.spec.luau`
- `production/qa/evidence/combate-story-007-evidence.md`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/combat/PlayerStrike.spec.luau` passando + playtest no Studio em `production/qa/evidence/combate-story-007-evidence.md`

**Status**: [x] Criado (448 testes ok no harness local; mutações checadas; falta o teste no Studio)

---

## Dependencies

- Depends on: `production/epics/combate/story-001-relogio-e-compensacao.md`; `production/epics/combate/story-002-historico-e-formas.md`; `production/epics/combate/story-005-dano-e-critico.md`; `production/epics/combate/story-008-aviso-e-espera-do-defensor.md` (progresso do aviso); `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`
- Unlocks: `production/epics/personagem-e-controles/story-006-sentir-os-controles.md`, `production/epics/rede-e-validacao/story-005-teste-com-ping-alto.md`

## Completion Notes
**Completed**: aguardando o teste no Studio (production/qa/evidence/combate-story-007-evidence.md)
**Criteria**: 3/3 por testes unitários (38 do Soco Distante: StrikeMoves + CatalogMath; cancelamento a 40%/60%: EnemyHandle.onHit; atordoamento e empurrão: Damage.apply + EnemyHandle.onHit)
**Deviations**: o Soco Distante (habilidade) ainda não tem handler (Habilidades); o mesmo `PlayerStrike` serve, com `windup` > 0. `Cooldowns` agora está ligado só no M1.
**Test Evidence**: tests/unit/combat/PlayerStrike.spec.luau, StrikeQueue.spec, StrikeMoves.spec, M1Combo.spec, EnemyHandle.spec (onHit)
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- O poder ativo é o slot 1 do equipamento até a troca de poder (personagem 004) · aguardando revisão
- No Studio, quem não tem poder luta com o primeiro poder do catálogo, comum e sem despertar (não existe roleta ainda) · aguardando revisão
- Clique dentro do intervalo de 0,3 s é descartado em silêncio (sem Denied) · aguardando revisão
- Golpe pesado sempre cancela o aviso do inimigo; o leve só abaixo de 50% (`lightCancelBelow`); exatamente 50% não está definido · aguardando revisão
- Empurrão: leve 6 studs/s para trás, pesado 90 para trás e 40 para cima, na direção da mira (só horizontal), em Config/Enemy · aguardando revisão
- `awakenMult` 1,5 em Config/Combat; o aumento de 20% das áreas do despertar não é aplicado ainda · aguardando revisão
- No máximo 3 golpes de preparo esperando por jogador (`maxPendingStrikes`) · aguardando revisão
- O atacante que morre antes do fim do preparo perde o golpe; ser atordoado não cancela · aguardando revisão
