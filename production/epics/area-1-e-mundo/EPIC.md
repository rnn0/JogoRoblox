# Epic: Área 1 e mundo

> **Layer**: Foundation
> **GDD**: design/gdd/area-1-e-mundo.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Área 1 e mundo)
> **Status**: Ready
> **Stories**: 6 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O jogador nasce na **Praça do Coreto**, onde estão o Mercador, o Mestre e os NPCs de missão, e onde nenhum inimigo entra. Saindo da praça, o mapa abre em três bairros, cada um um degrau de dificuldade: o **Calçadão** (Capangas, níveis 1–5), o **Porto Velho** (Capangas e Arremessadores, 4–10) e o **Morro do Farol** (com Brutamontes, 8–20). No alto do penhasco fica a **Mansão Vesper**, arena do chefe. O mapa é compacto (cerca de 600 × 600 studs), então dá para atravessar a pé em menos de 40 s e o MVP não precisa de corrida. Fragmentos de Poder aparecem em 12 pontos espalhados pelos bairros. O clima é o do art bible: fim de tarde quente na praça e luz mais neutra onde há luta.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0004: Quem manda no movimento do personagem](../../../docs/architecture/adr-0004-autoridade-do-movimento.md) | no MVP o jogador continua movendo o próprio personagem (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a… | MEDIUM |
| [ADR-0005: Orçamento de desempenho do servidor](../../../docs/architecture/adr-0005-orcamento-do-servidor.md) | o servidor precisa manter 60 quadros por segundo com o servidor cheio | MEDIUM |
| [ADR-0006: Organização do código e testes](../../../docs/architecture/adr-0006-organizacao-do-codigo-e-testes.md) | um projeto Rojo na raiz com quatro pastas de código (`src/server`, `src/client`, `src/shared`, `src/packages`), um único script de entrada em cada lado que monta os… | LOW |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-world-001 | 16 jogadores, inimigos ativos limitados | ADR-0005 ✅ |
| TR-world-002 | Mapa no Studio, separado do código | ADR-0006 ✅ |
| TR-world-003 | Quem cai no mar volta à orla em 2 s | ADR-0004 (sem água funda; `killY`), ADR-0007 ✅ |
| TR-world-004 | Streaming desligado no MVP, ligado no VS | ADR-0001 (regra do `StreamingTargetRadius`) ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Dados do mapa e regras de distância](story-001-dados-do-mapa.md) | Logic | Ready | ADR-0006 |
| 002 | [Mapa da Baía Serena no Studio](story-002-mapa-no-studio.md) | Visual/Feel | Ready | ADR-0006 |
| 003 | [Praça segura](story-003-praca-segura.md) | Logic | Ready | ADR-0007 |
| 004 | [Resgate do mar](story-004-resgate-do-mar.md) | Logic | Ready | ADR-0007 |
| 005 | [Lotação do servidor e streaming](story-005-lotacao-e-streaming.md) | Config/Data | Ready | ADR-0005 |
| 006 | [Teste com jogadores novos](story-006-teste-com-jogadores-novos.md) | Visual/Feel | Ready | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/area-1-e-mundo.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
