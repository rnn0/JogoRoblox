# Habilidades Q/E/R

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 1 (O poder é seu), Pilar 3 (Luta que exige mão)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este documento define as regras comuns de toda habilidade (recarga, preparação, área visível, projéteis, avanços) e os números das 12 habilidades e 4 golpes M1 dos poderes do MVP. É onde cada poder ganha um jeito próprio de lutar: o Guardião de Punho bate de média distância, o Guardião do Tempo congela inimigos e bate neles parados, a Broca Espiral avança e levanta inimigos, o Núcleo Espiral troca ataque por proteção. Todos ficam dentro do mesmo orçamento de dano, então nenhum é a escolha óbvia.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Combate`, `Catálogo de poderes`

## Overview

Cada poder tem um **M1** (combo de 4 golpes) e **3 habilidades** em Q, E e R. Uma habilidade é aceita pelo servidor (Rede e validação), entra em **preparação** (`windup`, com a área de acerto já visível na cor do estilo), sai, e entra em **recarga**. Os tipos são: **golpe** (área na frente ou em volta), **projétil** (viaja pela linha de mira), **avanço** (move o personagem e acerta no caminho), **área no alvo** (no ponto do mouse), **defesa** (contra-ataque ou escudo) e **controle** (Tempo Parado: congela em volta). M1, Q, E e R ficam liberados assim que o jogador consegue o poder (decisão do Renan, 2026-12-08), e o Despertar as melhora (Treino e Despertar, regras 4 e 7). Os números moram no Catálogo; este documento é a fonte deles e das regras de cada tipo.

*Escolhas de enquadramento (modo guided): visão do jogador + regras; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisão do Renan (2026-12-08): todas as habilidades vêm liberadas desde o início; a revelação na roleta mostra as 3.*

## Detailed Design

### Core Rules

**Regras comuns**

1. **Recarga começa no uso** (quando o servidor aceita), não no fim da habilidade.
2. **Preparação:** durante o `windup`, a área aparece (contorno sólido, preenchimento 20%, cor do estilo) e o golpe sai no fim. Habilidade com `windup` 0 mostra a área por 0,15 s no momento do golpe, para todo golpe ser legível (regra do protótipo: "toda habilidade mostra sua área").
3. **Uma habilidade por vez:** não dá para usar outra durante a preparação ou a duração de uma habilidade. M1 também fica bloqueado. Esquiva só pode cancelar a habilidade antes do golpe sair (a recarga é gasta mesmo assim).
4. **Mira:** a direção é fixada no momento do uso (fórmula de mira de Personagem e controles). Sem exceções no MVP.
5. **Projéteis:** simulados no servidor como uma sequência de raios por passo (`projectileSpeed`), acertam o primeiro inimigo (ou atravessam, se `pierce`), somem ao bater em parede ou ao atingir o alcance. O cliente desenha o projétil.
6. **Avanços:** o cliente move o personagem (física do próprio personagem); o servidor acerta quem estiver no caminho, de ponta a ponta, com largura definida, e dá a folga de movimento à Rede (distância + 4).
7. **Área no alvo:** centrada no ponto do mouse, limitada ao `range` (se o mouse está mais longe, vai até o limite na mesma direção).
8. **Defesa:** contra-ataque (Combate, regra 12) e escudo (reduz o dano recebido por um tempo; único uso de redução de dano no MVP).
9. **Controle de tempo (Guardião do Tempo):** *Congelado* = o inimigo para totalmente (não anda, não ataca; um aviso de ataque em andamento pausa e continua depois do mesmo ponto). O dano que um inimigo congelado leva é **guardado** e aplicado **todo de uma vez** quando o tempo volta, com um número grande somado e uma reação `pesado` (o momento clipável do estilo). O crítico é sorteado por acerto, normalmente. Depois de descongelar, o inimigo fica **imune a congelamento** por `freezeImmunity` (4 s), para grupos não travarem inimigos para sempre. **Chefes não congelam:** ficam 50% mais lentos (andar e aviso) pelo mesmo tempo, e o dano entra na hora (postura normal). *Lento* (Soco Temporal) = 40% mais devagar para andar e para encher o aviso. Jogadores nunca são congelados nem lentos.
10. **Teclas:** Q = habilidade de uso frequente (recarga curta), E = utilidade ou controle, R = a mais forte (recarga longa). Vale para todo poder futuro, para o jogador saber o que esperar.

**Os 4 poderes do MVP**

Dano por acerto antes de raridade, despertar e crítico. `dps` = dano total ÷ recarga.

*Guardião de Punho* (`espirito_punho`, Espírito, M1 a distância: o espírito bate a 7 studs)

| Tecla | Habilidade | Tipo | Área | Windup | Dano × acertos | Recarga | Reação | dps |
|---|---|---|---|---|---|---|---|---|
| M1 | Combo do Guardião | golpe | caixa 5×5×6 a 7 studs | 0 | 5, 5, 5, 10 | 0,3 por golpe | leve, final pesado | 20,8 |
| Q | Rajada | golpe | caixa 6×6×8 a 7 studs | 0,1 | 6 × 8 (em 1,2 s) | 6 s | nenhuma, último pesado | 8,0 |
| E | Soco Distante | golpe em linha | linha 3 de largura × 14 | 0,25 | 30 × 1 | 4 s | pesado | 7,5 |
| R | Contra-ataque | defesa | janela de 1,0 s | 0 | 40 × 1 (se ativar) | 8 s | pesado | 2,5* |

*\*Contra-ataque conta 50% no orçamento, porque só causa dano se o inimigo atacar na janela.*

*Guardião do Tempo* (`espirito_tempo`, Espírito, M1 a distância: o espírito bate a 7 studs; escolhido pelo Renan em 2026-12-08 no lugar do Atirador, que não existe no anime de referência. **Rival do Guardião de Punho:** mesmo dano total, de propósito, decisão do Renan)

| Tecla | Habilidade | Tipo | Área | Windup | Dano × acertos | Recarga | Reação | dps |
|---|---|---|---|---|---|---|---|---|
| M1 | Combo do Guardião | golpe | caixa 5×5×6 a 7 studs | 0 | 5, 5, 5, 10 | 0,3 por golpe | leve, final pesado | 20,8 |
| Q | Lâminas Suspensas | projétil | leque de 5 lâminas em cone de 30°, 25 studs, 100 studs/s | 0,15 | 10 × 3 (num alvo só, ~3 lâminas acertam) | 5 s | leve | 6,0 |
| E | Soco Temporal | golpe em linha | linha 3 de largura × 10 | 0,2 | 35 × 1 + lento 40% por 2 s | 5 s | pesado | 7,0 |
| R | Tempo Parado | controle em volta | círculo raio 14 no personagem; congela 2,0 s | 0,5 | 8 × 10 (o espírito soca durante o congelamento) | 16 s | pesado (ao voltar o tempo) | 5,0 |

*Broca Espiral* (`broca_espiral`, Broca, M1 de perto: 4 studs)

| Tecla | Habilidade | Tipo | Área | Windup | Dano × acertos | Recarga | Reação | dps |
|---|---|---|---|---|---|---|---|---|
| M1 | Combo da Broca | golpe | caixa 6×6×6 a 4 studs | 0 | 6, 6, 6, 12 | 0,3 por golpe | leve, final pesado | 25,0 |
| Q | Investida | avanço | 28 studs (70/s por 0,4 s), largura 5 | 0,1 | 18 × 1 | 6 s | pesado | 3,0 |
| E | Broca Ascendente | golpe em volta | círculo raio 6 no personagem | 0,3 | 30 × 1, lança para cima | 5 s | pesado (no ar 1 s) | 6,0 |
| R | Broca Gigante | golpe | caixa 8×8×12 à frente | 0,6 | 12 × 5 (em 1,0 s) | 12 s | nenhuma, último pesado | 5,0 |

*Núcleo Espiral* (`broca_nucleo`, Broca, M1 de perto: 4 studs)

| Tecla | Habilidade | Tipo | Área | Windup | Dano × acertos | Recarga | Reação | dps |
|---|---|---|---|---|---|---|---|---|
| M1 | Combo do Núcleo | golpe | caixa 6×6×6 a 4 studs | 0 | 6, 6, 6, 12 | 0,3 por golpe | leve, final pesado | 25,0 |
| Q | Punho Foguete | projétil | 20 studs, 90 studs/s, atravessa | 0,2 | 28 × 1 por alvo | 5 s | pesado | 5,6 |
| E | Escudo Giratório | defesa + golpe em volta | círculo raio 5, 2 s | 0 | 4 × 6 (em 2 s) | 8 s | leve | 3,0 |
| R | Perfuração Total | avanço | 12 studs, largura 6 | 0,4 | 14 × 4 | 12 s | nenhuma, último pesado | 4,7 |

*Escudo Giratório: enquanto dura, o jogador leva 50% menos dano (`shieldReduction`). É a troca do Núcleo: menos dano fácil, mais segurança.*

**Orçamento de dano (fórmula 3 do Catálogo, com crítico)**

| Poder | Soma dps | × 1,025 (crítico) | Dentro de 36–44? |
|---|---|---|---|
| Guardião de Punho | 38,8 | 39,8 | Sim |
| Guardião do Tempo | 38,8 | 39,8 | Sim (igual ao Guardião de Punho, de propósito) |
| Broca Espiral | 39,0 | 40,0 | Sim |
| Núcleo Espiral | 38,3 | 39,3 | Sim |

*Mudança do protótipo:* o M1 era 8, 8, 8, 16 (33/s sozinho); caiu para 5–6 por golpe para sobrar espaço para as habilidades no orçamento.

### States and Transitions

Por habilidade, para cada jogador:

| Estado | Vai para |
|---|---|
| Pronta | Preparando (uso aceito) |
| Preparando (`windup`, área visível) | Ativa (golpe sai), ou Em recarga (cancelada por esquiva/atordoamento/morte) |
| Ativa (duração: acertos múltiplos, avanço, escudo) | Em recarga ao terminar |
| Em recarga | Pronta quando a recarga acaba (relógio do servidor) |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Catálogo de poderes | Guarda os números destas tabelas |
| Combate | Aplica dano, reações, crítico, contra-ataque |
| Rede e validação | Aceita o uso (limitador, recarga com folga), folga de movimento dos avanços |
| Personagem e controles | Teclas Q/E/R, estado Preparando, quem vira para a mira |
| Treino e Despertar | Melhora as habilidades no Despertar (área, acertos, visual); recebe XP de uso |
| Efeitos e sons | Visual de cada habilidade e da área |
| HUD | Ícones e recargas |

## Formulas

**1. Dano por segundo de uma habilidade**

The ability_dps formula is defined as:

`ability_dps = baseDamage × hits × targetsFactor / cooldown`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseDamage | int | 4–45 | data file (Catálogo) | Dano por acerto |
| hits | int | 1–10 | data file | Acertos por uso |
| targetsFactor | float | 1,0 (ou 0,5 para defesa condicional) | data file | Quanto do dano conta no orçamento |
| cooldown | float | 4–16 s | data file | Recarga |

**Output Range:** 2,5 a 8,0 por habilidade no MVP. Cooldown mínimo 2 s (Catálogo) evita divisão por zero.
**Example:** Rajada 6 × 8 × 1,0 / 6 = 8,0.

**2. Dano por segundo do M1**

The m1_dps formula is defined as:

`m1_dps = (soma do dano dos golpes do combo) / (comboLength × m1Cooldown)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| dano dos golpes | int | 4–15 cada | data file | 4 golpes, o último dobrado |
| comboLength | int | 4 | Personagem e controles | Golpes no combo |
| m1Cooldown | float | 0,3 s | Personagem e controles | Tempo por golpe |

**Output Range:** 20,8 (5,5,5,10) a 25,0 (6,6,6,12) no MVP.
**Example:** Broca 30 / 1,2 = 25,0.
*Regra de projeto:* M1 de perto tem até 20% mais dano que M1 a distância (mais risco, mais dano).

**3. Tempo até o próximo uso de qualquer habilidade (ritmo)**

The ability_cadence formula is defined as:

`ability_cadence = 1 / Σ (1 / cooldown(a))` para a em {Q, E, R}

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| cooldown(a) | float | 4–16 s | data file | Recarga de cada habilidade |

**Output Range:** 1,7 a 3,0 s no MVP. Alvo: o jogador tem uma habilidade pronta a cada **2 a 3 s** em média, para a luta não virar só M1.
**Example:** Guardião de Punho: 1 / (1/6 + 1/4 + 1/8) = 1,85 s. Broca Espiral: 1 / (1/6 + 1/5 + 1/12) = 2,22 s.

## Edge Cases

- **If dois Guardiões do Tempo usam Tempo Parado juntos**: o congelamento não acumula nem renova; o inimigo fica imune 4 s depois do primeiro.
- **If o inimigo congelado morreria com o dano guardado**: ele morre no instante em que o tempo volta, e o crédito do abate segue a regra normal (Combate, regra 16).
- **If o jogador que parou o tempo morre ou sai durante o congelamento**: o tempo volta na hora e o dano guardado é aplicado.
- **If um inimigo congelado estava no meio de um aviso**: o aviso pausa e continua do mesmo ponto; o jogador vê o cronômetro parado (leitura clara).
- **If a Investida bate numa parede**: o avanço para ali; quem estava no caminho até a parede leva dano; a folga de movimento é a distância percorrida.
- **If a Broca Ascendente lança um chefe**: chefes não são lançados (só levam dano e postura).
- **If o Contra-ataque não ativa**: nada acontece; a recarga é gasta (o risco é parte da habilidade).
- **If o Escudo Giratório está ativo e o jogador esquiva**: o escudo continua; a invencibilidade da esquiva vale por cima.
- **If o jogador troca de poder durante uma habilidade ativa**: proibido (Personagem e controles); a troca espera o fim.
- **If um projétil está no ar quando o jogador morre**: o projétil continua e o dano conta (ele já tinha saído).
- **If dois avanços de jogadores se cruzam**: jogadores não colidem entre si no combate; cada um segue seu caminho.

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Combate | Forte | Dano, reações, crítico, contra-ataque ([combate.md](combate.md)) |
| Catálogo de poderes | Forte | Armazena estas tabelas ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |
| Rede e validação | Forte | Aceite e folga de movimento ([rede-e-validacao.md](rede-e-validacao.md)) |
| Personagem e controles | Forte | Teclas e estado Preparando ([personagem-e-controles.md](personagem-e-controles.md)) |

**Dependem deste sistema:** Treino e Despertar, Efeitos e sons de combate, HUD e interface, Sinergias entre estilos (Alpha), Arena PvP.

## Tuning Knobs

Cada célula das tabelas de poder é um knob, com as faixas da fórmula 1 e a regra do orçamento (36–44 com crítico). Knobs gerais:

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| Duração do Tempo Parado / freezeImmunity | 2,0 s / 4 s | 1,5–3,0 s / ≥ 2× a duração | Inimigos travados, luta sem risco | Clipe curto demais, perde a graça |
| shieldReduction | 50% | 30–60% | Núcleo vira tanque imortal | Escudo não vale a habilidade |
| targetsFactor (defesa condicional) | 0,5 | 0,3–0,7 | Contra-ataque fica fraco demais no dano | Poder fica acima do orçamento na prática |
| Ritmo alvo (fórmula 3) | 2–3 s | 1,5–4 s | Luta vira só M1 | Spam de habilidades, sem decisão |
| Área visível mínima sem windup | 0,15 s | 0,1–0,3 s | Atrapalha a leitura | Área não é vista |

*Interações:* mexer em `m1Cooldown` (Personagem) muda o m1_dps de todos os poderes e o orçamento inteiro.

## Visual/Audio Requirements

*Lente do art-director:* toda habilidade mostra a forma real da área (círculo, cone, retângulo, linha) na cor do estilo, antes ou no momento do golpe (art bible, Princípio 2). Espírito: o espírito aparece, faz o golpe e some/fica perto (turquesa #22E3D0). Broca: a broca cresce e gira, partes verdes (#2BE36B) com núcleo Neon. A Broca Gigante é o "momento clipável" do estilo Broca: a broca deve ficar maior que o personagem. A Broca Ascendente precisa mostrar o círculo no chão antes de lançar (feedback do Renan no protótipo). Tempo Parado é o momento clipável do Espírito: som de relógio no windup, uma onda turquesa sai do personagem, tudo dentro do raio perde a cor (inimigos e efeitos parados no ar), o espírito soca em sequência, e ao voltar o tempo aparece um número grande somado com estouro. As Lâminas Suspensas ficam paradas no ar por 0,15 s antes de voar. Cada R tem um som próprio, mais grave.

📌 **Asset Spec** — rodar `/asset-spec system:habilidades-qer` depois do art bible completo.

## Game Feel

- **Q** é rápido e solto (windup ≤ 0,2 s). **R** é pesado (windup 0,4–0,6 s, com a área crescendo).
- Avanços têm aceleração imediata e param seco.
- O Escudo Giratório dá a sensação de "rodar no meio dos inimigos" (o personagem pode andar a 70% da velocidade).
- Cada habilidade tem um efeito diferente no impacto, para o jogador reconhecer o golpe sem olhar a barra.

## UI Requirements

Barra com 3 ícones (Q, E, R) e o da esquiva, com a recarga em contagem regressiva; nome e descrição curta de cada habilidade na tela de poderes (Tab) e na revelação da roleta. Detalhes no GDD de HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Orçamento de dano | [catalogo-de-poderes.md](catalogo-de-poderes.md) fórmula 3 | 36–44 com crítico |
| Crítico, contra-ataque, reações | [combate.md](combate.md) regras 3, 5, 12 e fórmula 5 | |
| Combo e teclas | [personagem-e-controles.md](personagem-e-controles.md) fórmula 3 | m1Cooldown, comboLength |
| Folga de avanço | [rede-e-validacao.md](rede-e-validacao.md) fórmula 3 | Investida 28 + 4 |
| Habilidades do protótipo | `prototypes/luta-roleta-concept/CombatServer.server.luau` | Rajada, Soco Distante, Contra-ataque, Investida, Broca Ascendente, Broca Gigante |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** os 4 poderes do MVP, **WHEN** o teste de orçamento roda, **THEN** cada um fica entre 36 e 44 de dano médio por segundo com crítico (Punho 39,8; Tempo 39,8; Broca 40,0; Núcleo 39,3).
- **GIVEN** a Rajada usada em 10 s, **WHEN** o jogador pede de novo em 15,9 s, **THEN** é negado; em 16,0 s, aceito.
- **GIVEN** uma habilidade em preparação, **WHEN** o jogador pede outra habilidade ou M1, **THEN** é negado.
- **GIVEN** uma habilidade em preparação, **WHEN** o jogador esquiva, **THEN** a habilidade é cancelada sem golpe e a recarga continua contando.
- **GIVEN** 3 inimigos a 10 studs e 1 chefe a 12 studs, **WHEN** o Tempo Parado é usado, **THEN** os 3 inimigos ficam parados por 2,0 s e o chefe fica 50% mais lento por 2,0 s.
- **GIVEN** um inimigo congelado que levou 70 de dano, **WHEN** o tempo volta, **THEN** a vida cai 70 de uma vez (ex.: 7 socos de 10 com raridade e despertar), aparece um número único de 70 e o inimigo fica imune a congelamento por 4 s.
- **GIVEN** um inimigo congelado no meio de um aviso a 40%, **WHEN** o tempo volta, **THEN** o aviso continua de 40%.
- **GIVEN** o Escudo Giratório ativo, **WHEN** um golpe de 20 acerta, **THEN** o jogador perde 10.
- **GIVEN** a Investida contra uma parede a 10 studs, **WHEN** sai, **THEN** o personagem para na parede e a checagem de movimento não gera suspeita.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** cada uma das 12 habilidades, **WHEN** é usada, **THEN** a captura mostra a área na cor do estilo antes ou no momento do golpe.
- **GIVEN** 3 playtesters, **WHEN** jogam 3 min com cada poder, **THEN** cada um consegue descrever com as próprias palavras a diferença entre os 4 poderes.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| ~~Liberar habilidades por nível do poder~~ | Resolvido: todas liberadas desde o início (Renan; Treino e Despertar, regra 4) | — |
| ~~O que o Despertar muda em cada habilidade~~ | Resolvido: ×1,5 dano, áreas ×1,2, forma nova (Treino e Despertar, regra 7) | — |
| Nomes finais das habilidades novas | Renan | Antes da arte |
| Teto de inimigos atingidos por área (performance) | ADR / perf | Technical Setup |
