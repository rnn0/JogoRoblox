# Epic: Combate

> **Layer**: Core
> **GDD**: design/gdd/combate.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Combate)
> **Status**: Ready
> **Stories**: 10 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Todo golpe (M1 ou habilidade) cria uma **área de acerto** no servidor, com forma e tamanho do Catálogo, na direção da mira. Cada inimigo dentro dela leva dano (fórmula do Catálogo), uma **reação** (atordoamento curto ou empurrão) e um efeito visual. Inimigos atacam com **aviso**: uma área vermelha com hachura que enche como um cronômetro, e o golpe só sai quando ela enche. Quem esquiva durante o aviso não leva dano; quem esquiva no **último instante** faz uma **esquiva perfeita**, um dos "momentos clipáveis" do jogo. Todo jogador tem uma **chance base de acerto crítico** (5%, dano ×1,5; decisão do Renan, 2026-12-08), igual para todos e sem depender de raridade, para dar um pico de emoção sem tirar o peso da habilidade (Pilar 3). No MVP jogadores não se machucam entre si; PvP fica na Arena (Vertical Slice).

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0001: Acerto e esquiva com latência (lag)](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-combat-001 | Acerto no servidor a partir da origem aceita | ADR-0001 ✅ |
| TR-combat-002 | Aviso inimigo e decisão no fim do aviso | ADR-0001 ✅ |
| TR-combat-003 | Linha de visão | ADR-0001 ✅ |
| TR-combat-004 | Vida, regeneração e morte de jogadores e inimigos no servidor | ADR-0007 ✅ |
| TR-combat-005 | Crédito do abate (10%) e evento de abate para Economia/Missões/Treino | ADR-0007 ✅ |
| TR-combat-006 | Crítico sorteado no servidor por acerto | ADR-0003 (servidor decide), ADR-0007 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Relógio comum e compensação de lag](story-001-relogio-e-compensacao.md) | Logic | Complete | ADR-0001 |
| 002 | [Histórico de posições, formas de acerto e linha de visão](story-002-historico-e-formas.md) | Logic | Complete | ADR-0001 |
| 003 | [Vida, regeneração e espelho para a tela](story-003-vida-e-regeneracao.md) | Logic | Complete | ADR-0007 |
| 004 | [Estados de combate no servidor](story-004-estados-de-combate.md) | Logic | Complete | ADR-0007 |
| 005 | [Aplicar dano (Damage.apply) e crítico](story-005-dano-e-critico.md) | Logic | Complete | ADR-0007 |
| 006 | [Crédito do abate e sinal de abate](story-006-credito-e-abate.md) | Logic | Complete | ADR-0007 |
| 007 | [Golpe do jogador do pedido ao dano](story-007-golpe-do-jogador.md) | Integration | In Review | ADR-0001 |
| 008 | [Aviso de inimigo com ritmo e espera do defensor](story-008-aviso-e-espera-do-defensor.md) | Logic | Complete | ADR-0001 |
| 009 | [Postura de chefe](story-009-postura-de-chefe.md) | Logic | Ready | ADR-0007 |
| 010 | [Aviso vermelho na tela e teste com jogadores](story-010-aviso-na-tela-e-teste.md) | Visual/Feel | Ready | ADR-0007 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/combate.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
