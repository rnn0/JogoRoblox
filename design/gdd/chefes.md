# Chefes

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão), Pilar 2 (Prova do Despertar)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Chefes são inimigos grandes com padrões de ataque avisados, duas fases, postura que abre janelas de dano e vida que cresce com o grupo. No MVP há **1 chefe da Área 1** e o **Brutamontes Elite** como mini-chefe de missão. O chefe é o teste de mão do jogo (esquivar no tempo certo), a Prova do Despertar e a fonte de Fragmento garantido.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Combate`, `Inimigos e IA`, `Economia`

## Overview

O chefe vive numa **arena** dentro da Área 1. A luta começa quando um jogador entra na arena e dura de 1 a 2 minutos sozinho. Cada ataque tem aviso vermelho com hachura (Combate, regra 7), e o chefe troca de padrão na metade da vida (Fase 2), ganhando um ataque novo e o **Golpe Supremo**, um ataque gigante com uma faixa segura, feito para a esquiva perfeita virar clipe. A postura acumula o dano do grupo; quando quebra, o chefe cai atordoado por 2 s. A vida escala com o número de jogadores, então ir em grupo é mais rápido, mas nunca trivial. Quem tem crédito ganha a recompensa da Economia; o golpe final toca a câmera lenta (Combate, regra 17).

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard). Área 1 = mundo do Espírito (decisão do Renan); nomes provisórios em Área 1 e mundo. Decisões tomadas por mim: duas fases no MVP; mini-chefe = Brutamontes Elite, sem modelo novo.*

## Detailed Design

### Core Rules

**O chefe da Área 1** (id `chefe_area1`, **"O Colosso"**, o Espírito gigante do **Barão Vesper**, vilão da Área 1 Baía Serena ([area-1-e-mundo.md](area-1-e-mundo.md), regra 5); o Barão assiste da sacada e fala no rugido da Fase 2)

| Valor | Número |
|---|---|
| Vida base (`bossBaseHp`) | 3.000 |
| Velocidade | 12 |
| Tamanho | ~3× um jogador (para ler a pose de longe) |
| Postura: limite / recuperação | 450 (15%) / 30 por s (1%) |
| Arena | círculo de raio 45 studs com borda visível |

**Ataques** (dano para `areaScale` 1,0; recarga global entre ataques `bossAttackGap` 1,6 s na Fase 1)

| Ataque | Fase | Área | Aviso | Dano | Notas |
|---|---|---|---|---|---|
| Golpe em Leque | 1 e 2 | cone 120°, raio 12 na frente | 0,8 s | 20 | O mais comum; perto do chefe |
| Investida | 1 e 2 | linha 30 × 6 até o alvo | 1,0 s | 25 | Direção fixa no início do aviso; contra quem está longe |
| Pisão | 1 e 2 | círculo raio 12 em volta | 1,2 s | 30 (pesado) | Pune quem fica colado |
| Chuva de Pedras | 2 | 1 círculo raio 5 sob cada jogador (até 6) | 1,4 s | 25 | Obriga todos a se mexer |
| **Golpe Supremo** | 2 | arena inteira, menos um **anel seguro** (raio 8–14 do chefe) | 2,0 s | 45 (pesado) | Momento clipável; a cada 30 s na Fase 2 |

1. **Escolha do ataque:** a cada fim de recarga, o chefe escolhe pelo alvo (ameaça, Inimigos e IA, fórmula 1): alvo a menos de 12 studs → Golpe em Leque (60%) ou Pisão (40%); mais longe → Investida. Na Fase 2, a Chuva de Pedras entra a cada 3º ataque. O chefe **ignora as fichas de ataque** (Inimigos, regra 7), mas nunca tem 2 avisos ao mesmo tempo.
2. **Fase 2** em 50% da vida: rugido de 1,5 s (invencível, sem dano, empurra jogadores 6 studs), recarga global cai para 1,2 s, entram Chuva de Pedras e Golpe Supremo (o primeiro 5 s depois do rugido), e chama **2 Capangas** uma única vez.
3. **Postura** (Combate, fórmula 3): limite e recuperação usam a vida **base** (não a escalada por grupo). Quebrar = atordoado 2,0 s (`hitstunBoss`), cancela o aviso em andamento, e o chefe leva +20% de dano nesse tempo (`breakDamageBonus`). Depois de quebrar, a postura fica travada em 0 por 6 s.
4. **Escala por grupo:** `hp = bossBaseHp × areaScale × hp_scale(n)` (fórmula 1), onde `n` = jogadores dentro da arena. Quando entra alguém, a vida máxima sobe e a vida atual sobe na mesma proporção (a porcentagem fica igual). Quando alguém sai, a vida **não** cai (evita sair e voltar para baratear).
5. **Começo e reinício:** a luta começa quando um jogador entra na arena com o chefe Ocioso. Se ninguém vivo ficar na arena por `bossResetTime` 10 s, o chefe volta ao centro, recupera toda a vida e volta para a Fase 1. O chefe não sai da arena (a borda é o `leash`).
6. **Renascer:** `bossRespawn` 180 s depois de morrer, com um aviso no servidor 30 s antes ("O Colosso desperta em 30 s").
7. **Fúria (limite de tempo suave):** depois de `enrageTime` 240 s de luta, a recarga global cai 30% e o dano sobe 20%. Um jogador no nível da área, sem despertar, termina sozinho em ~115 s (~77 s desperto; fórmula 2), então só quem está muito fraco ou sem acertar vê a fúria.
8. **Crédito e recompensa:** igual aos inimigos (Combate, regra 16: 10% do dano). Recompensa em Economia, regra 2 (500 MultiChips, 300 XP, 1 Fragmento a cada 20 min por jogador, 10% de Poção de sorte). O abate também cumpre a **Prova do Despertar** de quem tem crédito e o poder da prova ativo no golpe final (Treino e Despertar, regra 5).
9. **Controle de tempo e lançamento:** o Tempo Parado só deixa o chefe 50% mais lento (Habilidades, regra 9); chefes não são lançados nem empurrados.
10. **Barra do chefe:** fixa no topo para todos na arena, com nome, vida, postura e marcador de fase em 50%.

**Mini-chefe: Brutamontes Elite** (`brutamontes_elite`)

11. Mesmo modelo do Brutamontes, 1,3× maior e com contorno na cor dourada de "elite". Vida 900, dano 22. Ganha um 2º ataque: **Arremesso de Rocha** (linha 25 × 4, aviso 1,1 s, dano 18). Tem postura (limite 180, recuperação 9 por s). Aparece só por missão (Missões e NPC), um por jogador ou grupo da missão. Recompensa: a do Brutamontes × 3 (Economia).

### States and Transitions

| Estado | Vai para | Quando |
|---|---|---|
| Esperando (morto) | Ocioso | `bossRespawn` |
| Ocioso | Fase 1 | Jogador entra na arena |
| Fase 1 | Fase 2 | Vida ≤ 50% (rugido) |
| Fase 1 / 2 | Atordoado | Postura quebra (2 s) |
| Fase 1 / 2 | Fúria (modificador) | 240 s de luta |
| Qualquer luta | Reiniciando | 10 s sem jogador vivo na arena |
| Reiniciando | Ocioso | Voltou ao centro com vida cheia |
| Fase 2 | Morto | Vida 0 (câmera lenta do golpe final) |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Combate | Postura, avisos, crédito, golpe final em câmera lenta, esquiva perfeita |
| Inimigos e IA | Mesma máquina de estados; fórmula de ameaça; `areaScale`; Capangas chamados |
| Economia | Recompensa do chefe e do Elite |
| Treino e Despertar | Prova do Despertar |
| Missões e NPC | Missão do Elite; missão "Derrote o Colosso" |
| Área 1 e mundo | Lugar da arena, nome e visual do chefe |
| Rede e validação | Dano e avisos só no servidor; avisos enviados a todos na arena |
| Efeitos e sons, HUD | Rugido, Golpe Supremo, música de chefe, barra do chefe |

## Formulas

**1. Vida por grupo**

The hp_scale formula is defined as:

`hp_scale(n) = 1 + groupHpPerPlayer × (min(n, groupCap) − 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n | int | 1–20 | calculated | Jogadores na arena |
| groupHpPerPlayer | float | 0,6 | data file | Vida extra por jogador |
| groupCap | int | 6 | data file | A partir daqui não sobe mais |

**Output Range:** 1,0 (sozinho) a 4,0 (6 ou mais). 3.000 de vida sozinho; 6.600 com 3; 12.000 com 6+.
**Example:** 3 jogadores a 40 de dano/s = 120/s → 6.600 / 120 ≈ 55 s (sozinho: 3.000 / 40 = 75 s). Em grupo é mais rápido, mas cada um fica na luta quase o mesmo tempo.

**2. Tempo de luta**

The boss_ttk formula is defined as:

`boss_ttk = hp / (Σ dps_i × uptime)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| hp | int | 3.000–12.000 | fórmula 1 | Vida do chefe |
| dps_i | float | 36–90 | Catálogo (orçamento) × raridade × despertar | Dano por segundo de cada jogador |
| uptime | float | 0,5–0,8 | calculated | Tempo batendo (o resto é esquivando) |

**Output Range:** sozinho, Comum sem despertar (40 × 0,65): ~115 s; Comum desperto (60 × 0,65): ~77 s; Insano desperto (75 × 0,7): ~57 s. ✓ alvo do Combate: 60–120 s sozinho.
**Example:** a fúria em 240 s só chega para quem passa mais da metade do tempo sem acertar.

**3. Quebra de postura**

Usa Combate, fórmula 3, com limite 450 e recuperação 30/s (vida base).
**Output Range:** sozinho a 26 de dano/s efetivo (40 × 0,65): acumula ~−4/s, quase nunca quebra; dupla (~52/s): quebra em ~20 s; trio (~78/s): ~9 s. Em grupo as aberturas viram parte do ritmo; sozinho a luta é sobre esquivar.
*Ajuste:* se no playtest sozinho for frustrante, baixar a recuperação para 20/s (solo quebra a cada ~75 s).

**4. Dano do chefe contra o jogador (regra de projeto)**

`dano = baseDamage × areaScale` (como Inimigos, fórmula 3). Para um jogador nível 5 (132 de vida, Combate fórmula 1): Golpe em Leque 15%, Pisão 23%, **Golpe Supremo 34%**. Nenhum ataque mata de vida cheia; 3 erros seguidos em Fase 2 derrubam.

## Edge Cases

- **If o jogador morre na arena**: renasce no ponto de volta da área (Combate: 5 s) e pode voltar; o dano dado continua contando para o crédito enquanto ele estiver no servidor.
- **If todos morrem ao mesmo tempo**: os 10 s de reinício começam; se alguém voltar à arena antes, a luta continua com a vida que estava.
- **If um jogador fica fora da borda atirando**: ataques de quem está fora da arena não acertam o chefe (o chefe só pode ser atingido por quem está dentro).
- **If a vida chega a 50% durante o atordoamento da postura**: o rugido espera o atordoamento acabar.
- **If o Golpe Supremo e a Chuva de Pedras coincidiriam**: nunca 2 avisos ao mesmo tempo (regra 1); a Chuva espera.
- **If o anel seguro fica bloqueado por uma Chuva de Pedras**: impossível pela regra anterior.
- **If um jogador AFK fica na arena**: aumenta a vida (regra 4), mas não ganha crédito (Combate). Se a arena tiver jogador AFK há mais de 60 s, ele não conta em `n`.
- **If o servidor tem 2 grupos querendo o chefe**: há um chefe por servidor; todo mundo que bate ganha crédito (10%).
- **If o Elite é atacado por quem não está na missão**: pode bater e ganhar crédito, mas a missão só conta para quem a tem.

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Combate | Forte | Postura, avisos, crédito, golpe final ([combate.md](combate.md)) |
| Inimigos e IA | Forte | Máquina de estados, ameaça, `areaScale`, Capangas ([inimigos-e-ia.md](inimigos-e-ia.md)) |
| Economia | Forte | Recompensas ([economia.md](economia.md)) |
| Treino e Despertar | Suave | Prova do Despertar ([treino-e-despertar.md](treino-e-despertar.md)) |
| Área 1 e mundo | Forte | Arena, nome e visual ([area-1-e-mundo.md](area-1-e-mundo.md)) |

**Dependem deste sistema:** Missões e NPC, Efeitos e sons de combate, HUD e interface, Raides em grupo (Alpha).

*Ajuste em Combate:* o exemplo da fórmula 3 (limite 600, 150/s) é só ilustração da fórmula; os valores do chefe da Área 1 são os daqui. A faixa de `poiseDecay` lá passa a "1–5% da vida base por segundo".

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| bossBaseHp | 3.000 | 2.000–5.000 | Luta arrastada | Chefe some antes de mostrar a Fase 2 |
| groupHpPerPlayer / groupCap | 0,6 / 6 | 0,4–0,8 / 4–8 | Grupo não ajuda | Grupo derrete o chefe |
| Limite / recuperação da postura | 15% / 1%/s | 10–25% / 0,5–3%/s | Nunca abre | Sempre atordoado |
| bossAttackGap (F1 / F2) | 1,6 / 1,2 s | 1,0–2,2 | Parado demais | Sem tempo de revidar |
| Golpe Supremo: intervalo / anel seguro | 30 s / 8–14 | 20–45 s / largura 4–8 | Clipe raro | Vira rotina; anel fino demais é injusto |
| enrageTime | 240 s | 180–360 | — | Pune jogador médio |
| bossRespawn | 180 s | 120–600 | Fila no chefe | Farm fácil (o Fragmento já tem limite de 20 min) |
| bossResetTime | 10 s | 5–20 | Dá para "guardar" o chefe | Reinicia ao morrer |

## Visual/Audio Requirements

*Lente do art-director:* silhueta grande e lida de longe; cada ataque com pose de preparação própria (braço atrás = Leque, agachado = Investida, pé levantado = Pisão). Avisos sempre vermelhos com hachura (art bible: vermelho só para perigo). Golpe Supremo: o céu escurece, o anel seguro brilha em branco, tremor de câmera. Rugido da Fase 2 muda a música. Elite: contorno dourado.

📌 **Asset Spec** — rodar `/asset-spec system:chefes` quando o mundo da Área 1 estiver decidido.

## Game Feel

Cada ataque deve ser lido pela pose antes do aviso aparecer: o jogador bom esquiva pela pose. A esquiva perfeita no Golpe Supremo, com câmera lenta, é o clipe que queremos que circule.

## UI Requirements

Barra do chefe no topo (nome, vida, postura, marcador de 50%); aviso no servidor do renascer; "ATORDOADO" quando a postura quebra; contador de fúria escondido (só muda a cor da barra).

📌 **UX Flag — Chefes**: incluir a barra do chefe no `/ux-design` do HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Postura | [combate.md](combate.md) fórmula 3 | Valores daqui; exemplo de lá é ilustrativo |
| Golpe final | [combate.md](combate.md) regra 17 | Câmera lenta |
| Recompensa | [economia.md](economia.md) regra 2 | 500 / 300 / Fragmento a cada 20 min |
| Prova do Despertar | [treino-e-despertar.md](treino-e-despertar.md) regra 5 | Golpe final com o poder ativo |
| Tempo Parado | [habilidades-qer.md](habilidades-qer.md) regra 9 | Chefe só fica 50% lento |
| Mini-chefe | [inimigos-e-ia.md](inimigos-e-ia.md) Open Questions | Resolvido: Brutamontes Elite |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** o chefe com 1 jogador na arena, **WHEN** a luta começa, **THEN** a vida máxima é 3.000; **WHEN** entram mais 2 com o chefe em 80%, **THEN** a vida máxima é 6.600 e a atual 5.280.
- **GIVEN** 3 jogadores na arena e o chefe a 6.600, **WHEN** 2 saem, **THEN** a vida máxima continua 6.600.
- **GIVEN** 8 jogadores na arena, **WHEN** a vida é calculada, **THEN** `hp_scale` = 4,0.
- **GIVEN** a postura em 440, **WHEN** o chefe leva 20 de dano, **THEN** fica atordoado 2,0 s, o aviso em andamento é cancelado e leva +20% de dano até o fim.
- **GIVEN** a vida passa de 50%, **WHEN** o próximo ataque seria escolhido, **THEN** o chefe ruge 1,5 s, chama 2 Capangas uma vez, e o Golpe Supremo sai 5 s depois.
- **GIVEN** um jogador a 10 studs do chefe no Golpe Supremo, **WHEN** o golpe sai, **THEN** não leva dano; a 4 ou 20 studs, leva 45.
- **GIVEN** nenhum jogador vivo na arena, **WHEN** passam 10 s, **THEN** o chefe volta com vida cheia na Fase 1.
- **GIVEN** a luta passa de 240 s, **WHEN** o chefe ataca, **THEN** a recarga é 30% menor e o dano 20% maior.
- **GIVEN** o chefe morre, **WHEN** passam 150 s, **THEN** o servidor recebe o aviso; aos 180 s ele renasce.

*Playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** 5 playtesters no nível da área com poder Comum sem despertar, **WHEN** lutam sozinhos, **THEN** pelo menos 3 vencem na 1ª ou 2ª tentativa, e o tempo fica entre 60 e 130 s.
- **GIVEN** um vídeo do Golpe Supremo, **WHEN** 5 pessoas que não jogaram o assistem, **THEN** pelo menos 4 apontam o anel seguro antes do golpe sair.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Visual do Colosso (Espírito gigante, forma original) | Arte | Fase de arte |
| Recuperação da postura sozinho (30/s ou 20/s) | Playtest | Pré-produção |
| 2º chefe e 3ª fase | Vertical Slice | Vertical Slice |
| Música de chefe | Áudio | Efeitos e sons |
