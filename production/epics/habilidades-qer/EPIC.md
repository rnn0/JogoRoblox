# Epic: Habilidades Q/E/R

> **Layer**: Core
> **GDD**: design/gdd/habilidades-qer.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Habilidades Q/E/R)
> **Status**: Ready
> **Stories**: 8 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Cada poder tem um **M1** (combo de 4 golpes) e **3 habilidades** em Q, E e R. Uma habilidade é aceita pelo servidor (Rede e validação), entra em **preparação** (`windup`, com a área de acerto já visível na cor do estilo), sai, e entra em **recarga**. Os tipos são: **golpe** (área na frente ou em volta), **projétil** (viaja pela linha de mira), **avanço** (move o personagem e acerta no caminho), **área no alvo** (no ponto do mouse), **defesa** (contra-ataque ou escudo) e **controle** (Tempo Parado: congela em volta). M1, Q, E e R ficam liberados assim que o jogador consegue o poder (decisão do Renan, 2026-12-08), e o Despertar as melhora (Treino e Despertar, regras 4 e 7). Os números moram no Catálogo; este documento é a fonte deles e das regras de cada tipo.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0001: Acerto e esquiva com latência (lag)](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o… | MEDIUM |
| [ADR-0004: Quem manda no movimento do personagem](../../../docs/architecture/adr-0004-autoridade-do-movimento.md) | no MVP o jogador continua movendo o próprio personagem (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a… | MEDIUM |
| [ADR-0005: Orçamento de desempenho do servidor](../../../docs/architecture/adr-0005-orcamento-do-servidor.md) | o servidor precisa manter 60 quadros por segundo com o servidor cheio | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-abil-001 | Projéteis simulados no servidor | ADR-0001, ADR-0005 ✅ |
| TR-abil-002 | Avanços acertam no caminho e dão folga | ADR-0004 ✅ |
| TR-abil-003 | Congelado/Lento pausam ou desaceleram o aviso do inimigo | ADR-0001 (aviso com `TelegraphEndsAt` fixo), ADR-0007 ✅ |
| TR-abil-004 | Escudo reduz dano; contra-ataque usa o tempo da esquiva | ADR-0001 (contra-ataque), ADR-0007 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Ciclo de uma habilidade (preparar, sair, recarregar)](story-001-ciclo-da-habilidade.md) | Logic | In Review | ADR-0003 |
| 002 | [Números dos 4 poderes e orçamento de dano](story-002-numeros-dos-4-poderes.md) | Logic | Ready | ADR-0006 |
| 003 | [Golpes, golpes de muitos acertos e área no alvo](story-003-golpes-e-area-no-alvo.md) | Logic | In Review | ADR-0001 |
| 004 | [Projéteis simulados no servidor](story-004-projeteis.md) | Logic | In Review | ADR-0001 |
| 005 | [Avanços (Investida e Perfuração Total)](story-005-avancos.md) | Integration | In Review | ADR-0004 |
| 006 | [Tempo Parado e Lento](story-006-tempo-parado-e-lento.md) | Logic | In Review | ADR-0007 |
| 007 | [Escudo Giratório e Contra-ataque](story-007-escudo-e-contra-ataque.md) | Integration | In Review | ADR-0007 |
| 008 | [Áreas visíveis e teste dos 4 poderes](story-008-areas-visiveis-e-teste.md) | Visual/Feel | Ready | ADR-0003 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/habilidades-qer.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
