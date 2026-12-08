# Epic: Missões e NPC

> **Layer**: Feature
> **GDD**: design/gdd/missoes-e-npc.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Missões e NPC)
> **Status**: Ready
> **Stories**: Not yet created — run `/create-stories missoes-e-npc`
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

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/missoes-e-npc.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
