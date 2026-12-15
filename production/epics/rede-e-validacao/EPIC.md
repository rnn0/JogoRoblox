# Epic: Rede e validação no servidor

> **Layer**: Foundation
> **GDD**: design/gdd/rede-e-validacao.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Rede e validação no servidor)
> **Status**: Ready
> **Stories**: 5 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O cliente só manda **intenções** ("quero dar o M1 nesta direção", "quero rolar um Fragmento de Poder"), nunca resultados ("acertei 500 de dano", "tirei um Insano"). O servidor recebe cada intenção, passa por uma sequência fixa de checagens (frequência, formato, estado, regra do jogo) e só então executa e avisa o resultado. Para a luta parecer instantânea, o cliente já mostra a animação e a área de acerto na hora, mas quem decide se acertou e quanto de dano deu é sempre o servidor, como no protótipo. O guia oficial resume a regra: trate todo dado do cliente como possivelmente manipulado e faça do servidor a fonte da verdade ([táticas de segurança](https://create.roblox.com/docs/scripting/security/security-tactics)).

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0001: Acerto e esquiva com latência (lag)](../../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o… | MEDIUM |
| [ADR-0003: Remotes e validação de pedidos no servidor](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), um remote por ação, criados pelo servidor a partir de um esquema compartilhado, e um… | MEDIUM |
| [ADR-0004: Quem manda no movimento do personagem](../../../docs/architecture/adr-0004-autoridade-do-movimento.md) | no MVP o jogador continua movendo o próprio personagem (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-net-001 | Frequência → formato → estado → regra | ADR-0003 ✅ |
| TR-net-002 | Sem RemoteFunction; State/Result/Fx | ADR-0003 ✅ |
| TR-net-003 | Suspeita e kick; erro honesto não pune | ADR-0003 ✅ |
| TR-net-004 | Recargas no relógio do servidor | ADR-0003 ✅ |
| TR-net-005 | Checagem de movimento horizontal e vertical | ADR-0004 ✅ |
| TR-net-006 | Compensação de atraso | ADR-0001 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [NetSchema, remotes por ação e validadores de formato](story-001-esquema-e-validadores.md) | Logic | Complete | ADR-0003 |
| 002 | [Limite de frequência, recargas no relógio do servidor e checagem de estado](story-002-frequencia-recarga-e-estado.md) | Logic | Complete | ADR-0003 |
| 003 | [Suspeita, queda no tempo e kick](story-003-suspeita-e-kick.md) | Logic | Complete | ADR-0003 |
| 004 | [MovementGuard — checagem de velocidade, subida, voo e parede](story-004-checagem-de-movimento.md) | Logic | Ready | ADR-0004 |
| 005 | [Teste com 200 ms de atraso e disputa pelo mesmo Fragmento](story-005-teste-com-ping-alto.md) | Integration | Ready | ADR-0003 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/rede-e-validacao.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
