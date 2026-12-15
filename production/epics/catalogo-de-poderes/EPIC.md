# Epic: Catálogo de poderes

> **Layer**: Foundation
> **GDD**: design/gdd/catalogo-de-poderes.md
> **Architecture Module**: ver `docs/architecture/architecture.md`, Module Ownership (Catálogo de poderes)
> **Status**: Ready
> **Stories**: 4 stories (see table)
> **Manifest Version**: 2026-12-08

## Overview

O catálogo é uma tabela de dados lida pelo servidor (e copiada para o cliente só para exibição) que define cada **estilo** (Espírito Guardião, Broca Espiral), cada **poder** dentro do estilo, as **3 habilidades** (Q/E/R) e o golpe básico (M1) de cada poder, e as **5 raridades** (Comum a Insano) com sua cor e seu bônus. Também define os **conjuntos de sorteio** de cada Fragmento: o Fragmento de Poder comum sorteia entre todos os poderes ativos, e o Fragmento de mundo sorteia só os poderes do estilo daquele mundo. Para o jogador, o efeito é direto: é o catálogo que faz cada poder ter nome, cor, alcance e jeito de lutar próprios (Pilar 1). Raridade e poder são independentes: qualquer poder pode sair em qualquer raridade, e a raridade dá a cor e um bônus pequeno, porque o salto grande de força vem do Despertar (Pilar 2). Sem o catálogo, cada sistema teria seus próprios números, e a % mostrada na roleta, o dano no combate e o texto na tela poderiam discordar.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| [ADR-0006: Organização do código e testes](../../../docs/architecture/adr-0006-organizacao-do-codigo-e-testes.md) | um projeto Rojo na raiz com quatro pastas de código (`src/server`, `src/client`, `src/shared`, `src/packages`), um único script de entrada em cada lado que monta os… | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-catalog-001 | Catálogo em dados, carregado pelo servidor; cliente recebe cópia só para exibir | ADR-0006 (Config/Catalog em shared), ADR-0003 (`V.idIn`) ⚠️ parcial |
| TR-catalog-002 | Ids nunca mudam nem são apagados; save guarda só ids | ADR-0002 (validação guarda ids desconhecidos) ✅ |

**Untraced / parciais**: TR-catalog-001 (falta como o catálogo é carregado e validado ao ligar)

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [Projeto Rojo e catálogo do MVP carregando com validação](story-001-carregar-catalogo-mvp.md) | Logic | Complete | ADR-0006 |
| 002 | [Fórmula de dano de uma habilidade](story-002-formula-de-dano.md) | Logic | Complete | ADR-0007 |
| 003 | [Conjuntos de sorteio de cada Fragmento e poderes retirados](story-003-conjuntos-de-sorteio.md) | Logic | Complete | ADR-0006 |
| 004 | [Ids desconhecidos no save (poder perdido, raridade Comum)](story-004-ids-desconhecidos-no-save.md) | Logic | Ready | ADR-0002 |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of design/gdd/catalogo-de-poderes.md verified
- Logic and Integration stories have passing tests in `tests/unit/` / `tests/integration/` (ADR-0006, TestKit)
- Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` (a lead sign-off too for Visual/Feel)
