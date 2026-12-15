# Epic: Economia

> **Layer**: Feature
> **GDD**: design/gdd/economia.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Economia)
> **Status**: Ready
> **Stories**: 7 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O jogador ganha recursos lutando (inimigos e chefes), cumprindo missões dos NPCs, pegando Fragmentos que aparecem no mapa e liberando poderes repetidos. Gasta MultiChips no Mercador (Fragmentos e poções), no Despertar dos poderes e, no futuro, em outras coisas. Fragmentos de mundo vêm do mundo de cada estilo (inimigos e missões dali) e sorteiam só aquele estilo; Fragmentos de Poder vêm de chefes, do mapa e do Mercador e sorteiam qualquer estilo. Nada cai para quem não está lutando (anti-pilar: sem AFK farm). No MVP não existe compra por Robux nem troca entre jogadores, então todo o fluxo é controlado aqui.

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
| TR-econ-001 | Limites diários à meia-noite de Brasília; poções de 15 min | ADR-0002 (datas em `os.time()`), ADR-0007 ✅ |
| TR-econ-002 | Fragmento no mapa: primeiro a completar leva | ADR-0003 ✅ |
| TR-econ-003 | Tabelas em dados lidos pelo servidor | ADR-0006 ✅ |

**Untraced / parciais**: None

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Tabelas da economia e sorteio de Fragmento por abate](story-001-tabelas-da-economia.md) | Logic | Ready | ADR-0006 |
| 002 | [Recompensa por abate](story-002-recompensa-por-abate.md) | Logic | Ready | ADR-0007 |
| 003 | [Mercador e limites diários](story-003-mercador-e-limites.md) | Logic | Ready | ADR-0007 |
| 004 | [Poções de sorte e de XP](story-004-pocoes.md) | Logic | Ready | ADR-0007 |
| 005 | [Fragmento no mapa (regras)](story-005-fragmento-no-mapa.md) | Logic | Ready | ADR-0003 |
| 006 | [Fragmento no mapa no Studio](story-006-fragmento-no-mapa-no-studio.md) | Integration | Ready | ADR-0003 |
| 007 | [Playtest do ritmo de Fragmentos](story-007-playtest-de-ritmo.md) | Config/Data | Ready | ADR-0006 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/economia.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)

## Nota: Preço regional (Regional Pricing)

Ideia do Renan (2026-12-15, vinda de um vídeo de dicas). Ao criar os Game Passes (Vertical Slice), ligar o **Managed pricing / Regional Pricing** no painel do Creator Hub (Monetização > Passes > item > Vendas), que ajusta o preço por país automaticamente. O vídeo cita até +52% de compradores; é número de terceiros, então conferir na documentação oficial do Roblox antes de contar com ele. É configuração no site, sem código. Também vale ler sobre **Creator Rewards**, o pagamento do Roblox por engajamento.
