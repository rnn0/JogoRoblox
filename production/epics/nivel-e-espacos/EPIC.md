# Epic: Nível do personagem e espaços de poder

> **Layer**: Core
> **GDD**: design/gdd/nivel-e-espacos.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Nível do personagem e espaços de poder)
> **Status**: Ready
> **Stories**: 5 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O nível do personagem é a progressão "de conta": mostra o quanto o jogador já jogou, dá vida extra para aguentar áreas mais difíceis e libera os espaços de poder, que são a grande meta das primeiras horas. O primeiro grande momento é o **nível 10, em cerca de 3 horas**, quando o 2º espaço abre e o jogador pode usar dois poderes. No MVP o nível máximo é **20** (só existe a Área 1); o limite sobe com as próximas áreas. Equipar é simples: cada espaço guarda um poder do inventário, e não dá para pôr o mesmo poder em dois espaços.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-level-001 | Nível, XP e espaços mudados só pelo servidor | ADR-0002 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Curva de XP e subir de nível](story-001-curva-de-xp.md) | Logic | Ready | ADR-0002 |
| 002 | [Espaços de poder e equipar](story-002-espacos-e-equipar.md) | Logic | Ready | ADR-0002 |
| 003 | [Vida pelo nível e soco básico sem poder](story-003-vida-e-soco-basico.md) | Integration | Ready | ADR-0007 |
| 004 | [Trocar o poder ativo (1/2/3)](story-004-trocar-poder-ativo.md) | Logic | Ready | ADR-0003 |
| 005 | [Tempo até o 2º espaço com jogadores novos](story-005-tempo-ate-o-segundo-espaco.md) | Integration | Ready | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/nivel-e-espacos.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
