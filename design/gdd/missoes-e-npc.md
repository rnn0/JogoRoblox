# Missões e NPC

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 4 (Homenagem, não cópia), Pilar 3 (Luta que exige mão)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Os NPCs da Baía Serena dão missões curtas com tom de anime. Cada NPC de bairro tem uma **história de 4 missões** que ensina o jogo e apresenta o vilão; depois dela, ele passa a oferecer **contratos** repetíveis. As missões são a principal fonte de Fragmentos de mundo e dão o ritmo de "mais uma missão" do loop de 5 minutos. O Mestre dá a missão de boas-vindas e a Prova do Despertar.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Inimigos e IA`, `Economia`, `Área 1 e mundo`, `Dados do jogador`

## Overview

O jogador fala com um NPC (tecla F: o aviso aparece a 8 studs e o servidor aceita até 12), lê 2 ou 3 falas curtas e aceita a missão. Ela aparece no canto da tela com o objetivo e uma seta até a zona. Os objetivos são simples e de luta: derrotar inimigos, pegar itens que eles derrubam, ir a um lugar, vencer um Brutamontes Elite ou o chefe. Ao terminar, volta ao NPC para receber a recompensa (MultiChips, XP e, a cada 2 missões, um Fragmento). As histórias dos 3 NPCs (Duda Topete no Calçadão, Inspetora Lina no Porto Velho, Professor Aldo no Morro do Farol) levam até a Mansão Vesper. Terminada a história de um NPC, ele oferece contratos sorteados, com uma espera de 10 min entre contratos, para as missões não virarem farm.

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisões tomadas por mim: 4 missões de história por NPC, contratos depois, 1 missão normal ativa por vez, entrega no NPC. Falas finais ficam para o writer; aqui só o resumo.*

## Detailed Design

### Core Rules

**Tipos de objetivo**

| Tipo | Objetivo | Como conta |
|---|---|---|
| **Derrotar** | Derrotar N inimigos de um tipo numa zona | Abate com crédito (Combate, regra 16) dentro da zona |
| **Coletar** | Pegar N itens que os inimigos da zona derrubam | Cada abate com crédito na zona tem `collectDropChance` 50% de derrubar 1 item **só para esse jogador**; pega passando por cima |
| **Explorar** | Ir a 1–3 pontos marcados | Ficar a até 8 studs do ponto (servidor confere) |
| **Técnica** | Fazer N esquivas perfeitas ou N contra-ataques | Combate confirma o evento perfeito |
| **Elite** | Vencer um Brutamontes Elite | Elite nasce para o jogador num ponto da zona (Chefes, regra 11); conta com crédito no abate |
| **Chefe** | Vencer O Colosso | Crédito no abate (Chefes, regra 8) |

**Regras gerais**

1. **Uma missão normal ativa por vez.** A Prova do Despertar e a missão de boas-vindas não ocupam esse espaço.
2. **Aceitar e entregar** no NPC, a até `npcRange` 12 studs (Rede e validação, regra 8). O progresso é contado no servidor, nunca pelo cliente.
3. **Desistir** a qualquer hora, sem custo; o progresso daquela missão se perde. A missão de história volta a ficar disponível no NPC.
4. **Recompensa** (Economia, regra 3): MultiChips e XP pela fórmula 1; a cada 2 missões concluídas (contando história e contratos, um contador só no save), 1 Fragmento, alternando **Fragmento do Espírito** (mundo) e **Fragmento de Poder**, começando pelo de mundo. Nas outras, +50% de MultiChips.
5. **XP de missão** também vale como XP de maestria do poder ativo **na hora da entrega** (Treino e Despertar, regra 2).
6. **Em grupo:** não há grupo formal no MVP. Cada jogador conta o próprio progresso; abates em que vários têm crédito contam para todos eles. Itens de Coletar caem separados para cada um.

**Missão de boas-vindas** (Mestre Orvalho, primeira coisa que o jogador vê)

7. "**O Despertar começa**": falar com o Mestre → ele apresenta o Fragmento de Poder do onboarding, que o jogador já tem desde que o registro foi criado (Dados do jogador, regra 9; não é um 2º Fragmento) → rolar → falar com o Duda. Recompensa: 50 MultiChips. Não conta para o contador da regra 4. Leva ~1 min e coloca o jogador com um poder na mão antes do primeiro inimigo (concept: primeiros 10 min).

**Histórias** (níveis sugeridos de Área 1 e mundo; cada NPC abre num nível mínimo, sem depender dos outros)

| NPC (zona) | Abre | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| **Duda Topete** (Calçadão) | nível 1 | Derrotar 5 Capangas ("Tem gente folgada no Calçadão") | Coletar 4 caixas roubadas | Técnica: 3 esquivas perfeitas ("Luta de verdade é no tempo certo") | Elite: o líder da gangue do Calçadão |
| **Inspetora Lina** (Porto Velho) | nível 4 | Derrotar 6 Arremessadores | Explorar 3 pistas no porto (marcas de um Espírito estranho) | Coletar 5 documentos | Elite: o capataz do porto, que trabalha para o Barão |
| **Professor Aldo** (Morro do Farol) | nível 8 | Derrotar 4 Brutamontes | Coletar 5 amostras de energia | Explorar o mirante do Farol (de lá se vê a Mansão) | **Chefe: O Colosso** ("O Barão Vesper precisa ser parado") |

8. **Fio da história:** cada cadeia termina com uma pista sobre o Barão Vesper; a do Aldo termina no chefe. Depois do Colosso, o Barão fala da sacada: "Interessante… volte quando for digno." (gancho para a luta contra ele no futuro).
9. **Técnica ensina sem punir:** a missão de esquivas perfeitas só conta esquivas perfeitas reais; o Duda repete a dica ("esquive quando o vermelho estiver quase cheio") a cada 60 s sem progresso.

**Contratos** (depois de terminar a história do NPC)

10. Cada NPC sorteia 1 contrato do seu **conjunto** (tipos Derrotar, Coletar, Elite e, só no Aldo, Chefe), com os números da fórmula 2.
11. **Espera:** depois de entregar um contrato, o jogador espera `contractCooldown` 10 min para pegar outro (de qualquer NPC). Histórias não têm espera.
12. Contrato recusado não muda nada; o NPC sorteia outro na próxima conversa (se não houver espera).

**Prova do Despertar** (Treino e Despertar, regra 5)

13. Dada pelo Mestre quando um poder chega à maestria 10. Objetivo tipo Chefe com a condição "golpe final com [poder] ativo". Pode haver uma Prova por poder; fica guardada até ser cumprida.

**NPCs**

14. Cada NPC tem: nome, frase de apresentação, ícone sobre a cabeça (! = missão nova, ? = pronta para entregar, relógio = em espera) e um modelo com silhueta própria (arquétipo, sem roupa ou pose de personagem oficial; Pilar 4).
15. Falas: 2 ou 3 balões curtos por missão, tom de anime leve e humor; nenhuma frase copiada de anime.

### States and Transitions

| Estado da missão | Vai para | Quando |
|---|---|---|
| Bloqueada | Disponível | Nível mínimo do NPC; missão anterior da cadeia concluída |
| Disponível | Ativa | Jogador aceita (não tem outra normal ativa) |
| Ativa | Pronta | Objetivo cumprido |
| Ativa | Disponível | Jogador desiste |
| Pronta | Concluída | Entrega no NPC (recompensa, gravação importante no save) |
| Contrato concluído | Espera | 10 min até o próximo |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Inimigos e IA, Chefes | Abates com crédito, Elite por missão, Colosso |
| Combate | Eventos de esquiva perfeita e contra-ataque (Técnica); crédito |
| Economia | Recompensas, contador de Fragmento, Fragmento do onboarding |
| Treino e Despertar | Prova do Despertar; XP de maestria na entrega |
| Nível e espaços | Nível mínimo dos NPCs; XP |
| Área 1 e mundo | NPCs, zonas, pontos de Explorar e do Elite |
| Dados do jogador | `quests`: missão ativa, progresso, concluídas, contador, espera |
| Rede e validação | Aceitar/entregar pelo remote `Quest`, distância no servidor |
| HUD | Painel da missão, seta, ícones sobre os NPCs, balões |

## Formulas

**1. Recompensa da missão**

The quest_reward formula is defined as:

`coins = questCoinsBase + questCoinsPerTier × tier` (× 1,5 quando não dá Fragmento)
`xp = questXpBase + questXpPerTier × tier`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| tier | int | 0–3 | data file | 0 Calçadão, 1 Porto, 2 Morro, 3 Chefe |
| questCoinsBase / PerTier | int | 100 / 50 | data file | MultiChips |
| questXpBase / PerTier | int | 90 / 40 | data file | XP |

**Output Range:** MultiChips 100–250 (150–375 sem Fragmento); XP 90–210. Média do jogador médio (tiers 1–2) ≈ 175 MultiChips e ~150 XP. ✓ Economia (`missionCoins` média 175) e Nível (~150 XP por missão).
**Example:** contrato do Porto (tier 1) sem Fragmento: 150 × 1,5 = 225 MultiChips e 130 XP.

**2. Tamanho de um contrato**

The quest_size formula is defined as:

`N = round(questTargetMinutes × 60 / (ttkEnemy + travelBetween))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| questTargetMinutes | float | 4 | data file | Duração alvo da parte de luta |
| ttkEnemy | float | 3 (Capanga), 2 (Arremessador), 8 (Brutamontes) | Combate fórmula 4 | Tempo para derrotar |
| travelBetween | float | 5 | Área 1 e mundo | Andar até o próximo inimigo |

**Output Range:** Derrotar Capangas 30, Arremessadores 34, Brutamontes 18. Coletar = N / 2 itens (chance 50%).
**Example:** contrato de Capangas: 30 × 8 s = 4 min + ~1 min de ida e volta = ~5 min por contrato.

**3. Missões por hora (confere com a Economia)**

`missions/h = 60 / (questMinutes + contractCooldown)` depois das histórias. Com 5 + 10 min = **4 por hora**. ✓ Economia (`missions/h` 3–6, usado 4).
Durante as histórias (sem espera, ~12 missões nas primeiras 2–3 h) o ritmo chega a ~6/h, dando ~1 Fragmento a mais por hora no começo. É de propósito: as primeiras horas são as que seguram o jogador novo.

## Edge Cases

- **If o jogador sai com uma missão ativa**: o progresso fica salvo e continua na próxima sessão.
- **If o Elite da missão é derrotado por outros jogadores sem crédito dele**: o Elite renasce para ele 30 s depois.
- **If o jogador desiste de uma missão Elite com o Elite vivo**: o Elite some em 5 s (sem recompensa para ninguém).
- **If o jogador deixa de pegar um item de Coletar**: some em 30 s; outro cai no próximo abate (50%).
- **If o jogador entrega uma missão e a gravação falha**: a recompensa já está na memória e entra na próxima gravação (Dados do jogador, regras de gravação); a missão não fica "pronta" de novo.
- **If o jogador cumpre a Técnica fazendo esquivas perfeitas em inimigos da praça**: impossível; não há inimigos na praça.
- **If o jogador nível 1 aceita uma missão do Porto**: não pode; a Lina abre no nível 4 e diz "Volte quando estiver mais forte (nível 4)".
- **If o contador de Fragmento está em 1 e o jogador desiste**: o contador não muda (só missão concluída conta).
- **If dois jogadores tentam a mesma Prova juntos com poderes diferentes**: cada um cumpre a própria se o golpe final for dado com o poder certo; só um pode dar o golpe final, então o outro tenta de novo no próximo renascer (3 min).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Inimigos e IA | Forte | Abates, tipos ([inimigos-e-ia.md](inimigos-e-ia.md)) |
| Chefes | Forte | Elite e Colosso ([chefes.md](chefes.md)) |
| Combate | Forte | Crédito, eventos perfeitos ([combate.md](combate.md)) |
| Economia | Forte | Recompensas ([economia.md](economia.md)) |
| Área 1 e mundo | Forte | NPCs, zonas, pontos ([area-1-e-mundo.md](area-1-e-mundo.md)) |
| Nível e espaços | Forte | Nível mínimo, XP ([nivel-e-espacos.md](nivel-e-espacos.md)) |
| Dados do jogador | Forte | `quests` ([dados-do-jogador.md](dados-do-jogador.md)) |
| Treino e Despertar | Suave | Prova ([treino-e-despertar.md](treino-e-despertar.md)) |

**Dependem deste sistema:** Missões diárias e semanais (Vertical Slice), Tutorial e primeiros minutos (Vertical Slice), HUD e interface.

*Campos novos em `quests` (Dados do jogador):* `active` (id, progresso), `completed` (ids), `rewardCounter`, `contractReadyAt`, `trials` (Provas por `powerId`).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| contractCooldown | 10 min | 5–20 | Sem missão para fazer | Fragmento demais por hora |
| questTargetMinutes | 4 | 3–8 | Missão cansa | Missão some rápido |
| collectDropChance | 50% | 30–100% | — | Coletar vira azar |
| questCoins / Xp (base, por tier) | 100/50, 90/40 | ±30% | Inflação | Missão não vale |
| Missões por NPC na história | 4 | 3–6 | Começo lento | NPC sem história |
| Nível mínimo Lina / Aldo | 4 / 8 | 3–6 / 6–10 | Muro de nível | Jogador apanha no Morro |

## Visual/Audio Requirements

Ícones sobre os NPCs (!, ?, relógio) em branco com contorno escuro (nunca vermelho). Item de Coletar brilhando na cor neutra da UI. Som curto e alegre ao completar o objetivo e um "fanfarra curta" ao entregar.

## Game Feel

Pegar e entregar missão deve levar menos de 5 s de conversa (balões avançam com F ou clique). A recompensa aparece voando do NPC para o jogador.

## UI Requirements

Balões de fala; painel da missão (objetivo e contagem) no canto; seta até a zona; ícones sobre os NPCs; aviso "Contrato disponível em 4:32".

📌 **UX Flag — Missões e NPC**: incluir o painel de missão e os balões no `/ux-design` do HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Fragmento a cada 2 missões | [economia.md](economia.md) regra 3 | Alternando mundo e Poder |
| 4 missões por hora | [economia.md](economia.md) fórmula 1 | Contrato + espera |
| ~150 XP por missão | [nivel-e-espacos.md](nivel-e-espacos.md) fórmula 3 | Média |
| Prova do Despertar | [treino-e-despertar.md](treino-e-despertar.md) regra 5 | Missão do Mestre |
| NPCs e zonas | [area-1-e-mundo.md](area-1-e-mundo.md) regra 4 | Nomes provisórios |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** um jogador com uma missão normal ativa, **WHEN** tenta aceitar outra, **THEN** é recusado com "Termine ou desista da missão atual".
- **GIVEN** a missão "Derrotar 5 Capangas", **WHEN** o jogador tem crédito em 5 abates de Capanga no Calçadão, **THEN** a missão fica Pronta; abates fora da zona não contam.
- **GIVEN** o contador de Fragmento em 1, **WHEN** o jogador entrega uma missão tier 1, **THEN** recebe 150 MultiChips, 130 XP e 1 Fragmento do Espírito, e o contador volta a 0; a próxima dá 225 MultiChips sem Fragmento; a seguinte dá Fragmento de Poder.
- **GIVEN** o jogador entregou um contrato, **WHEN** tenta pegar outro 9 min depois, **THEN** é recusado; aos 10 min, aceita.
- **GIVEN** um pedido de entrega a 20 studs do NPC, **WHEN** o servidor confere, **THEN** é descartado.
- **GIVEN** um jogador nível 3, **WHEN** fala com a Lina, **THEN** ela não oferece missão e mostra o nível 4.
- **GIVEN** a missão Técnica, **WHEN** o jogador faz 2 esquivas normais e 3 perfeitas, **THEN** a contagem é 3/3.
- **GIVEN** jogador novo, **WHEN** termina a missão de boas-vindas, **THEN** tem 1 poder, 50 MultiChips e o contador de Fragmento em 0.

*Playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** 5 playtesters novos, **WHEN** jogam 10 min, **THEN** todos rolam o primeiro poder e concluem a 1ª missão do Duda.
- **GIVEN** 5 playtesters, **WHEN** fazem um contrato, **THEN** a duração média fica entre 4 e 7 min.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Falas finais dos NPCs | Writer / Renan | Antes da produção |
| Grupo formal (party) que divide progresso | Vertical Slice | Vertical Slice |
| Missões diárias e semanais em cima dos contratos | Missões diárias e semanais | Vertical Slice |
