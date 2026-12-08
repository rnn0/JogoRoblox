# Story 004: Máquina de estados, ameaça e volta ao acampamento

> **Epic**: Inimigos e IA
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-???` — o registro não tem entrada para a máquina de estados e a escolha de alvo (regras 1–6, 8, fórmula 1).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate; ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: Estados do inimigo moram no `CombatState` (`Normal`, `Telegraphing`, `Stunned`, `Frozen`, `Slowed`, `Returning`, `Dead`); `Returning` = invencível no `Damage.apply`; a IA só decide no turno dado pelo `EnemyScheduler`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Cérebro puro: recebe um retrato (posição, jogadores, vida) e devolve ações (`moveTo`, `startAttack`, `return`); quem executa é a história 007.

**Control Manifest Rules (Feature Layer)**:
- Required: pensar só no turno; dano recebido pelo `Damage.apply`
- Forbidden: o Combate chamar a IA direto (só sinal e estado)
- Guardrail: Inimigos e IA 3,0 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md`, scoped to this story:*

- [ ] **GIVEN** A a 10 studs sem dano e B a 30 studs com 50 de dano, **WHEN** o inimigo escolhe alvo, **THEN** escolhe B.
- [ ] **GIVEN** alvo B com ameaça 70, **WHEN** A chega a 85, **THEN** não troca; **WHEN** A chega a 92, **THEN** troca.
- [ ] **GIVEN** um alvo a 85 studs do acampamento, **WHEN** a IA pensa, **THEN** o inimigo vai para Retornar, fica invencível e chega com vida cheia.
- [ ] **GIVEN** Capanga sem caminho até o alvo por 3 s, **WHEN** a IA pensa, **THEN** vai para Retornar; o Arremessador com visão continua atacando.

---

## Implementation Notes

- `EnemyBrain.think(snapshot, now) → actions` com os estados da tabela do GDD; `Threat.score(p)` (fórmula 1) e histerese de 30%.
- Alerta avisa o acampamento inteiro (todos entram em Alerta).
- Arremessador: fica entre 15 e 22 studs; recua se o jogador chega a menos de 10.
- Direção do golpe fixa no início do aviso; depois do golpe, 0,4 s em Recuperar.

---

## Out of Scope

- História 005: fichas de ataque (aqui só se pergunta `tokens:tryTake`).
- Épico Combate: o aviso e o golpe em si (`Telegraph`, `DefenderQueue`).

---

## Files

- `src/server/Enemy/EnemyBrain.luau`
- `src/server/Enemy/Threat.luau`
- `tests/unit/enemy/EnemyBrain.spec.luau`
- `tests/unit/enemy/Threat.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/EnemyBrain.spec.luau` e `tests/unit/enemy/Threat.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/inimigos-e-ia/story-001-tipos-e-escala.md`; `production/epics/inimigos-e-ia/story-003-fila-de-caminho.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`
