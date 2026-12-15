# Story 001: Os 3 tipos de inimigo e a escala por área

> **Epic**: Inimigos e IA
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/inimigos-e-ia.md`
**Requirement**: `TR-enemy-???` — o registro não tem entrada para os dados dos tipos (tabela de tipos, fórmula 3).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes
**ADR Decision Summary**: Valores de jogo moram em `src/shared/Config/` (ou `src/server/` se forem segredo) e são testados sem o Roblox rodando.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Só dados e uma função pura.

**Control Manifest Rules (Feature Layer, onde o manifesto põe Inimigos e IA)**:
- Required: valores em dados; spec em `tests/unit/`
- Forbidden: números de jogo no código
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/inimigos-e-ia.md`, scoped to this story:*

- [ ] **GIVEN** Capanga na Área 2 (`areaScale` 1,6), **WHEN** nasce, **THEN** tem 192 de vida e dá 19 de dano.
- [ ] **GIVEN** os 3 tipos da Área 1, **WHEN** o teste de dados roda, **THEN** nenhum golpe passa de 15% da vida do jogador no nível esperado da zona (Capanga 12% no nível 1; Brutamontes 11,5% no nível 8).

---

## Implementation Notes

- `EnemyTypes` em `src/shared/Config/EnemyTypes.luau` com a tabela do GDD (vida, velocidade, ataque com forma/aviso/dano/recarga, reação, `rewardTable`, `preferredRange`).
- `EnemyStats.scaled(type, areaScale) → {hp, damage}` com `round` (fórmula 3).
- `EnemyConfig` com `aggroRange` 40, `leashRange` 80, `attackTokens` 2, `enemyRespawn` 15, `campMaxExtra` 3, `simRange` 120, `proximityWeight` 2, `retargetInterval` 2, `retargetFactor` 1,3, `recoverTime` 0,4.

---

## Out of Scope

- Épico Economia: o conteúdo de cada `rewardTable`.

---

## Files

src/shared/Config/EnemyTypes.luau
src/shared/Config/Enemy.luau
src/shared/Enemy/EnemyStats.luau
tests/unit/enemy/EnemyStats.spec.luau

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/enemy/EnemyStats.spec.luau` — must exist and pass

**Status**: [x] Criado (8 testes; 267 ok no harness local)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/inimigos-e-ia/story-004-cerebro-e-ameaca.md`, `production/epics/inimigos-e-ia/story-007-inimigo-no-mundo.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 2/2 passing (testes de unidade)
**Deviations**: None.
**Test Evidence**: tests/unit/enemy/EnemyStats.spec.luau (8 testes); 267 ok no harness local; Studio ainda não rodado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- O "cone de 90°, 6 studs" do Capanga virou uma caixa de 8 de largura × 6 de altura × 6 de comprimento, centro a 3 studs à frente, porque as formas de acerto do jogo são caixa, esfera e linha (`src/shared/Config/EnemyTypes.luau`) · aguardando revisão
- Brutamontes usa esfera de raio 8 em volta dele; Arremessador, linha de 3 × 25 (`EnemyTypes`) · aguardando revisão
- Escala inválida (NaN, 0 ou negativa) conta como 1 (`EnemyStats.scaled`) · aguardando revisão
- Entram também em `Config/Enemy`: `respawnClearRange` 15, `thinkInterval` 0,2, `returnAfterNoTarget` 5 e `idleRange` 10, que o GDD cita no texto mas não lista nos knobs · aguardando revisão
- Capanga e Arremessador reagem "leve" e Brutamontes "pesado" (atordoa o jogador); `rewardTable` = id do tipo até a Economia definir as tabelas (`EnemyTypes`) · aguardando revisão
