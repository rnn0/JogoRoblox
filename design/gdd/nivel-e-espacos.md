# Nível do personagem e espaços de poder

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 1 (O poder é seu): mais espaços = setup próprio; Pilar 2: nível dá vida, nunca dano
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

O personagem sobe de nível ganhando XP (inimigos, missões, chefes). Cada nível dá um pouco mais de vida, e certos níveis liberam **espaços de poder**: o 2º espaço no nível 10 (MVP) e o 3º no nível 25 (Vertical Slice). Com mais espaços, o jogador monta um **setup** de poderes diferentes e troca entre eles com 1/2/3 no meio da luta. O nível nunca aumenta o dano: dano vem do poder, da raridade e do treino.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Dados do jogador e salvamento`, `Catálogo de poderes`

## Overview

O nível do personagem é a progressão "de conta": mostra o quanto o jogador já jogou, dá vida extra para aguentar áreas mais difíceis e libera os espaços de poder, que são a grande meta das primeiras horas. O primeiro grande momento é o **nível 10, em cerca de 3 horas**, quando o 2º espaço abre e o jogador pode usar dois poderes. No MVP o nível máximo é **20** (só existe a Área 1); o limite sobe com as próximas áreas. Equipar é simples: cada espaço guarda um poder do inventário, e não dá para pôr o mesmo poder em dois espaços.

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

1. **XP de personagem** vem da Economia (inimigos, chefes, missões) e da Poção de XP (2×). Só quem tem crédito no abate ganha (Combate, regra 16).
2. **Subir de nível:** quando o XP acumulado no nível atinge `xp_to_next(L)` (fórmula 1), o nível sobe, o excedente passa para o próximo nível (pode subir mais de um de uma vez), a vida enche, e aparece o efeito de nível com o som.
3. **Nível máximo:** `levelCap` 20 no MVP. No máximo, o XP de personagem para de contar e a barra mostra "MÁX"; o XP de poder (Treino e Despertar) continua.
4. **O que o nível dá:**
   - **Vida:** +8 por nível (Combate, fórmula 1): 100 no nível 1, 252 no nível 20.
   - **Espaços de poder:**

| Espaço | Libera no nível | Fase |
|---|---|---|
| 1º | 1 | MVP |
| 2º | 10 | MVP |
| 3º | 25 | Vertical Slice (`levelCap` sobe com a Área 2) |

   - **Nada mais.** Nível não dá dano, defesa nem chance de crítico (Pilar 2: força vem do poder e do treino; Pilar 3: luta por habilidade).
5. **Equipar:** cada espaço liberado guarda o `uid` de um poder do inventário. Pela tela de poderes (Tab) ou pelo cartão da Roleta ("Equipar" põe no espaço ativo). **O mesmo `powerId` não pode estar em dois espaços** (mesmo com raridades diferentes), para o setup ter variedade (Pilar 1).
6. **Espaço ativo:** só um poder está ativo por vez (suas habilidades estão em Q/E/R e o M1 é dele). Teclas 1/2/3 trocam o ativo (Personagem e controles: `swapTime` 0,5 s, não durante "Preparando"). Cada poder guarda suas próprias recargas.
7. **Espaço vazio:** se o jogador não tem poder no espaço ativo, Q/E/R não fazem nada e o M1 é um soco básico sem estilo (5 de dano por golpe, área pequena de perto). Jogador novo começa assim até rolar o Fragmento grátis.
8. **Aviso de espaço novo:** ao liberar um espaço, aparece "Nível 10! 2º espaço de poder liberado. Abra a roleta ou a tela de poderes (Tab) para equipar." e o espaço pisca no HUD até ser usado.

### States and Transitions

Cada espaço:

| Estado | Vai para |
|---|---|
| Bloqueado (nível insuficiente) | Vazio, ao chegar no nível |
| Vazio | Ocupado (equipar) |
| Ocupado | Vazio (desequipar), Ocupado com outro poder (trocar) |
| Ocupado e ativo | Ocupado (trocar o ativo com 1/2/3) |

Um poder equipado não pode ser liberado (Roleta, Edge Cases).

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Dados do jogador | Guarda `level`, `levelXp`, `equipped` |
| Economia | Fontes de XP; Poção de XP |
| Combate | Vida máxima pelo nível |
| Catálogo de poderes | Ids válidos para equipar |
| Personagem e controles | Teclas 1/2/3, `swapTime` |
| Roleta de Fragmentos | "Equipar" no cartão; não pode liberar equipado |
| Treino e Despertar | XP de poder é separado deste |
| HUD | Barra de XP, nível, espaços, aviso de espaço novo |
| Área e mundo | Nível recomendado de cada área; `levelCap` por área |

## Formulas

**1. XP para o próximo nível**

The xp_to_next formula is defined as:

`xp_to_next(L) = round(xpBase × L ^ xpExponent)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| L | int | 1–levelCap−1 | Dados do jogador | Nível atual |
| xpBase | int | 100 | data file | XP do nível 1 para o 2 |
| xpExponent | float | 1,5 | data file | Quão rápido a curva cresce |

**Output Range:** 100 (nível 1) a 8.282 (nível 19 → 20). No nível máximo não se aplica (barra "MÁX").
**Example:** nível 10 → 11 = 100 × 10^1,5 = 3.162.

**2. XP total até um nível**

The xp_total formula is defined as:

`xp_total(N) = Σ xp_to_next(L)` para L de 1 até N−1

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| N | int | 2–levelCap | — | Nível alvo |

**Output Range:** nível 10 = **11.106**; nível 20 = **67.135**; nível 25 = **118.809**.

**3. Tempo até um nível (regra de projeto)**

The hours_to_level formula is defined as:

`horas(N) = xp_total(N) / xpPerHour`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| xpPerHour | float | ~4.000 (Área 1) | calculated (Economia) | 240 abates × ~13 XP + 4 missões × ~150 + 1 chefe × 300 |

**Output Range / alvos:** nível 10 (2º espaço) em **~2,8 h**; nível 20 (máximo do MVP) em **~17 h**; nível 25 (3º espaço) em ~30 h só na Área 1, menos com a Área 2 (que dá mais XP). Com Poção de XP o tempo cai pela metade enquanto ela dura.
**Example:** 11.106 / 4.000 = 2,78 h.

*Por que nível 10:* o 2º espaço é o primeiro grande gancho; chegar nele na 1ª ou 2ª sessão (cerca de 3 h) dá ao jogador um motivo claro para voltar, sem ser tão rápido que perca o valor.

## Edge Cases

- **If o jogador ganha XP suficiente para subir 2 níveis de uma vez** (ex.: missão grande): sobe os 2, cada aviso aparece em sequência, a vida enche uma vez.
- **If chega no nível máximo com XP sobrando**: o excedente é descartado e a barra mostra "MÁX".
- **If tenta equipar o mesmo poder (mesmo `powerId`) num segundo espaço**: recusado com "Esse poder já está em outro espaço".
- **If tenta trocar de espaço durante uma habilidade**: espera o fim (Personagem e controles).
- **If o poder equipado é retirado do catálogo** (`active = false`): continua equipado e funcionando (Catálogo, regra 7).
- **If o `levelCap` sobe numa atualização**: o XP volta a contar a partir do zero do próximo nível (o excedente descartado antes não volta).
- **If um save tem nível acima do `levelCap`** (erro ou mudança de regra): o nível é mantido, a barra mostra "MÁX", nada é tirado.
- **If o save tem um `uid` equipado que não existe no inventário**: o espaço fica vazio e o caso vai para o log.
- **If o jogador troca de poder morto**: permitido (fora de luta).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Dados do jogador e salvamento | Forte | `level`, `levelXp`, `equipped` ([dados-do-jogador.md](dados-do-jogador.md)) |
| Catálogo de poderes | Forte | Ids válidos ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |
| Economia | Forte (XP) | Fontes de XP ([economia.md](economia.md)) |

**Dependem deste sistema:** Combate (vida), Treino e Despertar, Missões e NPC (nível recomendado), HUD e interface, Sinergias entre estilos (Alpha).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| xpBase | 100 | 60–150 | Primeiros níveis lentos | Sobe 5 níveis no tutorial |
| xpExponent | 1,5 | 1,3–1,8 | Fim da curva parece infinito | Níveis finais banais |
| Nível do 2º espaço | 10 | 6–15 | Jogador desiste antes | Gancho perde valor |
| Nível do 3º espaço | 25 | 20–35 | — | — |
| levelCap (MVP) | 20 | 15–30 | Grind sem conteúdo novo | Teto cedo demais |
| hpPerLevel | 8 (Combate) | — | — | — |

*Interações:* `xpPerHour` (Economia) e a curva decidem quando o 2º espaço abre; mexer em XP de inimigos muda o gancho de ~3 h.

## Visual/Audio Requirements

Subir de nível: coluna de luz branca rápida no personagem, som curto e alegre, número do nível subindo no HUD. Espaço novo: ícone do espaço pisca na barra. Nenhum vermelho.

## Game Feel

O nível 10 deve parecer uma conquista: aviso grande, efeito, e o 2º espaço piscando chamando para a roleta.

## UI Requirements

Barra de XP com nível; 1 a 3 espaços na barra de habilidades (o ativo destacado, os bloqueados com cadeado e "Nv 10"/"Nv 25"); tela de poderes (Tab) com inventário e espaços para arrastar ou clicar.

📌 **UX Flag — Nível e espaços**: rodar `/ux-design` para a tela de poderes (Tab) na Pré-produção.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Vida por nível | [combate.md](combate.md) fórmula 1 | 100 + 8 × (nível − 1) |
| XP por fonte | [economia.md](economia.md) regras 1–3 | |
| Teclas 1/2/3, swapTime | [personagem-e-controles.md](personagem-e-controles.md) | |
| Não liberar equipado | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) Edge Cases | |
| Setup de até 3 poderes | `design/gdd/game-concept.md` Core Mechanics 3 | |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** nível 1 com 0 XP, **WHEN** ganha 100 XP, **THEN** vai para o nível 2 com 0 XP.
- **GIVEN** nível 10, **WHEN** calcula xp_to_next, **THEN** é 3.162.
- **GIVEN** nível 1 com 0 XP, **WHEN** ganha 11.106 XP de uma vez, **THEN** fica no nível 10 e o 2º espaço é liberado.
- **GIVEN** nível 20 (máximo), **WHEN** ganha 500 XP, **THEN** o nível e o XP de personagem não mudam.
- **GIVEN** `espirito_punho` no espaço 1, **WHEN** tenta pôr outro `espirito_punho` (outra raridade) no espaço 2, **THEN** é recusado.
- **GIVEN** nível 9, **WHEN** tenta equipar no espaço 2, **THEN** é recusado (bloqueado).
- **GIVEN** nível 5, **WHEN** calcula a vida máxima, **THEN** é 132.
- **GIVEN** um espaço ativo vazio, **WHEN** o jogador clica, **THEN** dá um soco básico de 5 de dano.

*Playtest:*

- **GIVEN** 5 playtesters novos, **WHEN** jogam até o 2º espaço, **THEN** o tempo médio fica entre 2 e 4 horas.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Nível recomendado e `levelCap` da Área 2 | Área 2 (Alpha) | Alpha |
| Recompensa extra em níveis marcantes (5, 15)? | Renan / Economia | Depois do primeiro playtest |
| XP real por hora | Playtest | Primeiro build jogável |
