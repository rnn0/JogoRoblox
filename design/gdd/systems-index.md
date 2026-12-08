# Systems Index: Despertar Multiverso

> **Status**: Draft
> **Created**: 2026-12-08
> **Last Updated**: 2026-12-08 (revisão de design dos 16 GDDs do MVP)
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Despertar Multiverso é um RPG de ação PvE no Roblox: o jogador luta (combo, Q/E/R, esquiva), ganha Fragmentos, rola poderes na roleta e treina cada poder até despertar, para vencer chefes cada vez mais difíceis. A base é um **catálogo de poderes em dados**, os **dados do jogador salvos** e uma **camada de rede com o servidor como autoridade** (combate, roleta e compras validados no servidor). Em cima disso ficam o combate e as habilidades (Pilar 3: *Luta que exige mão*), a roleta e a economia (Pilar 2: *Sorte abre, treino fecha*), a progressão por nível, espaços de poder e despertar (Pilar 1: *O poder é seu*), e o conteúdo PvE (inimigos, chefes, missões, Área 1). Efeitos, sons e HUD embrulham tudo seguindo o art bible (área de acerto sempre visível, vermelho só para perigo). O foco é PvE; PvP é opcional e fica para o Vertical Slice. **Fragmentos de Poder** (decisão do Renan, 2026-12-08) substituem a flecha: o comum sorteia entre todos os estilos e o **Fragmento de mundo** sorteia só os poderes do estilo daquele mundo. Cada área é um **mundo inspirado num anime**, com NPCs inspirados nos personagens que dão missões com esses Fragmentos; Fragmentos também **aparecem aleatoriamente no mapa** com aviso ao servidor (dentro de Economia). A regra **momento clipável** vale para todos os sistemas: Roleta, Treino e Despertar e Efeitos de combate têm cada um um momento bom para clipe de 15 segundos. Missões diárias e semanais (pedido do Renan, 2026-12-08) dão a sensação de progresso constante e motivo para voltar todo dia. Gates TD-SYSTEM-BOUNDARY, PR-SCOPE e CD-SYSTEMS pulados (modo lean).

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Catálogo de poderes (inferred) | Core | MVP | Approved | [catalogo-de-poderes.md](catalogo-de-poderes.md) | — |
| 2 | Dados do jogador e salvamento (inferred) | Persistence | MVP | Approved | [dados-do-jogador.md](dados-do-jogador.md) | Catálogo de poderes |
| 3 | Rede e validação no servidor (inferred) | Core | MVP | Approved | [rede-e-validacao.md](rede-e-validacao.md) | Catálogo de poderes, Dados do jogador |
| 4 | Personagem e controles | Core | MVP | Approved | [personagem-e-controles.md](personagem-e-controles.md) | Rede e validação, Catálogo de poderes |
| 5 | Área 1 e mundo | Gameplay | MVP | Approved | [area-1-e-mundo.md](area-1-e-mundo.md) | — |
| 6 | Combate (golpes, hitbox, dano, vida, morte) | Gameplay | MVP | Approved | [combate.md](combate.md) | Rede e validação, Personagem e controles, Catálogo de poderes |
| 7 | Habilidades Q/E/R | Gameplay | MVP | Approved | [habilidades-qer.md](habilidades-qer.md) | Combate, Catálogo de poderes, Rede e validação, Personagem e controles |
| 8 | Inimigos e IA | Gameplay | MVP | Approved | [inimigos-e-ia.md](inimigos-e-ia.md) | Combate, Área 1 e mundo, Habilidades Q/E/R |
| 9 | Roleta de Fragmentos | Economy | MVP | Approved | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) | Catálogo de poderes, Dados do jogador, Rede e validação |
| 10 | Chefes | Gameplay | MVP | Approved | [chefes.md](chefes.md) | Inimigos e IA, Combate, Economia, Área 1 e mundo |
| 11 | Nível do personagem e espaços de poder | Progression | MVP | Approved | [nivel-e-espacos.md](nivel-e-espacos.md) | Dados do jogador, Catálogo de poderes, Economia |
| 12 | Treino e Despertar | Progression | MVP | Approved | [treino-e-despertar.md](treino-e-despertar.md) | Habilidades Q/E/R, Nível e espaços, Dados do jogador, Economia, Chefes |
| 13 | Missões e NPC | Narrative | MVP | Approved | [missoes-e-npc.md](missoes-e-npc.md) | Inimigos e IA, Chefes, Combate, Economia, Área 1 e mundo, Nível e espaços, Dados do jogador, Treino e Despertar |
| 14 | Economia (MultiChips, Fragmentos de Poder e de mundo, Fragmentos no mapa, poções) | Economy | MVP | Approved | [economia.md](economia.md) | Roleta, Inimigos e IA, Dados do jogador, Combate |
| 15 | Efeitos e sons de combate (inferred) | Audio | MVP | Approved | [efeitos-e-sons.md](efeitos-e-sons.md) | Combate, Habilidades Q/E/R, Rede e validação |
| 16 | HUD e interface | UI | MVP | Approved | [hud-e-interface.md](hud-e-interface.md) | Combate, Habilidades Q/E/R, Roleta, Nível e espaços, Treino e Despertar, Economia, Missões e NPC, Chefes, Área 1 e mundo, Efeitos e sons, Dados do jogador, Rede e validação |
| 17 | Missões diárias e semanais | Progression | Vertical Slice | Not Started | — | Missões e NPC, Economia, Dados do jogador |
| 18 | Loja e monetização | Economy | Vertical Slice | Not Started | — | Roleta, Economia, Dados do jogador, Rede e validação |
| 19 | Arena PvP | Gameplay | Vertical Slice | Not Started | — | Combate, Habilidades Q/E/R |
| 20 | Controles de celular | UI | Vertical Slice | Not Started | — | Personagem e controles, HUD e interface |
| 21 | Tutorial e primeiros minutos | Meta | Vertical Slice | Not Started | — | Missões e NPC, HUD e interface |
| 22 | Raides em grupo | Gameplay | Alpha | Not Started | — | Chefes, Combate |
| 23 | Sinergias entre estilos | Gameplay | Alpha | Not Started | — | Habilidades Q/E/R, Nível e espaços |
| 24 | Servidores privados | Meta | Alpha | Not Started | — | Loja e monetização |
| 25 | Métricas e analytics (inferred) | Meta | Alpha | Not Started | — | Dados do jogador |
| 26 | Ranking | Meta | Full Vision | Not Started | — | Dados do jogador, Arena PvP |
| 27 | Troca entre jogadores | Economy | Full Vision | Not Started | — | Dados do jogador, Rede e validação |
| 28 | Assinatura mensal | Economy | Full Vision | Not Started | — | Loja e monetização |
| 29 | Eventos sazonais | Meta | Full Vision | Not Started | — | Missões diárias e semanais, Economia |
| 30 | Segredos do endgame (exploração) | Gameplay | Full Vision | Not Started | — | Área 1 e mundo, Sinergias entre estilos |
| 31 | Novos estilos (Alquimia, Esferas Elementais, Ki) | Gameplay | Full Vision | Not Started | — | Catálogo de poderes, Habilidades Q/E/R |
| 32 | Loja de Fragmentos rotativa | Economy | Vertical Slice | Not Started | — | Economia, Roleta, Dados do jogador |

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | Catálogo de poderes, rede, controles |
| **Gameplay** | The systems that make the game fun | Combate, habilidades, inimigos, chefes |
| **Progression** | How the player grows over time | Nível, despertar, missões diárias e semanais |
| **Economy** | Resource creation and consumption | Roleta, economia, loja |
| **Persistence** | Save state and continuity | Dados do jogador |
| **UI** | Player-facing information displays | HUD, controles de celular |
| **Audio** | Sound and music systems | Efeitos e sons de combate |
| **Narrative** | Story and dialogue delivery | Missões e NPC |
| **Meta** | Systems outside the core game loop | Tutorial, analytics, ranking, eventos |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable (~10–12 semanas) | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice (~16 semanas) | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha (~22 semanas) | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Pós-lançamento | Design as needed |

> **Lista de cortes** (Renan, 2026-12-08, gate Systems Design → Technical Setup): se o acerto sob latência ou o salvamento atrasar 2+ semanas, passam para o Vertical Slice, nesta ordem: Mercador e poções, Fragmentos no mapa, histórias de NPC além da do Duda Topete, Liberar.

> **Nota de escopo** (MVP): 16 sistemas para ~10–12 semanas, desenvolvedor solo no primeiro jogo. Cada sistema é pequeno, mas o MVP deve ser reavaliado depois dos 5 primeiros GDDs. Missões diárias e semanais ficaram no Vertical Slice para não inchar o MVP; elas recompensam com Fragmentos, moeda e XP de poder (ficar mais forte pelo treino, nunca venda de poder — Pilar 2).

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Catálogo de poderes — define estilos, poderes, raridades e habilidades como dados; quase todo sistema lê dele.
2. Dados do jogador e salvamento — tudo que progride precisa ser salvo sem perda.
3. Rede e validação no servidor — o servidor é a autoridade em combate, roleta e compras (anti-exploit).
4. Personagem e controles — mira no mouse, Shift esquiva, câmera.
5. Área 1 e mundo — o espaço onde inimigos, NPCs e chefe vivem.

### Core Layer (depends on foundation)

1. Combate — depends on: Rede e validação, Personagem e controles, Catálogo de poderes
2. Habilidades Q/E/R — depends on: Combate, Catálogo de poderes
3. Inimigos e IA — depends on: Combate, Área 1 e mundo
4. Roleta de Fragmentos — depends on: Catálogo de poderes, Dados do jogador, Rede e validação
5. Nível do personagem e espaços de poder — depends on: Dados do jogador, Catálogo de poderes

### Feature Layer (depends on core)

1. Chefes — depends on: Inimigos e IA, Combate
2. Treino e Despertar — depends on: Habilidades Q/E/R, Nível e espaços, Dados do jogador
3. Missões e NPC — depends on: Inimigos e IA, Nível e espaços, Dados do jogador
4. Economia — depends on: Roleta, Inimigos e IA, Dados do jogador
5. Missões diárias e semanais (VS) — depends on: Missões e NPC, Economia, Dados do jogador
6. Loja e monetização (VS), Arena PvP (VS), Raides em grupo (Alpha), Sinergias entre estilos (Alpha)

### Presentation Layer (depends on features)

1. Efeitos e sons de combate — depends on: Combate, Habilidades Q/E/R
2. HUD e interface — depends on: Combate, Habilidades Q/E/R, Roleta, Nível e espaços
3. Controles de celular (VS) — depends on: Personagem e controles, HUD e interface

### Polish Layer (depends on everything)

1. Tutorial e primeiros minutos (VS) — depends on: Missões e NPC, HUD e interface
2. Métricas e analytics (Alpha), Ranking, Eventos sazonais, Segredos do endgame (Full Vision)

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | Catálogo de poderes | MVP | Foundation | systems-designer, game-designer | M |
| 2 | Dados do jogador e salvamento | MVP | Foundation | roblox-specialist | S |
| 3 | Rede e validação no servidor | MVP | Foundation | network-programmer, security-engineer | M |
| 4 | Personagem e controles | MVP | Foundation | game-designer, roblox-specialist | S |
| 5 | Combate | MVP | Core | game-designer, systems-designer | L |
| 6 | Habilidades Q/E/R | MVP | Core | game-designer, systems-designer | M |
| 7 | Inimigos e IA | MVP | Core | ai-programmer, game-designer | M |
| 8 | Roleta de Fragmentos | MVP | Core | economy-designer | M |
| 9 | Economia | MVP | Feature | economy-designer | M |
| 10 | Nível do personagem e espaços de poder | MVP | Core | systems-designer | S |
| 11 | Treino e Despertar | MVP | Feature | systems-designer, game-designer | M |
| 12 | Chefes | MVP | Feature | game-designer, level-designer | M |
| 13 | Área 1 e mundo | MVP | Foundation | level-designer | S |
| 14 | Missões e NPC | MVP | Feature | game-designer, writer | S |
| 15 | Efeitos e sons de combate | MVP | Presentation | technical-artist, sound-designer | M |
| 16 | HUD e interface | MVP | Presentation | ux-designer, ui-programmer | M |
| 17 | Missões diárias e semanais | Vertical Slice | Feature | live-ops-designer, economy-designer | S |
| 18 | Loja e monetização | Vertical Slice | Feature | economy-designer | M |
| 19 | Arena PvP | Vertical Slice | Feature | game-designer | S |
| 20 | Controles de celular | Vertical Slice | Presentation | ux-designer | S |
| 21 | Tutorial e primeiros minutos | Vertical Slice | Polish | ux-designer, game-designer | S |
| 22 | Loja de Fragmentos rotativa | Vertical Slice | Feature | economy-designer | S |

Alpha e Full Vision: projetar quando o Vertical Slice estiver pronto.

---

## Circular Dependencies

- Nenhuma encontrada. Combate ↔ Habilidades é resolvido por ordem: o Combate define o contrato de dano e hitbox; as Habilidades o usam.
- Combate lê `level` (Nível) e `awakenMult` (Treino) só como dados de entrada; isso não entra na coluna Depends On para não criar ciclo (ver nota em combate.md).
- Chefes ↔ Treino e Despertar: Treino depende do chefe para a Prova; o chefe só avisa "abate" ao Treino (dependência suave em chefes.md), então fica fora da coluna para não criar ciclo.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| Combate | Technical | Hitbox responsiva com lag real e servidor autoritativo não foi testada | Primeira ADR sobre hitbox e latência; teste em servidor publicado cedo |
| Roleta de Fragmentos | Technical / Compliance | % exibida precisa vir da mesma configuração do sorteio; regras de itens aleatórios pagos e `PolicyService` | Uma única fonte de verdade das odds no servidor; GDD da roleta define isso |
| Treino e Despertar | Design | Comum desperto precisa competir com Insano (protótipo usa até 1,8x de dano por raridade) | Fórmulas e tabela de balanceamento no GDD; `/balance-check` |
| Dados do jogador | Technical | Perda ou corrupção de progresso | Padrões de DataStore com sessão travada e tentativas; testes |
| MVP inteiro | Scope | 16 sistemas para ~10–12 semanas, solo, primeiro jogo | Reavaliar após 5 GDDs; cortar conteúdo antes de cortar qualidade da luta |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 32 |
| Design docs started | 16 |
| Design docs reviewed | 16 |
| Design docs approved | 16 |
| MVP systems designed | 16/16 |
| Vertical Slice systems designed | 0/6 |

---

## Next Steps

- [x] Review and approve this systems enumeration (Renan, 2026-12-08)
- [x] Design MVP-tier systems first (use `/design-system [system-name]`)
- [x] Run `/design-review` on each completed GDD (2026-12-08, lean; logs em `design/gdd/reviews/`)
- [x] Run `/review-all-gdds` (2026-12-08, `design/gdd/gdd-cross-review-2026-12-08.md`)
- [ ] Run `/gate-check technical-setup` when MVP systems are designed
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production
