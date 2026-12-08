# Epic: Missões e NPC

> **Layer**: Feature
> **GDD**: design/gdd/missoes-e-npc.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Missões e NPC)
> **Status**: Ready
> **Stories**: 8 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O jogador fala com um NPC (tecla F: o aviso aparece a 8 studs e o servidor aceita até 12), lê 2 ou 3 falas curtas e aceita a missão. Ela aparece no canto da tela com o objetivo e uma seta até a zona. Os objetivos são simples e de luta: derrotar inimigos, pegar itens que eles derrubam, ir a um lugar, vencer um Brutamontes Elite ou o chefe. Ao terminar, volta ao NPC para receber a recompensa (MultiChips, XP e, a cada 2 missões, um Fragmento). As histórias dos 3 NPCs (Duda Topete no Calçadão, Inspetora Lina no Porto Velho, Professor Aldo no Morro do Farol) levam até a Mansão Vesper. Terminada a história de um NPC, ele oferece contratos sorteados, com uma espera de 10 min entre contratos, para as missões não virarem farm.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0003: Remotes e validação de pedidos no servidor](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), um remote por ação, criados pelo servidor a partir de um esquema compartilhado, e um… | MEDIUM |
| [ADR-0004: Quem manda no movimento do personagem](../../../docs/architecture/adr-0004-autoridade-do-movimento.md) | no MVP o jogador continua movendo o próprio personagem (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-quest-001 | Progresso contado no servidor; distância conferida | ADR-0003, ADR-0004 ✅ |
| TR-quest-002 | Itens de Coletar só para um jogador | ADR-0007 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Aceitar, desistir e entregar missões](story-001-aceitar-e-entregar.md) | Logic | Ready | ADR-0003 |
| 002 | [Objetivos Derrotar, Explorar e Técnica](story-002-derrotar-explorar-tecnica.md) | Logic | Ready | ADR-0007 |
| 003 | [Objetivo Coletar (item só para um jogador)](story-003-coletar.md) | Logic | Ready | ADR-0007 |
| 004 | [Recompensa de missão e contador de Fragmento](story-004-recompensa-e-contador.md) | Logic | Ready | ADR-0002 |
| 005 | [Contratos e espera entre eles](story-005-contratos.md) | Logic | Ready | ADR-0002 |
| 006 | [Elite e Chefe nas missões](story-006-elite-e-chefe-na-missao.md) | Integration | Ready | ADR-0007 |
| 007 | [Dados das missões e missão de boas-vindas](story-007-dados-das-missoes.md) | Logic | Ready | ADR-0006 |
| 008 | [NPCs na praça e teste dos primeiros 10 minutos](story-008-npcs-e-playtest.md) | Visual/Feel | Ready | ADR-0003 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/missoes-e-npc.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
