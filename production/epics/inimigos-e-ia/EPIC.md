# Epic: Inimigos e IA

> **Layer**: Core
> **GDD**: design/gdd/inimigos-e-ia.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Inimigos e IA)
> **Status**: Ready
> **Stories**: 8 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Inimigos vivem em **acampamentos** espalhados pelo mundo. Ficam parados ou andando perto do acampamento até um jogador chegar perto; então perseguem, se posicionam e atacam sempre com o **aviso** do Combate. Para a luta continuar legível com vários inimigos, só alguns podem atacar o mesmo jogador ao mesmo tempo (**fichas de ataque**). Se o jogador fugir para longe do acampamento, o inimigo desiste, volta e recupera a vida. Tudo roda no servidor. Os 3 tipos do MVP são **arquétipos de rua** com nomes próprios (provisórios), que cabem no mundo inspirado da Área 1 qualquer que seja ele; o visual final segue o mundo escolhido.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0001: Acerto e esquiva com latência (lag)](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o… | MEDIUM |
| [ADR-0005: Orçamento de desempenho do servidor](../../../docs/architecture/adr-0005-orcamento-do-servidor.md) | o servidor precisa manter 60 quadros por segundo com o servidor cheio | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-enemy-001 | Inimigos com física do servidor | ADR-0001, ADR-0005 ✅ |
| TR-enemy-002 | Dormir, pensar a cada 0,2 s, máx. 60 acordados | ADR-0005 ✅ |
| TR-enemy-003 | Busca de caminho limitada | ADR-0005 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Os 3 tipos de inimigo e a escala por área](story-001-tipos-e-escala.md) | Logic | Complete | ADR-0006 |
| 002 | [Agendador da IA, dormir e limite de 60 acordados](story-002-agendador-e-dormir.md) | Logic | Complete | ADR-0005 |
| 003 | [Fila de busca de caminho](story-003-fila-de-caminho.md) | Logic | Complete | ADR-0005 |
| 004 | [Máquina de estados, ameaça e volta ao acampamento](story-004-cerebro-e-ameaca.md) | Logic | Complete | ADR-0007 |
| 005 | [Fichas de ataque](story-005-fichas-de-ataque.md) | Logic | Complete | N/A |
| 006 | [Acampamentos, renascer e escala por jogadores](story-006-acampamentos-e-renascer.md) | Logic | Complete | ADR-0005 |
| 007 | [Inimigo de verdade no mundo](story-007-inimigo-no-mundo.md) | Integration | Ready | ADR-0001 |
| 008 | [Teste dos inimigos com jogadores](story-008-teste-dos-inimigos.md) | Visual/Feel | Ready | ADR-0005 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/inimigos-e-ia.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
