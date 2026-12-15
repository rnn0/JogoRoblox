# Epic: Efeitos e sons de combate

> **Layer**: Presentation
> **GDD**: design/gdd/efeitos-e-sons.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Efeitos e sons de combate)
> **Status**: Ready
> **Stories**: 8 stories (007 e 008 em Backlog) (see table)
> **Manifest Version**: 2026-12-08

## Overview

Tudo que é efeito roda **no cliente**. O cliente do jogador que bateu mostra o próprio golpe no mesmo frame (previsão, Rede e validação, regra 11); os outros jogadores recebem o efeito pelo remote `Fx` (não confiável). O aviso de inimigo é a exceção: chega por atributos do inimigo (confiável) e o enchimento segue o relógio do servidor ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)). Cada efeito tem uma **prioridade**: o aviso vermelho de perigo nunca é cortado; os efeitos de outros jogadores longe são os primeiros a sumir quando a tela fica cheia. A câmera só treme, pausa ou fica lenta para quem está envolvido no golpe, e o jogador pode reduzir tremor e clarões nas opções. O som segue a mesma ordem: aviso de perigo > seus golpes > chefe > golpes dos outros > ambiente.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0003: Remotes e validação de pedidos no servidor](../../../docs/architecture/adr-0003-remotes-e-validacao.md) | `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), um remote por ação, criados pelo servidor a partir de um esquema compartilhado, e um… | MEDIUM |
| [ADR-0005: Orçamento de desempenho do servidor](../../../docs/architecture/adr-0005-orcamento-do-servidor.md) | o servidor precisa manter 60 quadros por segundo com o servidor cheio | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-fx-001 | Fx não confiável, compacto, por distância | ADR-0003, ADR-0005 ✅ |
| TR-fx-002 | Pool de efeitos e corte por prioridade no cliente | ADR-0006 (só a pasta `Fx/`) ⚠️ parcial |
| TR-fx-003 | Som de impacto só com confirmação | ADR-0003 ✅ |

**Untraced / parciais**: TR-fx-002 (⚠️)

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Orçamento de efeitos, prioridades e pool](story-001-orcamento-e-pool.md) | Logic | Ready | ADR-0006 |
| 002 | [Tremor, números de dano e câmera lenta](story-002-tremor-numeros-e-camera-lenta.md) | Logic | Ready | ADR-0006 |
| 003 | [Grupos de som, distância e som de impacto](story-003-sons-e-volume.md) | Logic | Ready | ADR-0003 |
| 004 | [Efeitos dos outros jogadores pelo Fx](story-004-efeitos-dos-outros-jogadores.md) | Integration | Ready | ADR-0003 |
| 005 | [Impactos e momentos clipáveis](story-005-impactos-e-momentos.md) | Visual/Feel | Ready | ADR-0003 |
| 006 | [Playtest dos efeitos (enjoo e esquiva perfeita)](story-006-playtest-dos-efeitos.md) | Visual/Feel | Ready | ADR-0005 |
| 007 | [Impacto estilo anime](story-007-impacto-estilo-anime.md) | Visual/Feel | Backlog | ADR-0006 |
| 008 | [Receita de VFX do golpe pesado](story-008-receita-vfx-golpe-pesado.md) | Visual/Feel | Backlog | ADR-0006 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/efeitos-e-sons.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
