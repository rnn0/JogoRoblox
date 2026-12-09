# Sprint 1 — 2026-12-09 a 2026-12-22

> **Review**: PR-SPRINT pulado — modo lean
> **Milestone**: nenhum definido — plano feito só com o backlog de histórias
> **QA plan**: run `/qa-plan sprint` before implementation begins (Renan, 2026-12-09)
> **Riscos**: sem registro de riscos — riscos avaliados só pelo conteúdo do sprint

## Sprint Goal

Deixar a base do código pronta e testada no Studio. Isso inclui o catálogo de poderes, o esquema da rede, os dados do jogador e as primeiras peças do combate (relógio comum, vida e estados), na ordem que destrava a fatia rede → luta → inimigo → roleta do sprint 2.

## Goal Prerequisites

| Necessário para mostrar a meta | Status |
|-------------------------|--------|
| Lugar de teste (`test.project.json` + TestKit + runner) | existe (5 ok no Studio, 2026-12-09) |
| Projeto Rojo do jogo (`default.project.json`, `Main.server`/`Main.client`) | existe |

A meta é de lógica e testes: o que se mostra é o Output do lugar de teste com todos os testes passando. Ela não precisa do mapa (`place/Despertar.rbxl`), que fica com `area-1-e-mundo` story-002.

## Capacity

- Total: 10 dias de trabalho (2 semanas)
- Reserva (20%): 2 dias para o que aparecer (erros no Studio, ajustes)
- Disponível: 8 dias
- Tamanhos: S = 0,5 dia, M = 1 dia, L = 2,5 dias. A velocidade real ainda não é conhecida: este sprint serve para medi-la (risco aceito no gate de 2026-12-09).

## Tasks

### Must Have (Critical Path)

| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|----|------|-------------|-----------|-------------|-------------------|
| catalog-001 | [Projeto Rojo e catálogo do MVP carregando com validação](../epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md) | Claude (código) + Renan (Studio) | 1 | — | ACs da história; testes passam no Studio |
| catalog-002 | [Fórmula de dano de uma habilidade](../epics/catalogo-de-poderes/story-002-formula-de-dano.md) | Claude + Renan | 0,5 | catalog-001 | ACs da história; testes passam |
| net-001 | [NetSchema, remotes por ação e validadores de formato](../epics/rede-e-validacao/story-001-esquema-e-validadores.md) | Claude + Renan | 1 | catalog-001 | ACs da história; testes passam |
| data-001 | [PlayerData cria, carrega e valida o registro](../epics/dados-do-jogador/story-001-criar-carregar-e-validar.md) | Claude + Renan | 1 | catalog-001 | ACs da história; testes passam |
| net-002 | [Limite de frequência, recargas e checagem de estado](../epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md) | Claude + Renan | 1 | net-001, data-001 | ACs da história; testes passam |
| combat-001 | [Relógio comum e compensação de lag](../epics/combate/story-001-relogio-e-compensacao.md) | Claude + Renan | 1 | net-001 | ACs da história; testes passam |
| combat-003 | [Vida, regeneração e espelho para a tela](../epics/combate/story-003-vida-e-regeneracao.md) | Claude + Renan | 1 | catalog-001 | ACs da história; testes passam |
| combat-004 | [Estados de combate no servidor](../epics/combate/story-004-estados-de-combate.md) | Claude + Renan | 0,5 | net-002 | ACs da história; testes passam |

Must Have: 7 dias.

### Should Have

| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|----|------|-------------|-----------|-------------|-------------------|
| combat-005 | [Aplicar dano (Damage.apply) e crítico](../epics/combate/story-005-dano-e-critico.md) | Claude + Renan | 1 | combat-003, combat-004, catalog-002 | ACs da história; testes passam |

### Nice to Have

| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|----|------|-------------|-----------|-------------|-------------------|
| net-003 | [Suspeita, queda no tempo e kick](../epics/rede-e-validacao/story-003-suspeita-e-kick.md) | Claude + Renan | 0,5 | net-001 | ACs da história; testes passam |

## Carryover from Previous Sprint

| Task | Reason | New Estimate |
|------|--------|-------------|
| — | Primeiro sprint | — |

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| Velocidade real desconhecida (111 histórias no MVP) | Alta | Alta | Medir neste sprint; replanejar o MVP depois do sprint 2 com a velocidade real |
| Testes só rodam no Studio (não no GitHub) | Média | Média | Renan roda o lugar de teste ao fim de cada história; o Output vira evidência |
| Ida e volta Claude ↔ Studio do Renan atrasa cada história | Média | Média | Juntar várias histórias por rodada de teste quando forem só lógica |
| ProfileStore/DataStore real não testado (data-001 usa loja falsa) | Baixa | Média | O teste real fica em data-004, no próximo sprint |

## Dependencies on External Factors

- Renan precisa de tempo com o Roblox Studio no PC para rodar o lugar de teste ao fim de cada história.

## Definition of Done for this Sprint

- [ ] All Must Have tasks completed
- [ ] All tasks pass acceptance criteria
- [ ] QA plan exists (`production/qa/qa-plan-sprint-001-[date].md`, from `/qa-plan sprint`)
- [ ] All Logic/Integration stories have passing unit/integration tests
- [ ] Smoke check passed (`/smoke-check sprint`)
- [ ] QA sign-off report: APPROVED or APPROVED WITH CONDITIONS (`/team-qa sprint`)
- [ ] No S1 or S2 bugs in delivered features
- [ ] Design documents updated for any deviations
- [ ] Code reviewed and merged
