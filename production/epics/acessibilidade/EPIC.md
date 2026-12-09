# Epic: Acessibilidade (nível Completo)

> **Layer**: Presentation
> **GDD**: design/accessibility-requirements.md (não há GDD de sistema: o documento de acessibilidade é a fonte)
> **Architecture Module**: cliente (`src/client/Hud/`, `src/client/Input/`, `src/client/Fx/`) + `settings` no save
> **Status**: Ready
> **Stories**: 8 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O Renan escolheu o nível **Completo (Comprehensive)** em 2026-12-09. Este épico junta os recursos desse nível que os outros épicos não cobrem: trocar teclas, modo daltônico, texto maior e pouco movimento, ajudas de dificuldade por jogador, alternativas a segurar e a clicar rápido, seta de ameaça e legendas de sons, narração dos menus e áudio mono, e mover elementos do HUD. Tudo é por jogador, guardado no campo `settings` do save, e nada muda a luta de outra pessoa.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | opções no `settings` do save, mudadas só pelo `PlayerData` | MEDIUM |
| [ADR-0003: Remotes e validação](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `Settings.Set` é um pedido validado | MEDIUM |
| [ADR-0001: Acerto e esquiva com latência](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | a espera do defensor é por jogador: base da ajuda "Aviso mais longo" | MEDIUM |
| [ADR-0007: Vida, dano, estados e abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | todo dano passa por `Damage.apply`: base da ajuda "Menos dano recebido" | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-hud-003 | Opções de acessibilidade salvas | ADR-0002 ✅ |
| TR-a11y-??? | Recursos do nível Completo (sem entrada no registro ainda) | ⚠️ sem entrada: acrescentar no próximo `/architecture-review` |

**Untraced / parciais**: os recursos do documento de acessibilidade não estão no `tr-registry.yaml`.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Trocar teclas](story-001-trocar-teclas.md) | Logic | Ready | ADR-0002 |
| 002 | [Modo daltônico e sinal da fúria](story-002-modo-daltonico.md) | UI | Ready | ADR-0002 |
| 003 | [Texto maior, fundo opaco e pouco movimento](story-003-texto-e-pouco-movimento.md) | Logic | Ready | ADR-0002 |
| 004 | [Ajudas de dificuldade por jogador](story-004-ajudas-de-dificuldade.md) | Logic | Ready | ADR-0001 |
| 005 | [Tocar em vez de segurar e mira automática](story-005-tocar-e-mirar.md) | Logic | Ready | ADR-0003 |
| 006 | [Seta de ameaça e legendas de sons](story-006-seta-e-legendas.md) | UI | Ready | ADR-0001 |
| 007 | [Narração dos menus e áudio mono](story-007-narracao-e-mono.md) | Integration | Ready | ADR-0003 |
| 008 | [Mover o HUD e teste de acessibilidade](story-008-mover-hud-e-teste.md) | UI | Ready | ADR-0002 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every row of design/accessibility-requirements.md marked for the MVP is Done or moved to Known Intentional Limitations with Renan's ok
- Logic and Integration stories have passing tests in `tests/unit/` (ADR-0006, TestKit)
- UI stories have retained screenshots in `production/qa/evidence/`
