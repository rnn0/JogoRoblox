# Personagem e controles

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este sistema define o personagem do jogador e como ele é controlado no PC: andar, pular, mirar com o mouse, combo no clique, habilidades em Q/E/R, esquiva no Shift, interagir e a câmera. É o que o jogador sente em cada segundo de jogo, então a resposta tem que ser imediata e previsível. Os controles vêm das decisões do Renan no protótipo testado.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `Rede e validação no servidor`, `Catálogo de poderes`

## Overview

O jogador usa o **próprio avatar do Roblox** como lutador (o art bible pede um lutador simples, e o poder é que tem corpo e cor). Ele anda com WASD, mira com o mouse e luta com clique, Q, E, R e Shift. A câmera segue o personagem em terceira pessoa, e a mira é sempre o ponto do mundo sob o mouse, não a direção em que o personagem olha. Cada entrada vira uma intenção enviada ao servidor (Rede e validação), com a animação já mostrada na hora no cliente. Celular fica para o Vertical Slice (sistema Controles de celular); este documento cobre teclado e mouse.

*Escolhas de enquadramento (modo guided): visão do jogador + regras técnicas; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisão tomada por mim: usar o avatar do próprio jogador (mais identificação e melhor para clipes); dá para trocar por um corpo padrão se o Renan preferir.*

## Detailed Design

### Core Rules

**Mapa de teclas (PC)**

| Tecla | Ação | Observação |
|---|---|---|
| W A S D | Andar | Padrão do Roblox |
| Espaço | Pular | Padrão do Roblox |
| Mouse (mover) | Mirar | Mira = ponto do mundo sob o cursor |
| Clique esquerdo | M1 (combo de 4 golpes) | Segurar repete o combo |
| Q / E / R | Habilidades 1, 2 e 3 do poder equipado | Valores no Catálogo |
| Shift (esquerdo ou direito) | Esquiva | Shift Lock do Roblox fica desligado |
| F | Interagir (NPC, pegar Fragmento do mapa) | Só aparece perto de algo interagível |
| 1 / 2 / 3 | Trocar o poder ativo entre os espaços de poder | Espaços liberados por nível |
| Tab | Abrir a tela de poderes | Sistema HUD |
| Botão "ROLAR PODER" | Abrir a roleta | Na tela, não em tecla |

**Regras**

1. **Mira pelo mouse:** a direção de mira é a linha do personagem até o ponto do mundo sob o cursor, **no plano horizontal** (fórmula 1). Se o cursor aponta para o céu ou está a menos de 0,5 stud do personagem, usa-se a direção da câmera.
2. **Quem vira para a mira:**
   - Estilos de **perto** (Broca): o corpo vira para a mira ao usar M1 ou habilidade.
   - Estilos **a distância** (Espírito): o corpo **não** vira; o espírito é que se posiciona e bate na direção da mira, e o jogador continua andando livre (decisão do Renan no protótipo).
3. **M1:** cada clique faz o próximo golpe do combo (1→2→3→4). O 4º é o golpe final, mais forte. O combo volta ao 1º se passar `comboReset` (1,0 s) sem clicar. Segurar o botão repete o combo no ritmo do `m1Cooldown`.
4. **Fila de entrada:** um clique, Q/E/R ou Shift apertado até `inputBuffer` (0,15 s) antes de a ação atual terminar fica guardado e sai assim que possível. Só a última entrada fica na fila.
5. **Esquiva (Shift):** dá um impulso curto na direção das teclas de movimento; sem tecla apertada, para trás. Durante `dodgeIFrames` (0,4 s) o personagem não recebe dano (se o servidor aceitou). Recarga `dodgeCooldown` (1,2 s). A esquiva pode cancelar o fim de um M1 e também uma habilidade em preparação, antes do golpe sair (Habilidades Q/E/R, regra 3: a recarga é gasta mesmo assim).
6. **Não pode durante:** atordoado (Combate) → nada além de andar devagar; morto → nada; tela da roleta aberta → luta bloqueada, andar permitido; preparando habilidade (`windup`) → não pode usar outra habilidade nem M1 (só esquivar).
7. **Câmera:** terceira pessoa padrão do Roblox, zoom entre `camMinZoom` 10 e `camMaxZoom` 28 studs, sem primeira pessoa (a mira pelo mouse precisa ver o personagem). Ao usar habilidade R, um leve aumento de campo de visão (efeito do protótipo) de no máximo 8°.
8. **Velocidade:** `walkSpeed` 16 studs/s (padrão do Roblox). Sem corrida no MVP. Altura de pulo padrão.
9. **Interagir (F):** aparece um aviso "F — Falar" ou "F — Pegar" quando o personagem está a até `interactRange` (8 studs) de um NPC ou Fragmento. O servidor confere a distância (Rede e validação, regra 8).
10. **Renascer:** ao morrer, o personagem volta no ponto de renascimento da área depois de `respawnTime` (5 s), com vida cheia e todas as recargas zeradas. Nada é perdido ao morrer no MVP.
11. **Shift Lock desligado** em `StarterPlayer.EnableMouseLockOption = false`, porque usa o Shift (descoberto no protótipo).

### States and Transitions

| Estado | Entra quando | Pode | Sai para |
|---|---|---|---|
| Livre | Padrão | Andar, pular, M1, Q/E/R, esquivar, interagir | Atacando, Preparando, Esquivando, Atordoado, Morto, Menu |
| Atacando (M1) | Clique | Andar devagar (50%), esquivar no fim, encadear M1 | Livre, Esquivando |
| Preparando (habilidade) | Q/E/R aceito | Andar (Espírito) ou parado (Broca), nada de outra habilidade | Livre ao terminar |
| Esquivando | Shift aceito | Nada (impulso), invencível por 0,4 s | Livre |
| Atordoado | Golpe forte de inimigo (Combate) | Andar a 30% | Livre |
| Menu (roleta, poderes) | Tela aberta | Andar | Livre ao fechar |
| Morto | Vida 0 | Nada | Livre ao renascer (5 s) |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Rede e validação | Recebe as intenções (`M1`, `Ability`, `Dodge`, `PickUpFragment`, `Accept`); a mira vai como vetor normalizado |
| Catálogo de poderes | Modo de M1 (perto/a distância) decide a regra 2; cooldowns e `windup` das habilidades |
| Combate | Atordoamento, morte, vida; aceita ou nega golpes |
| Habilidades Q/E/R | Usa o estado "Preparando" e as habilidades de movimento (ex.: Investida) |
| Nível e espaços de poder | Teclas 1/2/3 só funcionam nos espaços liberados |
| HUD e interface | Avisos de "F", ícones de recarga, botão da roleta, tela Tab |
| Controles de celular (VS) | Mapeia cada ação desta tabela para botões na tela |

## Formulas

**1. Direção de mira**

The aim_dir formula is defined as:

`aim_dir = normalize(flat(mouseHit − rootPos))`, onde `flat(v) = (v.X, 0, v.Z)`; se `|flat(mouseHit − rootPos)| < aimMinDist`, então `aim_dir = normalize(flat(cameraLook))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| mouseHit | Vector3 | mundo | calculated | Ponto do mundo sob o cursor |
| rootPos | Vector3 | mundo | calculated | Posição do personagem |
| aimMinDist | float | 0,5 stud | constant | Abaixo disso a direção do mouse não é confiável |
| cameraLook | Vector3 | unitário | calculated | Para onde a câmera olha |

**Output Range:** sempre um vetor horizontal de tamanho 1 (o que a Rede e validação exige: 0,9–1,1). Nunca zero, por causa do caso de reserva.
**Example:** personagem em (0,5,0), cursor em (10,0,0) → flat = (10,0,0) → aim_dir = (1,0,0).

**2. Distância da esquiva**

The dodge_distance formula is defined as:

`dodge_distance = dodgeSpeed × dodgeDuration`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| dodgeSpeed | float | 40–80 studs/s | data file | Velocidade do impulso |
| dodgeDuration | float | 0,15–0,3 s | data file | Duração do impulso |
| dodgeIFrames | float | 0,4 s | data file | Invencibilidade (dura mais que o impulso de propósito) |
| dodgeCooldown | float | 1,2 s | data file | Recarga |

**Output Range:** 6 a 24 studs. Com os valores do protótipo (60 × 0,22) = **13,2 studs**.
**Example:** 60 studs/s por 0,22 s = 13,2 studs; invencível de 0 a 0,4 s, ou seja, 0,18 s a mais depois de parar, para perdoar o atraso de rede.

*Relação com Rede e validação:* a folga de movimento (`dodgeAllowance`) de lá precisa ser ≥ a maior distância de esquiva ou habilidade de movimento aceita. A Investida da Broca anda 70 × 0,4 = 28 studs; por isso a folga passa a ser "a distância da ação aceita + 4 studs" (corrigido no GDD de Rede).

**3. Ritmo do combo M1**

The m1_combo_time formula is defined as:

`m1_combo_time = comboLength × m1Cooldown`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| comboLength | int | 3–5 | data file | Golpes no combo (4) |
| m1Cooldown | float | 0,25–0,45 s | data file | Tempo entre golpes (0,3) |
| comboReset | float | 0,8–1,5 s | data file | Sem clicar por esse tempo, o combo volta ao início |

**Output Range:** 0,75 a 2,25 s por combo; atual **1,2 s**. `comboReset` precisa ser maior que `m1Cooldown`, senão o combo nunca passaria do 1º golpe.
**Example:** 4 × 0,3 = 1,2 s para o combo completo (usado no orçamento de dano do Catálogo).

## Edge Cases

- **If o cursor está sobre a interface (botão da roleta, HUD)**: o clique vai para a interface e não dispara M1 (`gameProcessedEvent`).
- **If o jogador aperta Shift e Q no mesmo frame**: a esquiva tem prioridade. Pela regra 4, o Q só fica na fila se for apertado nos últimos 0,15 s da esquiva; como a esquiva dura 0,22 s, um Q apertado no mesmo frame é descartado.
- **If o jogador esquiva contra uma parede**: o impulso para na parede; a invencibilidade dura o tempo normal.
- **If o jogador esquiva no ar**: permitido uma vez por pulo; o impulso é só horizontal.
- **If o cursor aponta para um inimigo muito acima ou abaixo**: a mira continua horizontal (fórmula 1). Golpes de área cobrem a altura (definido no Catálogo).
- **If o jogador troca de poder (1/2/3) durante uma recarga**: cada poder tem recargas separadas; trocar não zera nem pula recargas. Troca leva `swapTime` 0,5 s, e não pode ser feita em "Preparando".
- **If a janela perde o foco (Alt+Tab) com uma tecla apertada**: todas as entradas seguradas são soltas.
- **If o jogador tenta abrir a roleta em combate** (levou ou deu dano nos últimos 5 s, HUD regra 6): o botão fica cinza e mostra o motivo. Fora de combate, abrir a roleta cancela o combo e bloqueia a luta até fechar.
- **If o jogador muda as teclas nas configurações do Roblox**: no MVP as teclas são fixas; remapear entra com Acessibilidade (Alpha).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Rede e validação no servidor | Forte | Formato das intenções e da mira ([rede-e-validacao.md](rede-e-validacao.md)) |
| Catálogo de poderes | Forte | Modo de M1 e dados das habilidades ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |

**Dependem deste sistema:** Combate, Controles de celular, e no uso diário Habilidades Q/E/R, HUD e Missões (tecla F).

*Nota de índice:* o índice listava Personagem e controles sem dependências; este documento adiciona Rede e Catálogo (atualizado no índice).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| walkSpeed | 16 | 14–20 | Inimigos não alcançam; mapa parece pequeno | Lento e cansativo |
| dodgeSpeed × dodgeDuration | 60 × 0,22 | 6–24 studs no total | Esquiva vira fuga de qualquer luta | Não sai da área de ataque |
| dodgeIFrames | 0,4 s | 0,25–0,5 s | Fácil demais; tira a exigência de tempo (Pilar 3) | Esquiva honesta falha por atraso de rede |
| dodgeCooldown | 1,2 s | 0,8–2,0 s | Jogador fica sem defesa | Esquiva o tempo todo |
| m1Cooldown / comboLength / comboReset | 0,3 / 4 / 1,0 | ver fórmula 3 | — | — |
| inputBuffer | 0,15 s | 0,1–0,25 s | Ações saem quando o jogador já desistiu | Cliques "engolidos" |
| camMinZoom / camMaxZoom | 10 / 28 | 8–40 | Personagem pequeno demais | Não vê inimigos em volta |
| interactRange | 8 | 6–12 | Pega coisas de longe | Precisa encostar |
| respawnTime | 5 s | 3–10 s | Morte frustra | Morte não pesa |

*Interações:* `dodgeIFrames` deve ser ≥ `dodgeDuration`; `comboReset` > `m1Cooldown`; distância da esquiva amarra a folga da Rede.

## Visual/Audio Requirements

Rastro de "fantasma" na esquiva (protótipo), na cor do estilo do poder ativo. Leve aumento de campo de visão no R. Aviso "F" claro sobre o objeto. Detalhes de efeitos no GDD de Efeitos e sons.

## Game Feel

- **Resposta:** animação e som do M1, habilidade e esquiva começam no **mesmo frame** do botão (previsão no cliente).
- **Peso:** o golpe final do combo tem pausa de impacto curta (≈ 0,05 s) e tremor leve de câmera; os golpes 1–3 não.
- **Esquiva:** curta e seca (0,22 s), com invencibilidade um pouco mais longa que o movimento, para a esquiva "perfeita" ser possível mas exigir tempo.
- **Mira:** a direção do golpe segue o mouse sem atraso; nenhuma suavização na mira.

## UI Requirements

Aviso "F — Falar / Pegar" no mundo; ícones de recarga de Q/E/R e Shift; botão ROLAR PODER; indicação do poder ativo (1/2/3). Detalhes no GDD de HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Intenções e mira | [rede-e-validacao.md](rede-e-validacao.md) | Regras 1, 6, 12, 14 e fórmula 3 (folga de movimento) |
| Modo de M1, cooldowns | [catalogo-de-poderes.md](catalogo-de-poderes.md) | Regra 1 do Catálogo, fórmula 3 (orçamento usa o combo) |
| Controles decididos | `design/gdd/game-concept.md`, `prototypes/luta-roleta-concept/REPORT.md` | Clique, Q/E/R, Shift, botão da roleta |
| Lutador simples | `design/art/art-bible.md` seção 1 | Avatar do jogador como lutador |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** personagem em (0,5,0) e cursor em (10,0,0), **WHEN** calcula a mira, **THEN** o resultado é (1,0,0).
- **GIVEN** cursor a 0,3 stud do personagem, **WHEN** calcula a mira, **THEN** usa a direção da câmera e o resultado tem tamanho 1 e Y = 0.
- **GIVEN** combo no 2º golpe, **WHEN** passam 1,1 s sem clique e o jogador clica, **THEN** sai o 1º golpe.
- **GIVEN** Shift e Q no mesmo frame, **WHEN** a entrada é processada, **THEN** a esquiva sai e o Q é descartado; **GIVEN** Q apertado 0,10 s antes do fim da esquiva, **THEN** o Q sai assim que a esquiva termina.
- **GIVEN** a configuração com `comboReset` 0,2 e `m1Cooldown` 0,3, **WHEN** o teste de configuração roda, **THEN** falha.

*Playtest (Studio, com evidência em `production/qa/evidence/`):*

- **GIVEN** o Guardião de Punho equipado, **WHEN** o jogador anda para um lado e clica do outro, **THEN** o corpo continua andando e o espírito bate na direção do mouse.
- **GIVEN** a Broca Espiral equipada, **WHEN** o jogador clica, **THEN** o corpo vira para o mouse antes do golpe.
- **GIVEN** nenhuma tecla de movimento, **WHEN** o jogador aperta Shift, **THEN** ele salta ~13 studs para trás e aparece o rastro na cor do estilo.
- **GIVEN** o jogador a 7 studs de um NPC, **WHEN** olha a tela, **THEN** aparece "F — Falar"; a 9 studs, não aparece.
- **GIVEN** o jogador morto, **WHEN** passam 5 s, **THEN** ele renasce com vida cheia e recargas zeradas.
- **GIVEN** qualquer ação de luta, **WHEN** o botão é apertado, **THEN** a animação começa no mesmo frame (gravação de tela a 60 fps).

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Avatar do jogador ou corpo padrão do jogo | Renan | Antes da arte do Vertical Slice |
| ~~Corrida (sprint) entra no jogo?~~ | Resolvido: sem corrida no MVP, mapa compacto ([area-1-e-mundo.md](area-1-e-mundo.md), regra 10) | — |
| Remapear teclas | Acessibilidade (Alpha) | Alpha |
| Layout dos botões no celular | Controles de celular | Vertical Slice |
