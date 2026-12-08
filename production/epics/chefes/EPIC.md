# Epic: Chefes

> **Layer**: Feature
> **GDD**: design/gdd/chefes.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Chefes)
> **Status**: Ready
> **Stories**: Not yet created — run `/create-stories chefes`
> **Manifest Version**: 2026-12-08

## Overview

O chefe vive numa **arena** dentro da Área 1. A luta começa quando um jogador entra na arena e dura de 1 a 2 minutos sozinho. Cada ataque tem aviso vermelho com hachura (Combate, regra 7), e o chefe troca de padrão na metade da vida (Fase 2), ganhando um ataque novo e o **Golpe Supremo**, um ataque gigante com uma faixa segura, feito para a esquiva perfeita virar clipe. A postura acumula o dano do grupo; quando quebra, o chefe cai atordoado por 2 s. A vida escala com o número de jogadores, então ir em grupo é mais rápido, mas nunca trivial. Quem tem crédito ganha a recompensa da Economia; o golpe final toca a câmera lenta (Combate, regra 17).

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
| TR-boss-001 | Chefe do servidor, vida escala com jogadores | ADR-0001, ADR-0005 ✅ |
| TR-boss-002 | Rugido empurra jogadores 6 studs | ADR-0004 ✅ |

**Untraced / parciais**: None

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/chefes.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
