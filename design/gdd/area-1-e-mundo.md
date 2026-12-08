# Área 1 e mundo

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 4 (Homenagem, não cópia), Pilar 3 (Luta que exige mão)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

A Área 1 é **Baía Serena**, uma cidade litorânea tranquila dos anos 90 onde, em segredo, pessoas despertam Espíritos Guardiões. É o mundo inspirado no anime do Espírito (decisão do Renan, 2026-12-08), feito com arquétipos e nomes próprios. Tem uma praça segura no centro, três bairros de luta com dificuldade crescente, a mansão do chefe no penhasco e um farol que serve de marco. Este documento define o mapa, as zonas, os acampamentos, os pontos de Fragmento e as regras do mundo que todas as áreas seguem.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: nenhuma (é o espaço onde os outros sistemas vivem)

## Overview

O jogador nasce na **Praça do Coreto**, onde estão o Mercador, o Mestre e os NPCs de missão, e onde nenhum inimigo entra. Saindo da praça, o mapa abre em três bairros, cada um um degrau de dificuldade: o **Calçadão** (Capangas, níveis 1–5), o **Porto Velho** (Capangas e Arremessadores, 4–10) e o **Morro do Farol** (com Brutamontes, 8–20). No alto do penhasco fica a **Mansão Vesper**, arena do chefe. O mapa é compacto (cerca de 600 × 600 studs), então dá para atravessar a pé em menos de 40 s e o MVP não precisa de corrida. Fragmentos de Poder aparecem em 12 pontos espalhados pelos bairros. O clima é o do art bible: fim de tarde quente na praça e luz mais neutra onde há luta.

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisão do Renan: Área 1 = mundo do Espírito. Decisões tomadas por mim (provisórias, podem mudar): nome Baía Serena, cenário de cidade litorânea brasileira dos anos 90 (homenagem ao clima de "cidade pacata com segredo", sem copiar lugar de anime), nomes de lugares e NPCs, sem corrida no MVP.*

## Detailed Design

### Core Rules

**Mundo e arquétipos**

1. **Tema:** cidade pacata com um segredo; gente comum que desperta Espíritos; um vilão elegante e imortal que mora na mansão do penhasco. Os arquétipos vêm do anime de inspiração; nomes, roupas, poses e lugares são originais (Pilar 4, game-concept Core Mechanic 6). Nada de recriar lugar, frase, pose ou personagem oficial.
2. **Estilo do mundo:** Espírito Guardião. O **Fragmento de mundo** daqui é o **Fragmento do Espírito** (`fragments.mundo_espirito`), que só sorteia poderes do Espírito (Roleta, fórmula 2).

**Zonas**

| Zona | Papel | Nível sugerido | Inimigos | Tamanho aprox. |
|---|---|---|---|---|
| **Praça do Coreto** | Hub seguro: nascimento, Mercador, Mestre, NPCs de missão | — | nenhum | 110 × 110 |
| **Calçadão** | Primeiras lutas, perto da praia | 1–5 | Capangas | 220 × 90 |
| **Porto Velho** | Containers e guindastes; lutas com alcance | 4–10 | Capangas + Arremessadores | 180 × 160 |
| **Morro do Farol** | Ladeiras e becos; lutas pesadas | 8–20 | Capangas + Arremessadores + Brutamontes | 200 × 180 |
| **Mansão Vesper** | Arena do chefe no penhasco | 8+ | Chefe (Chefes) | arena raio 45 |

3. **Praça segura:** inimigos não entram (é fora do `leashRange` de todos os acampamentos: a **borda** da praça fica a pelo menos 90 studs de todo acampamento). Jogadores não levam dano nela. O botão ROLAR PODER funciona em qualquer lugar fora de combate, mas a revelação fica mais bonita na praça (holofote no coreto).
4. **NPCs fixos da praça** (nomes provisórios; falas e missões em Missões e NPC):
   - **Mestre Orvalho** — mentor velho e calmo (arquétipo do veterano que ensina os novatos). Faz o Despertar (Treino e Despertar, regra 6).
   - **Seu Tonico do Empório** — o Mercador (Economia, regra 7).
   - **3 NPCs de missão**: **Duda Topete** (o delinquente do topete gigante com coração bom, ligado ao Calçadão), **Inspetora Lina** (a investigadora novata, ligada ao Porto Velho) e **Professor Aldo** (o pesquisador que estuda os Espíritos, ligado ao Morro do Farol).
5. **O vilão:** **Barão Vesper**, aristocrata elegante que não envelhece (arquétipo do vilão imortal de mansão). O chefe da área é o Espírito dele, **O Colosso** (Chefes), e o Barão aparece na arena só como presença: ele assiste da sacada e fala no rugido da Fase 2. Assim o chefe é grande e legível, e o vilão fica para uma luta futura (Vertical Slice ou Alpha).
6. **Marco:** o **Farol** no Morro, visível de qualquer ponto, com a luz girando. É a referência para se orientar (art bible, Seção 3: cada área tem um marco de silhueta única).

**Acampamentos** (Inimigos e IA, regras 9–11; `areaScale` 1,0 em toda a Área 1)

| Zona | Acampamentos | Composição de cada um | Inimigos (base) |
|---|---|---|---|
| Calçadão | 4 | 3 Capangas | 12 |
| Porto Velho | 4 | 3 Capangas + 1 Arremessador | 16 |
| Morro do Farol | 3 | 2 Capangas + 1 Arremessador + 1 Brutamontes | 12 |
| **Total** | **11** | | **40** (até 73 com escala por jogadores) |

7. Acampamentos ficam a pelo menos 35 studs uns dos outros (para não puxar dois ao mesmo tempo sem querer, já que o `aggroRange` é 40 e o alerta é por acampamento).
8. **Servidor:** `maxPlayers` 16 por servidor. A dificuldade por zona vem da composição, não do `areaScale`, que só muda entre áreas.

**Fragmentos no mapa** (Economia, regra 9)

9. **12 pontos de aparição**: 4 no Calçadão, 4 no Porto Velho, 4 no Morro do Farol, nenhum na praça nem na arena. Cada ponto fica num lugar alto ou bonito (ponta do píer, topo do container, mirante do farol) para o feixe de luz ser visto de longe e a corrida até ele virar momento.

**Regras do mundo** (valem para todas as áreas)

10. **Sem corrida no MVP:** com o mapa de ~600 studs, a pé (16 studs/s) atravessar leva ~37 s (fórmula 1). Isso resolve a pergunta aberta em Personagem e controles. Áreas maiores no futuro ganham corrida ou viagem rápida.
11. **Mar:** a praia e o porto dão para o mar. Quem cai na água é levado de volta ao ponto seguro mais próximo da orla depois de 2 s, sem dano. O mar é uma **zona de resgate**, não dá para nadar: o mar inteiro é coberto por zonas `SeaZone` e o personagem não nada ([ADR-0007](../../docs/architecture/adr-0007-vida-dano-e-abate.md), seção 5; o ADR-0004 não permite água funda no MVP).
12. **Paredes invisíveis** só na borda do mapa (penhasco e mar aberto), cobertas por cenário (morro, névoa no mar).
13. **Luz:** fim de tarde fixo no MVP (sem ciclo de dia e noite). A praça tem o céu colorido; os bairros de luta perdem ~15% de saturação; a Mansão é escurecida com luz de recorte (art bible, Seção 2).
14. **Ponto de volta:** quem morre renasce na praça (Combate: 5 s).
15. **Tamanho do mundo no servidor:** tudo carregado de uma vez no MVP (mapa pequeno); `StreamingEnabled` ligado para o celular no Vertical Slice.

### States and Transitions

O mundo não tem estados próprios no MVP (sem dia e noite, sem eventos). Os estados vivem nos sistemas: acampamentos (Inimigos e IA), chefe (Chefes), Fragmento no mapa (Economia).

### Interactions with Other Systems

| Sistema | O que a Área 1 entrega |
|---|---|
| Inimigos e IA | Acampamentos, pontos, composição, `areaScale` 1,0, obstáculos para o caminho |
| Chefes | Arena da Mansão Vesper, nome e visual do Colosso |
| Economia | 12 pontos de aparição do Fragmento; lugar do Mercador; nome do Fragmento de mundo |
| Missões e NPC | NPCs fixos e a zona ligada a cada um |
| Treino e Despertar | Lugar do Mestre (área segura para a transformação) |
| Nível e espaços | Nível sugerido por zona; `levelCap` 20 no MVP |
| Personagem e controles | Sem corrida; resgate do mar |
| Roleta | Fragmento do Espírito |
| Efeitos e sons, HUD | Música por zona, nome da zona ao entrar, mapa |

## Formulas

**1. Tempo de travessia**

The travel_time formula is defined as:

`travel_time = distance / walkSpeed`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| distance | float | 0–850 | calculated | Distância a pé entre dois pontos |
| walkSpeed | float | 16 | Personagem e controles | Velocidade a pé |

**Output Range:** borda da praça até o acampamento mais perto ≈ 90 / 16 ≈ 6 s; praça até a Mansão ≈ 380 / 16 ≈ 24 s; diagonal inteira ≈ 850 / 16 ≈ 53 s.
**Regra de projeto:** nenhum objetivo comum (acampamento da missão, Mestre, Mercador) a mais de 30 s da praça; se um mapa futuro passar disso, ele precisa de corrida ou viagem rápida.

**2. Densidade de inimigos**

The enemies_per_player formula is defined as:

`enemies_per_player = (baseEnemies + extraEnemies) / players`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseEnemies | int | 40 | este documento | Inimigos sem escala |
| extraEnemies | int | 0–33 | Inimigos e IA, regra 11 | +1 por jogador extra perto, até 3 por acampamento |
| players | int | 1–16 | calculated | Jogadores no servidor |

**Output Range:** servidor cheio (16) com escala máxima: 73 / 16 ≈ 4,6 inimigos por jogador; com renascer de 15 s, cada jogador encontra alvos sem fila. Sozinho: 40 inimigos, mais que o suficiente.
**Example (meta da Economia, 240 abates por hora por jogador):** 16 jogadores × 240 = 3.840 abates/h no servidor. 73 inimigos com ciclo de ~25 s (~10 s de luta + 15 s de renascer) dão 73 × 144 ≈ 10.500 abates/h possíveis. ✓ sobra.

**3. Custo de desempenho (regra de projeto)**

`ativosNoServidor = inimigos acordados (≤ maxAwakeEnemies 60) + chefe` ([ADR-0005](../../docs/architecture/adr-0005-orcamento-do-servidor.md)). Com 73 inimigos no máximo, se mais de 60 tiverem jogador perto, os mais longe de qualquer jogador dormem e os extras de escala param de nascer; inimigos sem jogador a 120 studs dormem (Inimigos e IA, regra 13), então na prática ficam bem menos acordados. Meta do servidor: 60 quadros/s com 16 jogadores.

## Edge Cases

- **If um inimigo persegue alguém até a praça**: ele volta ao chegar no `leashRange` (80 studs do acampamento), antes da borda da praça (90 studs).
- **If o jogador fica parado na borda da praça atacando inimigos fora dela**: ele não pode ser atacado de dentro da praça, mas os golpes dele **também não** saem da praça (área segura vale para os dois lados).
- **If o Fragmento aparece num ponto e todos os jogadores estão longe**: ele fica lá até alguém pegar ou até o próximo aparecer (Economia).
- **If o jogador cai do penhasco da Mansão**: tratado como cair no mar (volta à orla em 2 s).
- **If um jogador trava num lugar sem saída (bug de colisão)**: comando "Voltar para a praça" no menu, com 10 s de espera e só fora de combate.
- **If o servidor está cheio e todos estão no Calçadão**: a escala por jogadores cria até 3 inimigos extras por acampamento; o resto do mapa continua disponível.
- **If o jogador nível 1 vai direto ao Morro**: pode, mas os Brutamontes tiram 18% da vida por golpe (18 de 100); o nome da zona mostra o nível sugerido ao entrar.

## Dependencies

**Este sistema depende de:** nenhum (Foundation). Usa a velocidade a pé de [personagem-e-controles.md](personagem-e-controles.md) só para medir o mapa.

**Dependem deste sistema:**

| Sistema | Tipo | Interface |
|---|---|---|
| Inimigos e IA | Forte | Acampamentos e `areaScale` ([inimigos-e-ia.md](inimigos-e-ia.md)) |
| Chefes | Forte | Arena, nome e visual ([chefes.md](chefes.md)) |
| Economia | Forte | Pontos de Fragmento, Mercador ([economia.md](economia.md)) |
| Missões e NPC | Forte | NPCs e zonas ([missoes-e-npc.md](missoes-e-npc.md)) |
| Treino e Despertar | Suave | Lugar do Mestre ([treino-e-despertar.md](treino-e-despertar.md)) |
| Personagem e controles | Suave | Sem corrida ([personagem-e-controles.md](personagem-e-controles.md)) |
| Segredos do endgame (Full Vision) | Suave | Lugares escondidos no mapa |

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| Tamanho do mapa | ~600 × 600 | 400–800 sem corrida | Andar vira tédio | Bairros apertados, acampamentos se misturam |
| Acampamentos por zona | 4 / 4 / 3 | 2–6 | Servidor pesado | Fila por inimigo |
| Distância borda da praça → acampamento mais perto | 90 | ≥ 85 (leash + margem) | Primeira luta longe | Inimigo chega na praça |
| Pontos de Fragmento | 12 | 8–20 | Sempre perto de alguém | Sempre no mesmo lugar |
| maxPlayers | 16 | 10–24 | Disputa por Fragmento e lag | Servidor vazio |
| Resgate do mar | 2 s | 1–5 | — | — |

## Visual/Audio Requirements

*Lente do art-director:* cidade de blocos grandes e chanfro grosso (art bible, Seção 3), casas baixas coloridas na praça, porto em tons de ferrugem dessaturados, morro com becos e escadarias, Mansão escura com vitrais. O Farol é o ponto mais alto e mais claro. Nada de vermelho no cenário (vermelho é só perigo). Som: ondas e gaivotas na praça, guindastes no porto, vento no morro; música calma na praça e com batida nos bairros; música de chefe na Mansão.

📌 **Asset Spec** — rodar `/asset-spec system:area-1-e-mundo` para o kit de construção (casas, containers, farol, mansão).

## Game Feel

Sair da praça deve parecer "entrar no episódio". O nome da zona aparece grande ao entrar ("PORTO VELHO — nível 4–10"), como título de capítulo.

## UI Requirements

Nome da zona ao entrar; mapa com zonas, NPCs e o Fragmento ativo; aviso do Fragmento no mapa com a zona; botão "Voltar para a praça".

📌 **UX Flag — Área 1**: incluir o mapa e o título de zona no `/ux-design` do HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Área 1 = mundo do Espírito | `design/gdd/game-concept.md` Core Mechanic 6 | Decisão do Renan |
| Arquétipos com nomes próprios | `design/gdd/game-concept.md` Pilar 4 | Nada de nome trocado de letra |
| O Colosso e Barão Vesper | [chefes.md](chefes.md) | Nome e visual do chefe |
| Sem corrida | [personagem-e-controles.md](personagem-e-controles.md) Open Questions | Resolvido aqui |
| Luz e saturação | `design/art/art-bible.md` Seção 2 | Hub quente, luta neutra, chefe escuro |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** o mapa, **WHEN** se mede da borda da praça a cada acampamento, **THEN** nenhum fica a menos de 90 studs.
- **GIVEN** cada acampamento, **WHEN** se mede a distância ao mais próximo, **THEN** é pelo menos 35 studs.
- **GIVEN** o Mestre, o Mercador e cada acampamento ligado a uma missão, **WHEN** se mede o caminho a pé da praça, **THEN** nenhum passa de 30 s a 16 studs/s.
- **GIVEN** um inimigo perseguindo um jogador que entra na praça, **WHEN** o jogador fica lá, **THEN** o inimigo volta antes de entrar e o jogador não leva dano.
- **GIVEN** um jogador cai no mar, **WHEN** passam 2 s, **THEN** ele está na orla, com a mesma vida.
- **GIVEN** os 12 pontos de Fragmento, **WHEN** se lista a zona de cada um, **THEN** há 4 por bairro e nenhum na praça ou na arena.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** uma captura de cada zona, **WHEN** o Farol está fora da tela, **THEN** ele aparece ao girar a câmera de qualquer ponto do mapa.
- **GIVEN** 5 playtesters novos, **WHEN** pedidos para ir ao Porto Velho sem ajuda, **THEN** pelo menos 4 chegam em menos de 60 s.
- **GIVEN** 3 pessoas que conhecem o anime de inspiração, **WHEN** veem as capturas e os nomes, **THEN** reconhecem o "clima" mas não apontam nenhum lugar ou personagem copiado.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Nomes provisórios (Baía Serena, Barão Vesper, NPCs) | Renan | Antes da arte da área |
| Luta contra o Barão Vesper em pessoa | Vertical Slice / Alpha | Depois do MVP |
| Área 2 (mundo da Broca) | Alpha | Alpha |
| Ciclo de dia e noite | Vertical Slice | Vertical Slice |
