# Epic: Roleta de Fragmentos

> **Layer**: Core
> **GDD**: design/gdd/roleta-de-fragmentos.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Roleta de Fragmentos)
> **Status**: Ready
> **Stories**: 6 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Cada rolagem gasta 1 Fragmento e faz **dois sorteios independentes no servidor**: qual poder (pelo conjunto do Fragmento, Catálogo fórmula 2) e qual raridade (fórmula 1 deste documento). O resultado é gravado na hora (Dados do jogador, salvamento importante) e só então enviado ao cliente, que toca a animação de caça-níquel do protótipo. As chances completas ficam sempre visíveis antes de rolar, com os números vindos do mesmo dado que o servidor usa. Depois de **50 rolagens sem Lendário ou melhor**, a próxima é garantida Lendário ou Insano (garantia). Tirar um Insano dispara um aviso para todo o servidor e um efeito de tela cheia. Todo poder que sai vai para o inventário do jogador como um item separado; poderes repetidos podem ser liberados em troca de moeda.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0003: Remotes e validação de pedidos no servidor](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), um remote por ação, criados pelo servidor a partir de um esquema compartilhado, e um… | MEDIUM |
| [ADR-0006: Organização do código e testes](../../../docs/architecture/adr-0006-organizacao-do-codigo-e-testes.md) | um projeto Rojo na raiz com quatro pastas de código (`src/server`, `src/client`, `src/shared`, `src/packages`), um único script de entrada em cada lado que monta os… | LOW |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-roll-001 | Sorteio, garantia e poção só no servidor | ADR-0003 (servidor decide), ADR-0007 ✅ |
| TR-roll-002 | Chances mostradas = dado do servidor | ADR-0006 (Config compartilhada), ADR-0003 ✅ |
| TR-roll-003 | Fragmento gasto + poder novo na mesma gravação | ADR-0002 ✅ |
| TR-roll-004 | Avisos no chat para o servidor inteiro / quem está perto | ADR-0007 ✅ |
| TR-roll-005 | Itens aleatórios pagos conforme a política do jogador (VS) | — ⚠️ parcial |

**Untraced / parciais**: TR-roll-005 (GAP (Vertical Slice, ADR da Loja))

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Chances da raridade, poção e garantia](story-001-chances-da-raridade.md) | Logic | Complete | ADR-0007 |
| 002 | [Rolar, contar a garantia e gravar junto](story-002-rolar-e-gravar.md) | Logic | Complete | ADR-0002 |
| 003 | [Tabela de chances (Detalhes)](story-003-tabela-de-chances.md) | Logic | Ready | ADR-0006 |
| 004 | [Pedido de rolar e avisos no servidor](story-004-pedido-e-avisos.md) | Integration | Ready | ADR-0003 |
| 005 | [Painel da roleta e revelação](story-005-painel-e-revelacao.md) | UI | Ready | ADR-0003 |
| 006 | [Liberar um poder por MultiChips](story-006-liberar-poder.md) | Logic | Ready | ADR-0002 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/roleta-de-fragmentos.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
