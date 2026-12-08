# Treino e Despertar

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 2 (Sorte abre, treino fecha), Pilar 1 (O poder é seu)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Cada poder tem uma **Maestria** que sobe enquanto o jogador luta com ele. A maestria abre as habilidades E e R e, no nível 10, permite o **Despertar**: uma prova contra o chefe da área e um custo em MultiChips. O poder desperto muda de forma (o espírito ganha nova forma, a broca cresce), fica 50% mais forte e com áreas maiores. É o sistema que faz um poder Comum treinado superar um Insano sem treino, e um dos momentos clipáveis do jogo.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Habilidades Q/E/R`, `Nível e espaços de poder`, `Dados do jogador e salvamento`

## Overview

A Maestria é guardada **por tipo de poder** (`powerId`), não por cópia: se o jogador treinou a Broca Espiral Comum e depois tira uma Broca Espiral Lendária, a Lendária já vem com toda a maestria e o Despertar. Assim, a sorte nunca apaga o treino (Pilar 2). O poder ativo ganha XP de maestria junto com o XP de personagem. Com o treino, as habilidades abrem uma por vez (Q na hora, E no nível 3, R no 6), o que também ensina o poder aos poucos. No nível 10 de maestria aparece a **Prova do Despertar**: derrotar o chefe da área com esse poder ativo. Depois, pagando o custo, o poder desperta com uma transformação curta e exagerada, feita para clipe.

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard). A abertura das habilidades pelo treino segue a opção recomendada no cartão; se o Renan escolher "todas liberadas", só a regra 4 muda.*

## Detailed Design

### Core Rules

1. **Maestria por poder:** cada `powerId` que o jogador já teve tem `mastery = {level, xp, awakened}` no save (`awakened` é um número: 0 ou 1 no MVP; regra 8). Vale para todas as cópias desse poder (qualquer raridade). Liberar todas as cópias **não** apaga a maestria: se ele tirar o poder de novo, continua de onde parou.
2. **Ganhar XP de maestria:** o poder **ativo** ganha a mesma quantidade de XP que o personagem ganha (inimigos, chefes, missões), multiplicada por 2 com a Poção de XP. Poderes equipados mas não ativos não ganham. XP de abate só com crédito no abate (Combate, regra 16) e com dano nos últimos 10 s (Combate, Edge Cases: sem AFK); XP de missão conta para o poder ativo na hora da entrega (Missões e NPC, regra 5).
3. **Subir de maestria:** como o nível de personagem, com `mastery_to_next(M)` (fórmula 1); excedente passa adiante; máximo `masteryCap` 10 no MVP.
4. **Habilidades abrem com a maestria:**

| Maestria | Abre | Tempo usando o poder (≈4.000 XP/h) |
|---|---|---|
| 1 | M1 e **Q** | na hora |
| 3 | **E** | ~7 min |
| 6 | **R** | ~45 min |
| 10 | **Prova do Despertar** | ~2,8 h |

   A revelação da Roleta mostra as 3 habilidades, com E e R marcadas "Maestria 3" e "Maestria 6" (o jogador vê o que vem pela frente).
5. **Prova do Despertar** (maestria 10): o jogador recebe a missão "Prova do Despertar: derrote [chefe da área] com [poder] ativo". Conta se ele tiver crédito no abate do chefe com esse poder ativo no momento do golpe final. Pode ser feita em grupo.
6. **Despertar:** depois da prova, no NPC Mestre (Área 1), paga `awakenCost` (5.000 MultiChips) e confirma. Toca a **transformação** (regra 9), e `awakened = 1`.
7. **O que o Despertar muda** (para todas as cópias do poder):
   - **Dano:** `awakenMult` 1,50 (Catálogo, fórmula 1).
   - **Áreas:** todas as áreas de acerto do poder ficam `awakenAreaScale` 1,20 maiores (raio, largura e comprimento).
   - **Forma:** visual novo. Espírito: o espírito ganha armadura e cresce 25%, com detalhes na cor do estilo. Broca: a broca e as peças ficam maiores e o núcleo brilha mais; a Broca Gigante fica do tamanho de uma casa. Raridade continua mudando só a cor (art bible, Princípio 3).
   - Recargas **não** mudam (Pilar 3: o ritmo da luta é o mesmo).
8. **2º Despertar** (maestria 20, Alpha): fica para depois; o save já guarda `awakened` como número (0, 1, 2) para isso.
9. **Transformação (momento clipável):** 3 s: a câmera aproxima do personagem, o poder surge pequeno, uma onda na cor do estilo sai do chão, o poder "explode" na forma desperta, e o nome aparece: "[Poder] DESPERTO". Todos os jogadores a até 60 studs veem e recebem o aviso no chat. Durante os 3 s o jogador fica invencível e parado (só pode ser feito fora de combate, no Mestre).

### States and Transitions

Por poder (`powerId`):

| Estado | Vai para |
|---|---|
| Treinando (maestria 1–9) | Prova liberada (maestria 10) |
| Prova liberada | Prova cumprida (chefe derrotado com o poder ativo) |
| Prova cumprida | Desperto (pagou no Mestre) |
| Desperto | (Alpha: Treinando para o 2º Despertar) |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Habilidades Q/E/R | Quais habilidades estão abertas; áreas maiores no Despertar |
| Catálogo de poderes | Formas de Despertar; `awakenMult` entra na fórmula de dano |
| Combate | Crédito, anti-AFK, dano com `awakenMult` |
| Nível e espaços | Poder ativo; XP vem junto com o de personagem |
| Economia | `awakenCost`; Poção de XP |
| Chefes | Prova do Despertar |
| Missões e NPC | A prova aparece como missão; NPC Mestre |
| Dados do jogador | Guarda `mastery` por `powerId` (muda o formato v1, ver Dependencies) |
| Efeitos e sons, HUD | Transformação, barra de maestria, cadeados |

## Formulas

**1. XP de maestria para o próximo nível**

The mastery_to_next formula is defined as:

`mastery_to_next(M) = round(masteryBase × M ^ masteryExponent)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| M | int | 1–9 | Dados do jogador | Maestria atual |
| masteryBase | int | 120 | data file | XP da maestria 1 para 2 |
| masteryExponent | float | 1,4 | data file | Curva |

**Output Range:** 120 (1→2) a 2.601 (9→10). Total até a maestria 3 = 437; até a 6 = 2.974; até a 10 = **11.084**.
**Example:** 11.084 / 4.000 XP/h ≈ 2,8 h usando o poder até a Prova.

**2. Força relativa (checagem do Pilar 2)**

The power_strength formula is defined as:

`strength = rarityMult × awakenMult`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| rarityMult | float | 1,00–1,25 | Catálogo | Raridade |
| awakenMult | float | 1,00 / 1,50 | data file | Sem / com Despertar |

**Output Range:** 1,00 (Comum) a 1,875 (Insano desperto).
**Example (o teste do pilar):** Comum desperto = **1,50** > Insano sem despertar = **1,25**. Insano desperto = 1,875, só 25% acima do Comum desperto. ✓ Pilar 2. (Áreas 20% maiores valem para os dois, então não mudam a comparação.)

**3. Tempo até o Despertar (regra de projeto)**

The hours_to_awaken formula is defined as:

`horas = 11.084 / (xpPerHour × fraçãoDoTempoComOPoderAtivo)` + tempo para juntar `awakenCost`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| xpPerHour | float | ~4.000 | Economia | XP por hora |
| fração | float | 0,5–1,0 | calculated | Com 2 espaços, o jogador alterna |
| awakenCost | int | 5.000 | data file | MultiChips |

**Output Range:** 2,8 h (só esse poder) a 5,5 h (alternando com outro). 5.000 MultiChips ≈ 1,1 h de ganho (Economia), juntado ao mesmo tempo.
**Example:** jogador que usa um poder 70% do tempo: 11.084 / 2.800 ≈ 4 h para o 1º Despertar, normalmente na 2ª ou 3ª sessão, logo depois do 2º espaço (~3 h).

## Edge Cases

- **If o jogador tira uma cópia de raridade melhor de um poder já desperto**: a nova cópia já vem desperta (maestria por `powerId`).
- **If libera todas as cópias de um poder treinado**: a maestria fica guardada; ao tirar de novo, volta como estava.
- **If troca de poder ativo antes do golpe final no chefe da prova**: conta o poder ativo **no momento do golpe final** que matou o chefe (com crédito do jogador).
- **If está no máximo da maestria (10) e ainda não despertou**: o XP de maestria para de contar até despertar (no MVP o máximo é 10 de qualquer forma).
- **If não tem 5.000 MultiChips**: o botão Despertar mostra quanto falta; a prova cumprida fica guardada.
- **If é atacado durante a transformação**: não pode acontecer: o Mestre fica numa área segura e a transformação deixa o jogador invencível.
- **If o poder tem habilidade E bloqueada e o jogador aperta E**: aparece "Abre na Maestria 3" perto do ícone, sem gastar nada.
- **If um save antigo do protótipo/teste guarda `xp` por cópia**: na migração para o formato final, a maior maestria entre as cópias vira a do `powerId`.
- **If a Poção de XP está ativa**: dobra o XP de maestria também (regra 2).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Habilidades Q/E/R | Forte | Habilidades a abrir; áreas ([habilidades-qer.md](habilidades-qer.md)) |
| Nível e espaços de poder | Forte | Poder ativo ([nivel-e-espacos.md](nivel-e-espacos.md)) |
| Dados do jogador e salvamento | Forte | `mastery` por `powerId` ([dados-do-jogador.md](dados-do-jogador.md)) |
| Economia | Forte | Custo, Poção de XP ([economia.md](economia.md)) |
| Chefes | Forte (prova) | Chefe da área ([chefes.md](chefes.md)) |

**Dependem deste sistema:** Catálogo e Combate (usam `awakenMult`), Missões e NPC (Prova e Mestre), HUD, Efeitos e sons, Sinergias (Alpha), Raides (Alpha).

*Mudança em Dados do jogador:* `xp` e `awakenLevel` saem de cada cópia em `ownedPowers` e passam para `mastery[powerId] = {level, xp, awakened}` (atualizado lá). *Mudança em Habilidades Q/E/R:* a frase "as 3 habilidades vêm liberadas" é trocada pela regra 4 daqui (atualizado lá).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| masteryBase / masteryExponent | 120 / 1,4 | 80–200 / 1,2–1,7 | Treino vira grind | Despertar banal |
| Maestria do E / R | 3 / 6 | 2–4 / 4–8 | Poder parece incompleto por muito tempo | Treino sem sentido |
| awakenMult | 1,50 | 1,35–1,70 | Sem despertar fica inútil | Despertar não compensa; Insano sem treino passa (Pilar 2 exige > 1,25) |
| awakenAreaScale | 1,20 | 1,0–1,35 | Áreas enormes, sem mira | — |
| awakenCost | 5.000 | 3.000–10.000 | Trava o Despertar no dinheiro | MultiChips sem uso |
| masteryCap (MVP) | 10 | — | — | — |

*Interações:* `awakenMult` com `rarityMult` do Insano (Catálogo): manter `awakenMult` > Insano × 1,1.

## Visual/Audio Requirements

*Lente do art-director:* a transformação é o momento mais "anime" do jogo: zoom, onda de energia na cor do estilo, a forma desperta aparecendo maior, nome em letras grandes. Forma desperta segue o art bible (Princípio 3: Despertar muda a forma, raridade muda a cor). Barra de maestria fina na cor do estilo abaixo do ícone do poder. Cadeado com "M3"/"M6" nas habilidades fechadas. Som: subida de energia + impacto + coro curto.

📌 **Asset Spec** — rodar `/asset-spec system:treino-e-despertar` para as formas despertas dos 4 poderes.

## Game Feel

Abrir o E e o R deve parecer um presente: som curto, ícone acendendo, aviso "Nova habilidade: [nome] (E)". O Despertar deve parecer o final de um episódio.

## UI Requirements

Barra de maestria por poder; cadeados nas habilidades; tela do Mestre com prova, custo e botão Despertar; aviso de nova habilidade; aviso de Despertar no chat.

📌 **UX Flag — Treino e Despertar**: rodar `/ux-design` para a tela do Mestre e a barra de maestria.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| awakenMult 1,50 | [catalogo-de-poderes.md](catalogo-de-poderes.md) fórmula 1 | Confirma a suposição de lá |
| Pilar 2 | `design/gdd/game-concept.md` | Comum desperto > Insano sem treino |
| Habilidades abertas | [habilidades-qer.md](habilidades-qer.md) | Regra 4 daqui |
| Crédito, anti-AFK | [combate.md](combate.md) | Regra 16 e Edge Cases |
| Custo | [economia.md](economia.md) regra 8 | 5.000 |
| Forma × cor | `design/art/art-bible.md` seção 1 | Princípio 3 |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** maestria 1 com 0 XP, **WHEN** o poder ativo ganha 437 XP, **THEN** fica na maestria 3 e o E abre.
- **GIVEN** um poder na maestria 2, **WHEN** o jogador aperta E, **THEN** nada é usado e aparece "Abre na Maestria 3".
- **GIVEN** 2 poderes equipados, **WHEN** o ativo mata um Capanga, **THEN** só o ativo ganha 12 XP de maestria.
- **GIVEN** Poção de XP ativa, **WHEN** mata um Capanga, **THEN** personagem e poder ativo ganham 24 XP cada.
- **GIVEN** Broca Espiral Comum desperta, **WHEN** o jogador tira Broca Espiral Lendária, **THEN** a nova cópia já está desperta e com a mesma maestria.
- **GIVEN** maestria 10 e prova cumprida com 4.999 MultiChips, **WHEN** tenta despertar, **THEN** é recusado e mostra "Faltam 1".
- **GIVEN** a prova ativa, **WHEN** o chefe morre com outro poder ativo no golpe final, **THEN** a prova não é cumprida.
- **GIVEN** um poder desperto e uma habilidade com raio 6, **WHEN** é usada, **THEN** o raio é 7,2 e o dano é ×1,5.
- **GIVEN** Comum desperto e Insano sem despertar com o mesmo golpe de base 20, **WHEN** acertam, **THEN** o Comum dá 30 e o Insano 25.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** cada um dos 4 poderes, **WHEN** desperta, **THEN** a captura mostra a forma maior na cor do estilo e o texto "[Poder] DESPERTO".
- **GIVEN** 5 playtesters, **WHEN** chegam ao 1º Despertar, **THEN** o tempo médio fica entre 3 e 6 horas.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Habilidades abrem com o treino ou todas liberadas | Renan (cartão de decisão) | Agora |
| 2º Despertar: o que muda | Alpha | Alpha |
| Habilidade nova no Despertar (além de dano e área)? | Renan / Habilidades | Vertical Slice |
| Visual exato das 4 formas despertas | Arte | Fase de arte |
