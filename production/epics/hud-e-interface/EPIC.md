# Epic: HUD e interface

> **Layer**: Presentation
> **GDD**: design/gdd/hud-e-interface.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (HUD e interface)
> **Status**: Ready
> **Stories**: 8 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

Na luta, a tela fica quase limpa: vida e XP embaixo à esquerda, a barra de habilidades embaixo no centro, MultiChips e Fragmentos em cima à direita, a missão à direita e o botão ROLAR PODER embaixo à direita. A barra do chefe aparece no topo só na arena. Avisos grandes (Fragmento no mapa, Insano no servidor, nível novo) entram numa fila e nunca se sobrepõem. As telas abrem com teclas (Tab, M, Esc) ou falando com NPCs, e nenhuma tela abre sozinha durante a luta. Tudo segue o art bible: painéis escuros com cantos cortados, a cor do estilo como destaque, e vermelho só para perigo.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0002: Salvamento dos dados do jogador](../../../docs/architecture/adr-0002-salvamento-do-jogador.md) | usar a biblioteca ProfileStore (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair… | MEDIUM |
| [ADR-0003: Remotes e validação de pedidos no servidor](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), um remote por ação, criados pelo servidor a partir de um esquema compartilhado, e um… | MEDIUM |
| [ADR-0007: Vida, dano, estados do jogador e evento de abate](../../../docs/architecture/adr-0007-vida-dano-e-abate.md) | a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por uma única função (`Damage.apply`) que guarda o crédito de cada… | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-hud-001 | UI só no cliente; ações são pedidos | ADR-0003 ✅ |
| TR-hud-002 | Organização do cliente (State, desfazer previsão, fila de avisos) | ADR-0006 (só pastas) ⚠️ parcial |
| TR-hud-003 | Opções de acessibilidade salvas | ADR-0002 ✅ |

**Untraced / parciais**: TR-hud-002 (⚠️)

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Escala da interface e estilo base](story-001-escala-e-estilo.md) | Logic | Ready | ADR-0006 |
| 002 | [Fila de avisos grandes](story-002-fila-de-avisos.md) | Logic | Ready | ADR-0007 |
| 003 | [Telas, teclas e pedidos ao servidor](story-003-telas-e-pedidos.md) | Logic | Ready | ADR-0003 |
| 004 | [HUD de luta](story-004-hud-de-luta.md) | UI | Ready | ADR-0003 |
| 005 | [Tela de Poderes (inventário)](story-005-tela-de-poderes.md) | UI | Ready | ADR-0003 |
| 006 | [Telas do Mercador, do Mestre, das missões e do Mapa](story-006-telas-dos-npcs-e-mapa.md) | UI | Ready | ADR-0003 |
| 007 | [Opções salvas e tela de carregamento](story-007-opcoes-e-carregamento.md) | UI | Ready | ADR-0002 |
| 008 | [Playtest da interface](story-008-playtest-da-interface.md) | UI | Ready | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/hud-e-interface.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
