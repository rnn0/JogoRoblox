# Epic: Dados do jogador e salvamento

> **Layer**: Foundation
> **GDD**: design/gdd/dados-do-jogador.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Dados do jogador e salvamento)
> **Status**: Ready
> **Stories**: 4 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Cada jogador tem **um registro** no DataStore do Roblox, com tudo que ele possui. O servidor carrega esse registro quando o jogador entra, mantém uma cópia em memória enquanto ele joga, e grava de volta periodicamente, logo depois de eventos importantes (como tirar um poder na roleta) e quando o jogador sai ou o servidor fecha. Um **trava de sessão** impede que dois servidores mexam no mesmo jogador ao mesmo tempo (a causa clássica de itens duplicados ou perdidos no Roblox). Se o carregamento falhar, o jogador **não** joga com dados vazios, porque isso apagaria o progresso real no próximo salvamento. O jogador nunca vê este sistema; ele só sente que "o jogo sempre lembra de mim".

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0006: Organização do código e testes](../../../docs/architecture/adr-0006-organizacao-do-codigo-e-testes.md) | um projeto Rojo na raiz com quatro pastas de código (`src/server`, `src/client`, `src/shared`, `src/packages`), um único script de entrada em cada lado que monta os… | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-data-001 | Trava de sessão, nada se perde nem duplica | ADR-0002 ✅ |
| TR-data-002 | Gasto e prêmio na mesma gravação | ADR-0002 (`applyRoll`) ✅ |
| TR-data-003 | Versão do formato, migrações, somente leitura | ADR-0002 ✅ |
| TR-data-004 | Só o servidor muda dados; cliente recebe cópia | ADR-0002, ADR-0003 ✅ |
| TR-data-005 | Testes com armazenamento falso | ADR-0006 ✅ |
| TR-data-006 | Compras com Robux idempotentes (VS) | ADR-0002 §6 (guia) ⚠️ parcial |

**Untraced / parciais**: TR-data-006 (ADR da Loja fica para o VS)

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [PlayerData cria, carrega e valida o registro do jogador](story-001-criar-carregar-e-validar.md) | Logic | Complete | ADR-0002 |
| 002 | [Falhas ao carregar, tempo limite e sessão tomada por outro servidor](story-002-falhas-ao-carregar.md) | Logic | Complete | ADR-0002 |
| 003 | [Gravação importante, mudanças atômicas e modo somente leitura](story-003-gravacao-importante.md) | Logic | Ready | ADR-0002 |
| 004 | [Salvamento real no Studio e entre servidores](story-004-teste-no-studio.md) | Integration | Ready | ADR-0002 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/dados-do-jogador.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
