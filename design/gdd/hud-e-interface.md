# HUD e interface

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão: a tela não esconde a luta), Pilar 2 (roleta transparente)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

O HUD mostra o que o jogador precisa enquanto luta (vida, habilidades, recargas, missão, chefe) sem cobrir a luta, e as telas (Poderes, Roleta, Mercador, Mestre, Mapa, Opções) tratam o resto fora da luta. Este documento define onde cada coisa fica, o que aparece sempre e o que só aparece quando importa, como os avisos entram em fila e as regras de tamanho, cor e teclas. O visual detalhado de cada tela fica para o `/ux-design` na Pré-produção.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `Combate`, `Habilidades Q/E/R`, `Roleta`, `Nível e espaços`

## Overview

Na luta, a tela fica quase limpa: vida e XP embaixo à esquerda, a barra de habilidades embaixo no centro, MultiChips e Fragmentos em cima à direita, a missão à direita e o botão ROLAR PODER embaixo à direita. A barra do chefe aparece no topo só na arena. Avisos grandes (Fragmento no mapa, Insano no servidor, nível novo) entram numa fila e nunca se sobrepõem. As telas abrem com teclas (Tab, M, Esc) ou falando com NPCs, e nenhuma tela abre sozinha durante a luta. Tudo segue o art bible: painéis escuros com cantos cortados, a cor do estilo como destaque, e vermelho só para perigo.

*Escolhas de enquadramento (modo guided): visão do jogador + regras; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisões tomadas por mim: HUD na tela (não diegético), PC primeiro; celular no Vertical Slice (Controles de celular).*

## Detailed Design

### Core Rules

**Mapa da tela (PC, 1920 × 1080 de referência)**

| Lugar | Elemento | Quando aparece |
|---|---|---|
| Embaixo, esquerda | Vida (barra + número) e barra de XP com nível | Sempre |
| Embaixo, centro | **Barra de habilidades**: espaços de poder 1/2/3 (ativo destacado), Q, E, R, esquiva (Shift), com recarga e cadeados | Sempre |
| Embaixo, direita | Botão **ROLAR PODER** com o número de Fragmentos | Sempre (cinza se não há Fragmento ou em combate) |
| Topo, direita | MultiChips; Fragmentos por tipo; poções ativas com tempo | Sempre |
| Direita, meio | Painel da missão (objetivo e contagem) e seta até a zona | Com missão ativa |
| Topo, centro | **Barra do chefe** (nome, vida, postura, marcador de 50%) | Dentro da arena com luta |
| Centro, alto | Fila de avisos grandes (fórmula 2) | Quando há aviso |
| Sobre o mundo | Números de dano, "PERFEITO!", barras de vida de inimigos (só depois de levarem dano), ícones dos NPCs, aviso "F" | No contexto |
| Topo, esquerda | Nome da zona ao entrar (3 s) e minimapa pequeno | Nome ao entrar; minimapa sempre |

1. **Área livre:** o retângulo central (60% da largura × 60% da altura) fica livre de HUD fixo durante a luta; só elementos sobre o mundo (números, avisos inimigos) aparecem ali. O HUD fixo ocupa no máximo `hudCoverMax` 15% da tela (fórmula 3).
2. **Barra de habilidades:** cada ícone mostra a tecla, a recarga como "relógio" escurecendo + segundos restantes (com 1 casa abaixo de 1 s), um brilho curto quando fica pronta, e um cadeado com "M3"/"M6" se ainda não abriu (Treino e Despertar). A esquiva mostra a recarga e pisca quando é devolvida pela esquiva perfeita.
3. **Vida:** barra na cor branca sobre painel escuro; o pedaço perdido fica vermelho por 0,5 s e depois some (mostra o tamanho do golpe). Abaixo de 25%, borda da tela pulsa com rachaduras (art bible: dano tem reforço além do vermelho).
4. **Barras de inimigos:** pequenas sobre a cabeça, só depois do primeiro dano, somem 5 s depois do último. Elite e chefe têm nome.
5. **Avisos de recompensa** (Combate: "Ajude mais para ganhar recompensa") aparecem pequenos sobre a barra de vida do inimigo, não no centro.

**Telas**

| Tela | Abre com | O que tem |
|---|---|---|
| **Poderes** (inventário) | Tab | Lista de poderes (cartões com cor de raridade, forma da moldura, estrelas, maestria, desperto), espaços 1/2/3 para arrastar ou clicar, Liberar (com confirmação em Lendário ou melhor, Roleta regra 14) |
| **Roleta** | Botão ROLAR PODER | Tipo de Fragmento (ganhos e comprados separados), resumo de chances, botão **Detalhes** (tabela completa, garantia, contador), animação, cartão de resultado com Equipar / Guardar / Liberar |
| **Mercador** | F no Seu Tonico | Itens, preço, limite do dia, tempo até renovar |
| **Mestre** | F no Mestre Orvalho | Poderes com maestria, Prova (estado), custo do Despertar, botão Despertar |
| **NPC de missão** | F no NPC | Balões de fala, Aceitar / Recusar / Entregar |
| **Mapa** | M | Zonas com nível sugerido, NPCs, Fragmento ativo, a posição do jogador, botão "Voltar para a praça" |
| **Opções** | Esc | Volumes por grupo, tremor, clarões, números de aliados (Efeitos e sons), sensibilidade da câmera |
| **Carregamento / erro** | Automático | Enquanto os dados carregam; mensagens de erro calmas (Dados do jogador) |

6. **Nenhuma tela abre sozinha em combate** ("em combate" = levou ou deu dano nos últimos 5 s). Abrir Poderes, Mapa ou Opções em combate é permitido, mas a tela fica semitransparente e o personagem continua parado e atacável (não pausa: é um jogo online).
7. **Rolar e mudar os poderes equipados** (tela Poderes) são proibidos em combate; o botão fica cinza com o motivo ao passar o mouse. Trocar o poder **ativo** com 1/2/3 continua permitido em combate (Nível e espaços, regra 6).
8. **Uma tela por vez:** abrir uma fecha a outra; Esc fecha a atual (e abre Opções se não houver nenhuma).
9. **Teclas:** Tab Poderes, M Mapa, Esc Opções/fechar, F falar/pegar, 1/2/3 trocar poder (Personagem e controles). Nenhuma tecla de tela conflita com as de luta.

**Avisos (fila)**

10. Avisos grandes entram numa **fila** com prioridade: (1) seu Insano/Lendário, (2) Fragmento no mapa, (3) Insano de outro jogador, (4) nível novo / nova habilidade / espaço novo, (5) missão concluída. Um por vez, cada um com seu tempo (fórmula 2). Avisos de prioridade 1–2 passam na frente dos outros.
11. Avisos pequenos (MultiChips ganhos, XP) aparecem como "+25" subindo perto da barra de XP, sem fila, somados em 0,5 s.
12. O chat do Roblox recebe os avisos do servidor (Insano, Despertar, chefe vai renascer) com texto curto.

**Estilo** (art bible, Seções 3 e 4; a Seção 7 do art bible ainda vai ser escrita e este GDD dá o ponto de partida)

13. Painéis `#1F2533` sobre base `#141824`, texto `#F2F0EA`, cantos cortados (chanfro). Destaque = cor do estilo do poder ativo. Botão de compra branco com ícone de Robux (Vertical Slice).
14. Raridade sempre com 3 sinais: cor, forma da moldura (Comum liso → Insano entalhado e invertido) e estrelas (1–5). Nunca só cor.
15. **Texto mínimo** `minTextPx` 14 px na referência 1080p (fórmula 1); números de recarga 18 px; avisos grandes 48 px.
16. Animações de UI curtas (0,15–0,25 s), com "pulo" leve; nada de animação que atrase uma ação (o clique funciona no 1º frame).

**Técnico**

17. A UI é **só cliente**; tudo que muda o jogo (rolar, equipar, comprar, despertar, aceitar missão) é um pedido ao servidor (Rede e validação). O botão mostra "carregando" até a resposta; se o servidor recusa, mostra o motivo.
18. Escala: tudo dentro de um `UIScale` calculado pela fórmula 1; âncoras nos cantos para telas largas.

### States and Transitions

| Estado do HUD | Vai para | Quando |
|---|---|---|
| Carregando | Jogo | Dados carregados |
| Jogo | Tela aberta | Tecla ou NPC (não abre sozinha em combate) |
| Tela aberta | Jogo | Esc, mesma tecla, ou se afastar mais de 15 studs do NPC |
| Jogo | Arena | Entrou na arena com luta (barra do chefe) |
| Qualquer | Morto | Vida 0: HUD some, tela cinza-azulada, contagem de 5 s |

### Interactions with Other Systems

| Sistema | O que o HUD mostra |
|---|---|
| Combate | Vida, barras de inimigos, números, "PERFEITO!", aviso de crédito |
| Habilidades Q/E/R, Treino e Despertar | Barra de habilidades, cadeados, maestria, tela do Mestre |
| Nível e espaços | XP, nível, espaços 1/2/3, tela Poderes |
| Roleta | Tela da roleta, Detalhes, cartão |
| Economia | Contadores, Mercador, poções, aviso do Fragmento, barra de 1,5 s |
| Missões e NPC | Painel, seta, balões, ícones |
| Chefes | Barra do chefe, "ATORDOADO" |
| Área 1 e mundo | Nome da zona, minimapa, mapa |
| Efeitos e sons | Opções; textos grandes seguem este estilo |
| Dados do jogador | Carregamento, erros, `settings` |

## Formulas

**1. Escala da interface**

The ui_scale formula is defined as:

`uiScale = clamp(min(screenW / 1920, screenH / 1080), uiScaleMin, uiScaleMax) × opçãoTamanho`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| screenW / screenH | int | px | calculated | Tamanho da janela |
| uiScaleMin / uiScaleMax | float | 0,7 / 1,5 | data file | Limites |
| opçãoTamanho | float | 0,9 / 1,0 / 1,15 | Opções | Escolha do jogador |

**Output Range:** 0,63 a 1,73. Texto mínimo real = 14 × uiScale; em 1280 × 720 → 0,7 → 9,8 px… por isso o texto pequeno usa `max(14 × uiScale, 12)` px: nunca abaixo de 12 px.
**Example:** 2560 × 1440 → 1,33; o texto mínimo fica 18,6 px.

**2. Tempo de um aviso grande**

The toast_time formula is defined as:

`tempo = toastBase + toastPerWord × palavras` (máx. `toastMax`)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| toastBase | float | 1,5 s | data file | Mínimo |
| toastPerWord | float | 0,25 s | data file | Tempo de leitura |
| toastMax | float | 4 s | data file | Teto |

**Output Range:** 1,75 a 4 s. **Example:** "FRAGMENTO APARECEU NO PORTO VELHO" (5 palavras) = 2,75 s; com 3 avisos na fila, o último aparece em menos de 9 s.

**3. Cobertura do HUD (regra de projeto)**

`cobertura = área dos elementos fixos / área da tela ≤ hudCoverMax (15%)`. Medida na referência 1080p: vida+XP ~3%, barra de habilidades ~4%, rolar ~1%, contadores ~2%, missão ~3%, minimapa ~2% = **~15%**. Novos elementos fixos precisam tirar espaço de outro.

## Edge Cases

- **If o jogador abre a roleta e entra em combate**: a roleta em andamento termina (o resultado já veio do servidor); novas rolagens ficam bloqueadas até sair do combate.
- **If o servidor demora a responder um clique**: o botão fica "carregando" até 5 s; depois mostra "Tente de novo" sem repetir o pedido sozinho.
- **If 10 avisos chegam juntos** (ex.: missão + nível + 2 Fragmentos): a fila mostra por prioridade; avisos de prioridade 5 com mais de 15 s de espera são descartados (o chat já registrou).
- **If o jogador morre com uma tela aberta**: a tela fecha.
- **If a janela é muito estreita (menos de 1000 px)**: o painel da missão encolhe para só a contagem.
- **If o nome de um poder é longo**: corta com "…" no ícone e mostra inteiro ao passar o mouse.
- **If o jogador tem 0 Fragmentos**: o botão ROLAR mostra "0" e, ao clicar, mostra de onde vêm Fragmentos (missões, chefe, mapa, Mercador).

## Dependencies

**Este sistema depende de:** Combate, Habilidades Q/E/R, Roleta de Fragmentos, Nível e espaços, Treino e Despertar, Economia, Missões e NPC, Chefes, Área 1 e mundo, Efeitos e sons, Dados do jogador, Rede e validação (todos com GDD em `design/gdd/`).

**Dependem deste sistema:** Controles de celular (Vertical Slice), Tutorial e primeiros minutos (Vertical Slice), Loja e monetização (Vertical Slice).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| hudCoverMax | 15% | 10–20% | Luta escondida | Falta informação |
| uiScaleMin / Max | 0,7 / 1,5 | 0,6–0,8 / 1,3–2,0 | — | Texto ilegível |
| minTextPx | 14 (nunca < 12) | 12–16 | — | Ilegível |
| toastBase / PerWord / Max | 1,5 / 0,25 / 4 s | ±50% | Fila lenta | Não dá para ler |
| Tempo da barra de inimigo depois do dano | 5 s | 3–8 | Poluição | Some cedo |
| "Em combate" | 5 s | 3–8 | Telas travadas | Roleta no meio da luta |

## Visual/Audio Requirements

Painéis com chanfro (art bible, Seção 3), paleta de UI (Seção 4), molduras de raridade por forma. Sons curtos de interface (abrir, fechar, confirmar, erro) no grupo Interface (Efeitos e sons). Ícones de habilidade simples, com a silhueta do golpe (círculo, cone, linha) na cor do estilo.

📌 **Asset Spec** — rodar `/asset-spec system:hud-e-interface` para os ícones e molduras.

## Game Feel

A interface tem que ser **rápida**: um clique, uma resposta visível no mesmo frame. Equipar um poder depois da roleta é 1 clique; rolar de novo é 1 clique.

## UI Requirements

Este documento é a base. O detalhe de cada tela vem do `/ux-design`.

📌 **UX Flag — HUD e interface**: na Pré-produção, rodar `/ux-design hud` (HUD de luta, barra do chefe, fila de avisos) e `/ux-design` para Poderes, Roleta/Detalhes, Mercador, Mestre e Mapa; completar a Seção 7 do art bible.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Cores e chanfro | `design/art/art-bible.md` Seções 3–4 | Paleta de UI, molduras |
| Detalhes da roleta | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) | Chances de 100%, garantia |
| Opções | [efeitos-e-sons.md](efeitos-e-sons.md) regra 18 | Tremor, clarões |
| Teclas | [personagem-e-controles.md](personagem-e-controles.md) | Mapa de teclas |
| Barra do chefe | [chefes.md](chefes.md) regra 10 | Topo |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** uma janela de 1280 × 720, **WHEN** se calcula a escala, **THEN** `uiScale` = 0,7 e nenhum texto fica abaixo de 12 px.
- **GIVEN** 3 avisos (missão concluída, Fragmento no mapa, nível novo) chegando juntos, **WHEN** a fila os mostra, **THEN** a ordem é Fragmento, nível, missão.
- **GIVEN** o jogador em combate, **WHEN** clica em ROLAR, **THEN** nada é pedido ao servidor e aparece o motivo.
- **GIVEN** a Roleta aberta, **WHEN** o jogador aperta Tab, **THEN** a Roleta fecha e Poderes abre.
- **GIVEN** um pedido sem resposta, **WHEN** passam 5 s, **THEN** o botão mostra "Tente de novo" e nenhum pedido extra foi enviado.
- **GIVEN** um poder Insano no inventário, **WHEN** a tela Poderes mostra o cartão, **THEN** ele tem moldura entalhada invertida e 5 estrelas, além da cor.

*UI (captura em `production/qa/evidence/`):*

- **GIVEN** a tela de luta em 1080p, **WHEN** se mede, **THEN** o HUD fixo cobre no máximo 15% e o retângulo central está livre.
- **GIVEN** cada tela (Poderes, Roleta, Detalhes, Mercador, Mestre, Mapa, Opções, Carregamento), **WHEN** aberta, **THEN** há uma captura retida.
- **GIVEN** 5 playtesters novos, **WHEN** pedidos para equipar um poder e achar as chances da roleta, **THEN** pelo menos 4 conseguem em menos de 30 s cada.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Fonte do jogo (personalidade, licença) | Arte / art bible Seção 7 | Pré-produção |
| Layout no celular | Controles de celular | Vertical Slice |
| Minimapa ou só o mapa grande | Playtest | Pré-produção |
