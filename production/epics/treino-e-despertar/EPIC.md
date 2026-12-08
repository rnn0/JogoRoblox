# Epic: Treino e Despertar

> **Layer**: Feature
> **GDD**: design/gdd/treino-e-despertar.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Treino e Despertar)
> **Status**: Ready
> **Stories**: 5 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

A Maestria é guardada **por tipo de poder** (`powerId`), não por cópia: se o jogador treinou a Broca Espiral Comum e depois tira uma Broca Espiral Lendária, a Lendária já vem com toda a maestria e o Despertar. Assim, a sorte nunca apaga o treino (Pilar 2). O poder ativo ganha XP de maestria junto com o XP de personagem. Todas as habilidades (M1, Q, E e R) vêm liberadas assim que o jogador consegue o poder (decisão do Renan, 2026-12-08); a maestria leva ao Despertar. No nível 10 de maestria aparece a **Prova do Despertar**: derrotar o chefe da área com esse poder ativo. Depois, pagando o custo, o poder desperta com uma transformação curta e exagerada, feita para clipe.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-train-001 | Maestria por powerId; Despertar no servidor | ADR-0002 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Maestria por poder](story-001-maestria-por-poder.md) | Logic | Ready | ADR-0002 |
| 002 | [Prova do Despertar](story-002-prova-do-despertar.md) | Logic | Ready | ADR-0007 |
| 003 | [Despertar no Mestre e o que ele muda](story-003-despertar-no-mestre.md) | Logic | Ready | ADR-0002 |
| 004 | [Transformação do Despertar](story-004-transformacao.md) | Visual/Feel | Ready | ADR-0007 |
| 005 | [Tempo até o 1º Despertar com jogadores](story-005-tempo-ate-o-despertar.md) | Integration | Ready | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/treino-e-despertar.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
