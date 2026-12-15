# Epic: Personagem e controles

> **Layer**: Foundation
> **GDD**: design/gdd/personagem-e-controles.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Personagem e controles)
> **Status**: Ready
> **Stories**: 6 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O jogador usa o **próprio avatar do Roblox** como lutador (o art bible pede um lutador simples, e o poder é que tem corpo e cor). Ele anda com WASD, mira com o mouse e luta com clique, Q, E, R e Shift. A câmera segue o personagem em terceira pessoa, e a mira é sempre o ponto do mundo sob o mouse, não a direção em que o personagem olha. Cada entrada vira uma intenção enviada ao servidor (Rede e validação), com a animação já mostrada na hora no cliente. Celular fica para o Vertical Slice (sistema Controles de celular); este documento cobre teclado e mouse.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0001: Acerto e esquiva com latência (lag)](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o… | MEDIUM |
| [ADR-0004: Quem manda no movimento do personagem](../../../docs/architecture/adr-0004-autoridade-do-movimento.md) | no MVP o jogador continua movendo o próprio personagem (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-char-001 | Esquiva justa com ping | ADR-0001 ✅ |
| TR-char-002 | Esquiva/avanço no cliente com folga do servidor | ADR-0004 ✅ |
| TR-char-003 | Estados do jogador (Atordoado 30%, Morto, Menu, Preparando) valem no servidor | ADR-0003 (`isAlive`), ADR-0004 (Knockback), ADR-0007 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Mira pelo mouse e valores dos controles](story-001-mira-e-valores.md) | Logic | Complete | ADR-0003 |
| 002 | [Combo M1 e fila de entrada](story-002-combo-e-fila.md) | Logic | Ready | ADR-0001 |
| 003 | [Personagem, câmera e renascer](story-003-personagem-camera-e-renascer.md) | Integration | Ready | ADR-0007 |
| 004 | [Atordoado, menu e preparando no cliente](story-004-bloqueios-por-estado.md) | Logic | In Review | ADR-0007 |
| 005 | [Esquiva com folga do servidor](story-005-esquiva.md) | Integration | In Review | ADR-0004 |
| 006 | [Sentir os controles no Studio](story-006-sentir-os-controles.md) | Visual/Feel | Ready | ADR-0004 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/personagem-e-controles.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
