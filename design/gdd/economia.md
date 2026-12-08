# Economia

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 2 (Sorte abre, treino fecha): tudo que se compra também se ganha jogando
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

A Economia define de onde vêm e para onde vão os recursos do jogo: **MultiChips**, **Fragmentos de Poder**, **Fragmentos de mundo** e **poções**. Ela inclui o evento de **Fragmento no mapa** (aparece num ponto aleatório e quem chegar primeiro pega) e a **loja de MultiChips** do NPC Mercador. O alvo é dar a um jogador gratuito cerca de **4 a 5 Fragmentos por hora** (um Lendário ou melhor a cada 3–4 horas), de um jeito que a sorte venha jogando, nunca de ficar parado.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Roleta de Fragmentos`, `Inimigos e IA`, `Dados do jogador e salvamento`

## Overview

O jogador ganha recursos lutando (inimigos e chefes), cumprindo missões dos NPCs, pegando Fragmentos que aparecem no mapa e liberando poderes repetidos. Gasta MultiChips no Mercador (Fragmentos e poções), no Despertar dos poderes e, no futuro, em outras coisas. Fragmentos de mundo vêm do mundo de cada estilo (inimigos e missões dali) e sorteiam só aquele estilo; Fragmentos de Poder vêm de chefes, do mapa e do Mercador e sorteiam qualquer estilo. Nada cai para quem não está lutando (anti-pilar: sem AFK farm). No MVP não existe compra por Robux nem troca entre jogadores, então todo o fluxo é controlado aqui.

*Escolhas de enquadramento (modo guided): dados + efeito no jogador; sem ADR; Player Fantasy não escrito (opcional no nível standard). Moeda do jogo: **MultiChip** (nome e esboço do Renan, 2026-12-08: losango de bordas curvas com linhas internas; `design/art/concepts/multichip-esboco-renan.png`).*

## Detailed Design

### Core Rules

**Recursos**

| Recurso | Para que serve | Guardado em |
|---|---|---|
| MultiChips | Comprar no Mercador, pagar o Despertar | `currency` |
| Fragmento de Poder | Rolar qualquer estilo | `fragments.poder` (+ `_pago`, VS) |
| Fragmento de mundo | Rolar só o estilo daquele mundo | `fragments.mundo_<estilo>` |
| Poção de sorte | +10% relativo em Raro+ por 15 min (Roleta) | `potions` |
| Poção de XP | 2× XP de personagem e de poder por 15 min | `potions` |

**Fontes (faucets)**

1. **Inimigos comuns** (por abate com crédito, Combate regra 16):

| Tipo | MultiChips | XP personagem | Chance de Fragmento de mundo |
|---|---|---|---|
| Capanga | 10 | 12 | 0,4% |
| Arremessador | 9 | 10 | 0,4% |
| Brutamontes | 25 | 30 | 1,0% |
| Brutamontes Elite (mini-chefe de missão, [chefes.md](chefes.md)) | 75 | 90 | 3,0% |

2. **Chefe da área** (por abate com crédito): 500 MultiChips, 300 XP, **1 Fragmento de Poder garantido**, 10% de chance de Poção de sorte. Limite: o Fragmento garantido só vale 1 vez a cada `bossFragmentCooldown` (20 min) por jogador; depois disso o chefe dá só MultiChips e XP.
3. **Missões dos NPCs** (Missões e NPC): cada missão dá MultiChips (100–250) e XP; **a cada 2 missões** a recompensa inclui 1 Fragmento, alternando entre Fragmento de mundo e Fragmento de Poder (decisão do Renan: os NPCs dão os dois tipos); nas outras missões as MultiChips são +50% (ver fórmula 1 para o porquê). Missões não se repetem rápido (ver Missões).
4. **Fragmento no mapa** (regra 9).
5. **Liberar poder** (Roleta, regra 14): Comum 100, Raro 250, Épico 600, Lendário 1.500, Insano 4.000 MultiChips.
6. **Entrada:** jogador novo começa com 1 Fragmento de Poder (onboarding) e 0 MultiChips.

**Gastos (sinks)**

7. **Mercador** (NPC na área inicial), estoque fixo no MVP (a loja rotativa entra no Vertical Slice):

| Item | Preço | Limite |
|---|---|---|
| Fragmento de Poder | 3.000 MultiChips | 3 por dia (renova à meia-noite de Brasília) |
| Poção de sorte (15 min) | 1.500 MultiChips | 2 por dia |
| Poção de XP (15 min) | 800 MultiChips | 2 por dia (decisão do Renan, 2026-12-08: sem limite ela virava a escolha óbvia e cortava pela metade os tempos de nível e Despertar) |

8. **Despertar** (Treino e Despertar): custo em MultiChips definido lá; alvo de referência **5.000 MultiChips** para o primeiro Despertar de um poder.

**Fragmento no mapa**

9. A cada `mapSpawnInterval` (aleatório entre 8 e 12 min por servidor), um **Fragmento de Poder** brilhante aparece num dos pontos de aparição da área (lista da Área e mundo), escolhido ao acaso entre os que não têm jogador a menos de 30 studs. Todo o servidor recebe o aviso "Um Fragmento de Poder caiu perto de [nome do lugar]!" e um feixe de luz sobe do ponto (visível de longe).
10. **Pegar:** segurar F por `pickupChannel` (1,5 s) a até 8 studs. Levar dano interrompe. Quem completar primeiro pega (Rede e validação: o servidor decide). Os outros veem "Alguém pegou primeiro!".
11. O Fragmento some se ninguém pegar em `mapSpawnLifetime` (3 min).
12. Precisa ter causado dano a um inimigo nos últimos 5 min para conseguir pegar (evita contas paradas esperando no ponto).

**Regras gerais**

13. **Sem luta, sem recompensa:** inimigos só dão recompensa a quem tem crédito (Combate); Fragmento do mapa exige a regra 12.
14. **Tudo que se compra por Robux (Vertical Slice) também se ganha jogando** (concept, Monetization). Itens pagos nunca dão algo que não exista grátis.
15. Todos os números desta página são dados (tabelas), lidos pelo servidor.

### States and Transitions

Evento de Fragmento no mapa (por servidor):

| Estado | Vai para |
|---|---|
| Esperando (8–12 min) | Ativo (aparece, aviso enviado) |
| Ativo | Sendo pego (alguém segurando F), Esperando (sumiu após 3 min) |
| Sendo pego (1,5 s) | Esperando (pego), Ativo (interrompido) |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Combate | Evento de abate com lista de crédito |
| Inimigos e IA, Chefes | Tabelas de recompensa por tipo |
| Missões e NPC | Recompensas das missões |
| Roleta de Fragmentos | Usa Fragmentos e poções; valor de Liberar |
| Treino e Despertar | Custo do Despertar; poção de XP |
| Dados do jogador | Toda mudança por funções (ex.: `addCurrency`, `spendFragment`) |
| Rede e validação | `PickUpFragment` e compra no Mercador conferidos no servidor |
| Área e mundo | Pontos de aparição do Fragmento e nomes de lugares |
| HUD | MultiChips, Fragmentos, poções ativas, aviso do mapa |
| Loja (VS), Loja rotativa (VS) | Usarão estas mesmas tabelas |

## Formulas

**1. Fragmentos por hora (jogador gratuito, ativo)**

The fragments_per_hour formula is defined as:

`F/h = kills/h × dropChance + missions/h × 1 + bossKills/h × 1 + mapPickups/h + shopBuys/h`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| kills/h | float | 150–300 | calculated (playtest) | Abates com crédito por hora (~4 por minuto com caminhada) |
| dropChance | float | média ~0,5% | data file | Chance média ponderada pelos tipos |
| missions/h | float | 3–6 | Missões e NPC | Missões concluídas por hora |
| bossKills/h | float | 0–3 (limitado a 3 Fragmentos/h pelo cooldown de 20 min) | calculated | Abates de chefe que dão Fragmento |
| mapPickups/h | float | 0–1 | calculated | ~6 eventos/h divididos entre os jogadores ativos |
| shopBuys/h | float | 0–1 | calculated | Limitado a 3 por dia |

**Output Range:** jogador médio (240 abates, 4 missões, 1 chefe, 0,4 do mapa, 0,5 da loja) ≈ 1,2 + 4 + 1 + 0,4 + 0,5 ≈ **7,1/h**. *Isso ficou acima do alvo de 4–5/h*, então o desenho final usa **missões dando Fragmento a cada 2 missões** (alternando com MultiChips extras): 1,2 + 2 + 1 + 0,4 + 0,5 ≈ **5,1/h**. Mínimo (só inimigos, sem missão) ≈ 1,2/h; máximo prático (chefe a cada 20 min, missões rápidas) ≈ 7/h.
**Example:** 5 Fragmentos/h → 1 Lendário+ a cada ~16 rolagens (Roleta, fórmula 4) ≈ **3,2 horas** de jogo, dentro do alvo de 3–5 h.

**2. MultiChips por hora e equilíbrio com os gastos**

The coins_per_hour formula is defined as:

`C/h = Σ (kills/h(tipo) × coins(tipo)) + missions/h × missionCoins + bossKills/h × 500 + liberações/h × releaseValue`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| coins(tipo) | int | 9–25 | data file | MultiChips por abate |
| missionCoins | int | 100–250 (média 175) | data file (Missões) | MultiChips por missão |
| releaseValue | int | 100–4.000 | data file | Liberar poder |
| liberações/h | float | ~3 | calculated | Jogador libera ~60% do que rola (quase tudo Comum/Raro) |

**Output Range:** jogador médio ≈ 240 × 12 + 4 × 219 + 1 × 500 + 3 × 160 ≈ 2.880 + 876 + 500 + 480 ≈ **4.740 MultiChips/h**. (Por missão: média 175, mas metade das missões paga +50% por não dar Fragmento, então a média real é 175 × 1,25 ≈ 219.)
**Gastos de referência:** 3 Fragmentos/dia = 9.000; 1º Despertar = 5.000; poções 800–1.500 (até 2 de cada por dia). Um jogador de 1 h por dia junta ~4.700 e precisa escolher entre Fragmento e Despertar (decisão interessante); um jogador de 3 h por dia (~14.200) consegue as duas. Sem troca e sem compra por Robux no MVP, não há inflação de mercado; as MultiChips acumulam só para quem não gasta, o que é aceitável.

**3. Chance de pegar o Fragmento do mapa**

The map_pickup_share formula is defined as:

`mapPickups/h ≈ (60 / mapSpawnIntervalMédio) × (1 / jogadoresAtivosPerto)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| mapSpawnIntervalMédio | float | 10 min | data file | Média entre 8 e 12 |
| jogadoresAtivosPerto | int | 1–15 | calculated | Quem disputa |

**Output Range:** 6 eventos/h no servidor; com 15 jogadores disputando ≈ 0,4/h por jogador; sozinho, até 6/h (servidor vazio: aceitável e raro; ver Edge Cases).
**Example:** servidor com 8 jogadores ativos: 6 / 8 = 0,75/h.

## Edge Cases

- **If o servidor tem 1 jogador só**: ele pega todos os Fragmentos do mapa (até 6/h). Para não virar exploração com servidor privado, em **servidores privados** (Alpha) o evento do mapa fica desligado ou com intervalo dobrado.
- **If dois jogadores completam os 1,5 s no mesmo frame**: vale o primeiro processado pelo servidor.
- **If o jogador que está pegando morre ou leva dano**: o progresso zera.
- **If o Fragmento aparece num ponto e todos os pontos têm jogador perto**: escolhe o ponto com menos jogadores.
- **If o jogador já comprou 3 Fragmentos hoje**: o botão mostra "Volte amanhã (renova à meia-noite)".
- **If a meia-noite passa com o jogador online**: o limite diário renova na hora para ele (relógio do servidor em horário de Brasília).
- **If MultiChips chegam a um número muito grande**: teto de `currencyCap` 10.000.000; acima disso as MultiChips extras não entram e aparece aviso (previne números absurdos por bug).
- **If uma recompensa falha ao gravar**: segue Dados do jogador (fica em memória e regrava).
- **If o jogador mata inimigos de nível muito abaixo do dele**: no MVP só há uma área, então não se aplica; áreas futuras reduzem a recompensa de áreas antigas (Alpha).
- **If uma conta "estaciona" perto de um ponto de aparição sem lutar**: não consegue pegar (regra 12).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Roleta de Fragmentos | Forte | Usa os Fragmentos; ritmo alvo ([roleta-de-fragmentos.md](roleta-de-fragmentos.md) fórmula 4) |
| Inimigos e IA | Forte | Tipos e abates ([inimigos-e-ia.md](inimigos-e-ia.md)) |
| Dados do jogador e salvamento | Forte | Guarda tudo ([dados-do-jogador.md](dados-do-jogador.md)) |
| Combate | Forte | Crédito do abate ([combate.md](combate.md)) |

**Dependem deste sistema:** Missões e NPC, Treino e Despertar (custo), Missões diárias e semanais, Loja e monetização, Loja de Fragmentos rotativa, Eventos sazonais.

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| Alvo de Fragmentos/h | ~5 | 3–7 | Roleta banal, raros perdem valor | Frustração (risco do concept) |
| Chance de Fragmento por inimigo | 0,4% / 1,0% | 0,2–1% | Farm de inimigo vira o único jeito | Lutar não dá esperança |
| Fragmento por missão | a cada 2 | 1–3 | Missão vira farm | NPC sem graça |
| bossFragmentCooldown | 20 min | 10–40 | — | Farm de chefe |
| Preço do Fragmento no Mercador / limite | 3.000 / 3 por dia | 2.000–5.000 / 1–5 | MultiChips sem uso | MultiChips compram sorte demais |
| mapSpawnInterval | 8–12 min | 5–20 | Evento esquecido | Evento banal |
| pickupChannel | 1,5 s | 1–3 s | Frustrante | Sem disputa |
| releaseValue | 100 a 4.000 | — | Liberar vira farm | Ninguém libera |

*Interações:* Fragmentos/h e as chances da Roleta (fórmula 4 de lá) decidem quanto tempo leva um Lendário; custo do Despertar e MultiChips/h decidem quanto tempo leva despertar.

## Visual/Audio Requirements

Fragmento de Poder no mapa: cristal flutuante girando, com feixe de luz branca subindo ao céu (visível em toda a área) e um som de "chamado" ao aparecer; a barra de 1,5 s aparece sobre quem está pegando. Fragmento de mundo tem a cor do estilo do mundo. MultiChips voam para o jogador ao matar um inimigo. Nenhum vermelho.

## Game Feel

O aviso do Fragmento no mapa deve fazer o servidor inteiro correr ("corre!"): som claro, texto grande por 3 s, feixe visível. A disputa nos 1,5 s é o momento clipável ("peguei por 1 segundo").

## UI Requirements

Contador de MultiChips e Fragmentos (por tipo) no HUD; aviso grande do Fragmento no mapa; barra de 1,5 s; tela do Mercador com preço, limite diário e tempo até renovar; poções ativas com tempo restante.

📌 **UX Flag — Economia**: rodar `/ux-design` para a tela do Mercador e os contadores na Pré-produção.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Ritmo de Lendário | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) fórmula 4 | ~16 rolagens |
| Valor de Liberar | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) regra 14 | Tabela da regra 5 |
| Crédito do abate | [combate.md](combate.md) regra 16 | |
| Tipos de inimigo | [inimigos-e-ia.md](inimigos-e-ia.md) | Capanga, Arremessador, Brutamontes |
| Fragmento no mapa e mundos | `design/gdd/game-concept.md` Core Mechanics 2, 6, 7 | |
| Poção fraca | `design/gdd/game-concept.md` Monetization | +10% relativo |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** um Capanga morto por um jogador com crédito, **WHEN** a recompensa é dada, **THEN** ele ganha 10 MultiChips e 12 XP.
- **GIVEN** 100.000 abates simulados de Capanga com semente fixa, **WHEN** conta Fragmentos, **THEN** fica entre 0,36% e 0,44%.
- **GIVEN** um jogador que ganhou o Fragmento do chefe há 10 min, **WHEN** mata o chefe de novo, **THEN** ganha 500 MultiChips e 300 XP, sem Fragmento.
- **GIVEN** a 2ª missão concluída do jogador, **WHEN** recebe a recompensa, **THEN** inclui 1 Fragmento; na 3ª, não inclui e as MultiChips são +50%.
- **GIVEN** 3 Fragmentos comprados hoje, **WHEN** tenta comprar o 4º, **THEN** é recusado e nada é gasto.
- **GIVEN** 2.999 MultiChips, **WHEN** tenta comprar um Fragmento, **THEN** é recusado.
- **GIVEN** liberar um Épico, **WHEN** confirma, **THEN** ganha 600 MultiChips e o poder some do inventário.
- **GIVEN** um jogador que não causou dano há 6 min, **WHEN** tenta pegar o Fragmento do mapa, **THEN** é recusado com aviso.
- **GIVEN** um jogador segurando F há 1,0 s, **WHEN** leva dano, **THEN** o progresso zera.

*Playtest (com métricas):*

- **GIVEN** 5 playtesters jogando 1 h cada, **WHEN** conta os Fragmentos ganhos, **THEN** a média fica entre 3,5 e 6,5 por hora.
- **GIVEN** um servidor com 6+ jogadores, **WHEN** o Fragmento do mapa aparece, **THEN** pelo menos 2 jogadores vão até ele em 30 s (o evento chama atenção).

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Cor do MultiChip (o esboço usa ciano, perto da cor do Espírito #22E3D0) | Renan / art bible | Antes da arte do HUD |
| ~~Custo final do Despertar~~ | Resolvido: 5.000 MultiChips ([treino-e-despertar.md](treino-e-despertar.md), regra 6) | — |
| Preços em Robux (Fragmentos, poções) | Loja e monetização | Vertical Slice |
| Ritmo real de abates por hora | Playtest | Depois do primeiro build jogável |
| Fragmento do mapa em servidor privado | Servidores privados | Alpha |
