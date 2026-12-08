# Game Concept: Despertar Multiverso

*Created: 2026-12-08*
*Status: Draft*
*Título provisório. Nomes de estilos e poderes também são provisórios e passam pela regra "homenagem, não cópia".*

---

## Elevator Pitch

> Um RPG de ação no Roblox onde você rola poderes inspirados em animes clássicos, monta um setup de até 3 poderes e treina cada um até ele **despertar** em uma forma mais forte, para vencer chefes cada vez mais difíceis.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | RPG de ação / luta (estilo "battlegrounds") com coleção de poderes |
| **Platform** | Roblox: PC primeiro (teclado e mouse), celular em seguida; console fora do escopo inicial |
| **Target Audience** | Fãs de anime que gostam de progressão e desafio (ver Target Player Profile) |
| **Player Count** | Multiplayer em servidor compartilhado. **Foco no PvE** (missões, chefes, raides cooperativos); PvP é secundário, opcional, em arena |
| **Session Length** | 30 a 90 minutos |
| **Monetization** | Free-to-play: Developer Products, Passes, servidores privados (ver Monetization) |
| **Estimated Scope** | Lançamento (MVP + Vertical Slice): Médio (~6 meses, solo). Visão completa: Grande (12+ meses, solo, via atualizações) |
| **Comparable Titles** | Your Bizarre Adventure, The Strongest Battlegrounds, Blox Fruits (números de jogadores não pesquisados) |

---

## Core Fantasy

"O meu poder é único, e eu o treinei até virar o mais forte do servidor." O jogador vive o momento de rolar e tirar algo insano, mas também a jornada de pegar um poder comum e despertá-lo até ele competir com qualquer um.

---

## Unique Hook

É como Your Bizarre Adventure (rolar um poder com chance de vir um insano), **e também** você combina até 3 poderes de estilos de anime diferentes, e cada poder **desperta** com treino, então até um poder comum bem treinado vira uma ameaça.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Challenge** | 1 | Chefes com padrões de ataque, esquiva no tempo certo, combos |
| **Fantasy** | 2 | Ter "o seu Stand" ou "a sua Broca"; transformações de despertar |
| **Expression** | 3 | Montar o setup de 3 poderes; cosméticos de aura e cor |
| **Sensation** | 4 | Impacto forte: tela treme, números de dano, inimigo voando, som pesado |
| **Fellowship** | 5 | Chefes em grupo, mostrar poder raro, arena com amigos |
| **Discovery** | 6 | Descobrir sinergias entre estilos; Fragmentos escondidos no mapa |
| **Narrative** | 7 | Missões curtas com tom de anime; sem história longa |
| **Submission** | N/A | Não é um jogo de relaxar ou AFK |

### Key Dynamics (Emergent player behaviors)
- Jogadores testam combinações de poderes e compartilham "builds roubadas".
- Jogadores farmam chefes em grupo pela chance de Fragmento.
- Jogadores exibem poderes raros e despertos no servidor e na arena.
- Jogadores com poder comum treinam para provar que dá pra vencer sem sorte.

### Core Mechanics (Systems we build)
1. Luta em tempo real, mirando no mouse: clique = combo de M1 (4 golpes), Q/E/R = 3 habilidades por poder, Shift = esquiva com invencibilidade curta. Toda habilidade mostra claramente a área que acerta.
2. Roleta de **Fragmentos de Poder**, aberta por um botão na tela com animação de revelação: sorteia um poder com raridade (Comum, Raro, Épico, Lendário, Insano), com a % de cada resultado visível. Dois tipos de Fragmento (decisão do Renan, 2026-12-08): o **Fragmento de Poder** comum sorteia entre todos os estilos; o **Fragmento de mundo** sorteia só os poderes do estilo daquele mundo.
3. Setup de poderes: 1 espaço no início; 2º e 3º espaços liberados por nível do personagem; sinergias entre estilos.
4. Treino e despertar: cada poder ganha XP lutando e desperta em formas mais fortes.
5. Missões e chefes PvE, com arena PvP opcional.
6. **Mundos inspirados**: cada área é um mundo inspirado num anime (ligado a um estilo), com NPCs inspirados nos personagens daquele anime. Os NPCs dão missões que recompensam com Fragmentos de Poder e Fragmentos daquele mundo. (Como nomear NPCs e mapas: ver Pilar 4.)
7. **Fragmentos no mapa**: de tempos em tempos um Fragmento de Poder brilhante aparece num ponto aleatório do mundo, com aviso para o servidor todo; quem chegar primeiro pega. Sorte que se conquista jogando (Pilar 2) e momento de corrida no servidor (inspirado na fruta que aparece no mapa em jogos do gênero).
8. **Momento clipável** (regra de design, 2026-12-08): cada sistema importante tem um momento que fica bonito num clipe de 15 segundos: revelação de um Insano com aviso ao servidor, transformação curta do Despertar, câmera lenta curta no contra-ataque perfeito e no golpe final no chefe, corrida pelo Fragmento no mapa. O jogo cresce por clipes no TikTok e Shorts.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | O jogador escolhe quais poderes equipar, treinar e despertar | Core |
| **Competence** | Chefes exigem esquiva e combo; despertar mostra o progresso | Core |
| **Relatedness** | Chefes em grupo, arena, exibir poderes raros | Supporting |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers**: colecionar poderes raros, subir de nível, despertar tudo
- [ ] **Explorers**: secundário no início, **importante no endgame** (nota do Renan): descobrir sinergias secretas entre estilos, Fragmentos e segredos escondidos, despertares ocultos
- [ ] **Socializers**: secundário no início, **importante no endgame** (nota do Renan): raides em grupo, clãs ou equipes, servidores privados, mostrar setups
- [ ] **Killers/Competitors**: secundário: arena PvP opcional e, no futuro, ranking. *O foco do jogo é o PvE (Renan, 2026-12-08).*

### Flow State Design

- **Onboarding curve**: nos primeiros 10 minutos o jogador ganha um Fragmento grátis, rola o primeiro poder, aprende M1, uma habilidade e esquiva em inimigos fracos, e completa a primeira missão.
- **Difficulty scaling**: inimigos e chefes por área com nível recomendado; chefes ganham novos padrões em fases.
- **Feedback clarity**: barras de XP do personagem e de cada poder; aviso visível quando um despertar está perto.
- **Recovery from failure**: morrer volta ao ponto de respawn da área sem perder poderes; perde só o progresso da luta atual.

---

## Core Loop

### Moment-to-Moment (30 seconds)
Lutar: M1 em sequência, habilidades no Q/E/R, esquiva no Shift no momento certo. Tem que ser gostoso sozinho: impacto, números de dano, inimigo arremessado, som forte.

### Short-Term (5-15 minutes)
Pegar missão com um NPC, limpar um grupo de inimigos ou um mini-chefe, ganhar XP, dinheiro e chance de Fragmento de Poder. O "só mais uma" vem da chance de Fragmento.

### Session-Level (30-120 minutes)
Algumas missões, o chefe da área, uma rodada de roleta com os Fragmentos juntados, testar o poder novo na arena. Pontos de parada naturais depois de cada chefe; motivo para voltar: o próximo despertar ou o próximo Fragmento.

### Long-Term Progression
O nível do personagem libera o 2º e o 3º espaço de poder. Cada poder sobe de nível e desperta (o Espírito ganha nova forma; a Broca cresce). Meta: um setup de 3 poderes despertos e vencer o chefe final de cada área. Novos estilos e áreas chegam em atualizações. **Endgame:** a exploração ganha peso: sinergias secretas, áreas e chefes escondidos e despertares ocultos para quem já completou o setup. O lado social também cresce: raides que só dão pra vencer em equipe.

### Retention Hooks
- **Curiosity**: próximo despertar ainda não visto; estilos novos anunciados; no endgame, segredos e sinergias escondidas para descobrir.
- **Investment**: poderes raros e treinados que o jogador não quer perder.
- **Social**: amigos para chefes em grupo; mostrar o setup; no endgame, raides que exigem equipe.
- **Mastery**: chefes difíceis (principal); arena PvP opcional.
- **Corrida e surpresa**: Fragmentos que aparecem no mapa; loja de Fragmentos com estoque rotativo (Vertical Slice) dá motivo de voltar para conferir.
- **Divulgação**: momentos clipáveis viram vídeos curtos que trazem jogadores novos.

---

## Game Pillars

### Pillar 1: O poder é seu
Cada jogador sente que o seu setup é único.

*Design test*: entre deixar todo mundo igual ou dar mais variação, escolhemos a variação.

### Pillar 2: Sorte abre, treino fecha
A roleta dá a emoção, mas é o treino que leva ao topo.

*Design test*: entre um poder Insano ser imbatível ou um Comum desperto competir, escolhemos o Comum competir.

### Pillar 3: Luta que exige mão
Ganha quem joga melhor, não só quem tem número maior.

*Design test*: entre mais dano automático ou mais espaço para esquiva e combo, escolhemos a habilidade.

### Pillar 4: Homenagem, não cópia
O fã reconhece a inspiração, mas tudo tem nome e visual próprios.

*Design test*: se um nome ou visual lembra demais o original, muda.

*Mundos e NPCs (decisão do Renan, 2026-12-08)*: NPCs e mapas inspirados nos animes são **arquétipos com nome próprio**. O fã reconhece pelo visual, pose e papel, mas o nome é nosso e o mapa é um cenário inspirado (ex.: cidade costeira dos anos 80), nunca a recriação de um lugar do anime. Nome com letra trocada não vale.

*Nota do Renan (2026-12-08): os pilares podem ser flexibilizados num futuro distante.*

### Anti-Pillars (What This Game Is NOT)

- **NOT pay-to-win**: não vendemos poder, nível ou dano direto por Robux; quebraria o pilar 2.
- **NOT IP oficial**: nada de nomes, personagens, arte ou falas oficiais de anime; quebraria o pilar 4 e arrisca remoção por DMCA.
- **NOT muitos estilos no lançamento**: no máximo 2; balanceamento ruim quebraria os pilares 1 e 3.
- **NOT AFK farm / clique automático**: quebraria o pilar 3.
- **NOT tower defense ou simulador**: fora do gosto e da proposta.

---

## Monetization

Tudo que se compra também pode ser conseguido jogando. Fonte das opções: [Roblox monetization](https://create.roblox.com/docs/production/monetization).

- **Developer Products**: pacotes de Fragmentos de Poder; poções de sorte e de XP por tempo; re-rolar atributo de um poder. A roleta paga mostra a % de cada resultado e trata jogadores com itens aleatórios pagos restritos via `PolicyService` ([regra de itens aleatórios pagos](https://create.roblox.com/docs/production/monetization/paid-random-items)). Poções de sorte mostram numericamente o efeito e atualizam a % exibida. **Decisão (Renan, 2026-12-08):** poções de sorte pagas existem, mas **fracas** (bônus pequeno, ex.: +10% relativo na chance de raro) e as mesmas poções também caem jogando, para não quebrar o pilar 2.
- **Passes**: armazenamento extra de poderes; roleta mais rápida ou com animação especial; cosméticos (aura, cor do Espírito, efeito da Broca); XP 2x permanente.
- **Servidores privados**: mensalidade em Robux para jogar com amigos.
- **Depois do lançamento**: assinatura mensal (bônus diário de Fragmentos); ganhos do Roblox Plus.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Your Bizarre Adventure (Roblox) | Rolar um poder por item, com chance de vir um insano | Nomes próprios; treino e despertar valorizam poderes comuns; setup de 3 | Valida a emoção da roleta, que o Renan viveu |
| The Strongest Battlegrounds (Roblox) | Luta rápida e estilosa; personagens reconhecíveis com nomes-arquétipo ("The Strongest Hero") | RPG com progressão e PvE, não só arena | Modelo de nomes que evita cópia ([fonte](https://rblxguide.com/pt/games/the-strongest-battlegrounds/updates/character-real-names)) |
| Jogos de Dragon Ball no Roblox | Lutar para ficar mais forte; transformações | O despertar é por poder, não só do personagem | A fantasia de "ir do zero à forma final" |
| Jogo antigo de setups de anime (nome não lembrado) | Misturar poderes de animes diferentes | Lançar com 2 estilos e crescer por atualizações | Foi o que "explodiu a mente" do Renan |

**Non-game inspirations**: animes clássicos como JoJo (espíritos lutadores), Gurren Lagann (broca espiral, crescer sem limite), Full Metal Alchemist (alquimia, futuro estilo), Bakugan (esferas elementais, futuro estilo), Dragon Ball (Ki e transformações, futuro estilo). Inspiração de tema apenas; nada copiado.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | Público do Roblox interessado em anime (idade não pesquisada) |
| **Gaming experience** | Mid-core |
| **Time availability** | Sessões de 30 a 90 minutos, mais no fim de semana |
| **Platform preference** | PC, depois celular |
| **Current games they play** | Your Bizarre Adventure, The Strongest Battlegrounds |
| **What they're looking for** | Poder raro para exibir e progressão que recompensa habilidade |
| **What would turn them away** | Pay-to-win, luta lenta, ficar preso por falta de sorte |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Roblox (Luau `--!strict`, Rojo); já configurado |
| **Key Technical Challenges** | Detecção de acerto responsiva com latência (servidor autoritativo + feedback no cliente); salvar progresso com DataStores sem perda; validar compras e roleta no servidor contra exploits |
| **Art Style** | 3D estilizado, low-poly com cores fortes e efeitos de anime |
| **Art Pipeline Complexity** | Médio: modelos simples + muitos efeitos de partículas e animações |
| **Audio Needs** | Moderado: sons de impacto fortes, música de chefe |
| **Networking** | Cliente-servidor (servidores do Roblox) |
| **Content Volume** | MVP: 1 área, 3 inimigos, 1 chefe, 2 estilos com ~4 poderes cada |
| **Procedural Systems** | Nenhum além da roleta |

### Visual Identity Anchor (provisório)
*Revisão do diretor de arte pulada no modo enxuto; `/art-bible` refina.*
- **Direção**: "Anime de impacto": formas simples, efeitos exagerados.
- **Regra visual**: o personagem é simples; o poder é o que brilha.
- **Princípios**: (1) cada estilo tem uma cor e uma forma próprias (Espírito: silhueta humanoide translúcida; Broca: espirais e verde-energia), *teste: dá pra saber o estilo pela silhueta?*; (2) raridade se lê pela aura, *teste: dá pra ver a raridade de longe?*; (3) impacto vale mais que detalhe, *teste: o golpe parece forte sem som?*
- **Cores**: fundos dessaturados; poderes saturados e brilhantes; raridades com cores fixas (cinza, azul royal, roxo, ouro-âmbar e "Prisma Negro" para Insano). Vermelho é reservado para perigo. Versão final no [art bible](../art/art-bible.md).

---

## Risks and Open Questions

### Design Risks
- Balancear poderes para um Comum desperto competir com um Insano.
- A sorte frustrar quem não tira raro (mitigação: Fragmentos frequentes jogando, despertar).

### Technical Risks
- Acerto de golpe rápido com vários jogadores e lag.
- Perda de dados de progresso; exploits na roleta e nas compras.

### Market Risks
- Gênero de luta de anime é lotado no Roblox; o diferencial precisa aparecer no primeiro minuto (não pesquisado).
- Remoção por DMCA se algo ficar parecido demais com o original ([diretrizes DMCA do Roblox](https://create.roblox.com/docs/production/publishing/dmca-guidelines)).

### Scope Risks
- Primeiro jogo do desenvolvedor, solo, ~6 meses.
- Animações e efeitos de cada poder custam mais tempo que o código.

### Open Questions
- A luta é divertida sozinha? Responder com um protótipo de luta.
- Quantos Fragmentos por hora mantêm a roleta empolgante sem ficar banal? Responder com testes e economia (`/design-system`).
- Que sinergias entre Espírito Guardião e Broca Espiral existem? Definir no GDD dos estilos.

---

## MVP Definition

**Core hypothesis**: Jogadores acham o ciclo "lutar → ganhar Fragmento → rolar poder → treinar e despertar" divertido por sessões de 30+ minutos.

**Required for MVP**:
1. Luta: M1 em combo, 3 habilidades (Q/E/R), esquiva (Shift), mira no mouse, área de acerto visível.
2. 2 estilos (Espírito Guardião, Broca Espiral), 2 a 3 poderes cada (cada poder com 3 habilidades), de Comum a Insano.
3. Roleta de Fragmentos de Poder com % visível, incluindo o Fragmento do mundo da Área 1.
4. 1 área (o mundo inspirado de um dos dois estilos) com 1 NPC de missões, 3 tipos de inimigo e 1 chefe; Fragmentos que aparecem no mapa.
5. Nível do personagem, 2º espaço de poder, 1 despertar por poder.
6. Progresso salvo (DataStore).
7. Momentos clipáveis básicos: revelação de Insano com aviso ao servidor e transformação do Despertar.

*MVP enxugado em 2026-12-08 (decisão do Renan, a partir do gate Concept → Systems Design): arena PvP e a primeira compra passam para o Vertical Slice.*

**Explicitly NOT in MVP** (defer to later):
- Arena PvP e compras (Developer Products, Passes): Vertical Slice.
- 3º espaço de poder, 2º despertar, outros estilos (Alquimia, Esferas Elementais, Ki).
- Raides em grupo, ranking, troca entre jogadores, assinatura.
- Controles de celular polidos (PC primeiro).

### Scope Tiers (if budget/time shrinks)

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 1 área, 2 estilos, 1 chefe | Luta, roleta, nível, despertar, save | ~10 semanas |
| **Vertical Slice** | 1 área polida | MVP + arena PvP, 3º espaço, 2º chefe, compras e passes, celular básico | ~16 semanas |
| **Alpha** | 2 áreas | Todos os sistemas do lançamento, arte provisória | ~22 semanas |
| **Full Vision** | 4+ áreas, 5 estilos | Raides, ranking, assinatura, eventos | 12+ meses (atualizações pós-lançamento) |

---

## Prototype Learnings (2026-12-08)

Do protótipo de luta + roleta ([relatório](../../prototypes/luta-roleta-concept/REPORT.md)), veredito PROCEED:
- **Controles definidos pelo Renan:** clique = combo, Q/E/R = 3 habilidades por poder, Shift = esquiva, roleta em botão na tela.
- **Espírito Guardião é o estilo de alcance:** o espírito flutua atrás do jogador, mira no mouse e dá o combo no lugar do corpo, com mais alcance. **Broca Espiral é o estilo corpo a corpo e de movimento.** Habilidades testadas: Espírito (Rajada, Soco Distante, Contra-ataque), Broca (Investida, Broca Ascendente, Broca Gigante). Nomes provisórios.
- **Regra nova:** toda habilidade mostra a área que acerta. A Broca Ascendente ficou ilegível sem isso.
- **Mais divertidas:** Rajada do Espírito e Broca Ascendente.
- **Faltou:** efeitos e modelos de verdade; som da roleta agradável (o provisório incomodou).
- **Não validado ainda:** sensação com lag real, testadores de fora, impacto visual.

## Next Steps

- [x] `/prototype luta + roleta` em Roblox: PROCEED em 2026-12-08 ([relatório](../../prototypes/luta-roleta-concept/REPORT.md))
- [ ] Se o protótipo PROSSEGUIR: `/art-bible`
- [ ] `/map-systems` e `/design-system` por sistema
- [ ] `/create-architecture` e `/architecture-decision`
- [ ] `/gate-check`
