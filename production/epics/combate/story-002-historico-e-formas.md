# Story 002: Histórico de posições, formas de acerto e linha de visão

> **Epic**: Combate
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-001`, `TR-combat-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Acerto e esquiva com latência (seção 2)
**ADR Decision Summary**: O servidor grava a posição de cada inimigo a 20 Hz num buffer de 1 s (`PositionHistory`); a área do golpe (caixa, esfera, linha) é testada em Luau puro (`HitShapes`) contra a caixa orientada do alvo, na posição rebobinada **ou** na atual, com `hitTolerance` 1 stud; um raio da origem ao alvo contra o grupo `Map` precisa estar livre.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Protótipo em `prototypes/teste-lag-spike/shared/HitShapes.luau` e `server/PositionHistory.luau` (copiar e revisar). O raio de linha de visão usa `workspace:Raycast` com filtro do grupo `Map`; injetado para o spec.

**Control Manifest Rules (this layer)**:
- Required: `HitShapes` nas duas posições com `hitTolerance`; histórico num laço só a 20 Hz para todos os inimigos
- Forbidden: `GetPartBoundsInBox` para alvo rebobinado
- Guardrail: histórico ≈ 50 KB (20 amostras × ~40 inimigos)

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md`, scoped to this story:*

- [ ] **GIVEN** um golpe de 1 acerto e 3 inimigos na área, **WHEN** o golpe sai, **THEN** a consulta devolve os 3, cada um uma vez.
- [ ] **GIVEN** um inimigo atrás de uma parede do grupo `Map`, **WHEN** está dentro da área, **THEN** não é atingido.
- [ ] **GIVEN** um inimigo que saiu da área entre a posição rebobinada e a atual, **WHEN** a área pega só a rebobinada, **THEN** ele é atingido (regra das duas posições).

---

## Implementation Notes

- `PositionHistory:sampleAt(t)` interpola; fora do buffer usa a ponta mais próxima.
- `HitQuery.new({ history, shapes, lineOfSight, cfg }):query(area, origin, viewTime, candidates) → {EntityId}` sem repetidos.
- A gravação a 20 Hz é um passo do laço de jogo dentro de `PerfMonitor:measure("combat")`.

---

## Out of Scope

- História 007: o que acontece depois do acerto.
- Épico Inimigos: `SetNetworkOwner(nil)` nos inimigos ao nascer.

---

## Files

src/shared/HitShapes.luau
src/shared/Config/LagComp.luau
src/server/Combat/PositionHistory.luau
src/server/Combat/HitQuery.luau
tests/unit/shared/HitShapes.spec.luau
tests/unit/combat/PositionHistory.spec.luau
tests/unit/combat/HitQuery.spec.luau

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: os três specs acima — must exist and pass

**Status**: [x] Criado (3 arquivos de teste; 223 ok no harness local)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (formas de área do Catálogo)
- Unlocks: `production/epics/combate/story-007-golpe-do-jogador.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 passing (testes de unidade)
**Deviations**: ADVISORY — o laço de gravação a 20 Hz (`PositionHistory:record` para todos os inimigos, dentro do `PerfMonitor`) e a criação dos históricos ficam para a história de inimigos no mundo (inimigos-e-ia 007); aqui só o buffer e a consulta. `HitShapes` e `HitQuery` ainda não estão ligados ao `Main.server` (a história combate/007 liga).
**Test Evidence**: tests/unit/shared/HitShapes.spec.luau, tests/unit/combat/PositionHistory.spec.luau, tests/unit/combat/HitQuery.spec.luau; 223 ok no harness local (com CFrame/Vector3 simulados); Studio ainda não rodado
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Faixa `linha` tem altura fixa `lineHeight = 6` studs em `Config/LagComp`, porque o Catálogo só dá largura e comprimento (`src/shared/Config/LagComp.luau`) · mantida 2026-12-15
- `caixa`: o centro fica `offset` à frente da origem; `esfera`: raio em volta da origem, qualquer mira; `linha`: começa na origem (`HitShapes.overlaps`) · mantida 2026-12-15
- A mira ignora a altura; mira zero olha para -Z (`HitShapes.forwardBox`) · mantida 2026-12-15
- A linha de visão é conferida da origem até o centro do alvo, na posição que tocou a área (`HitQuery.query`) · mantida 2026-12-15
- Alvo sem posição nenhuma é pulado em silêncio; resultado na ordem dos candidatos, sem repetidos (`HitQuery.query`) · mantida 2026-12-15
