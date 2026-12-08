# Combate

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão), Pilar 2 (Sorte abre, treino fecha)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

O Combate define como golpes acertam, quanto dano causam, como inimigos e jogadores reagem (atordoar, empurrar, morrer), como o jogador se defende (esquiva, esquiva perfeita, contra-ataque) e quem ganha a recompensa de um inimigo derrotado. É o coração do loop de 30 segundos do jogo. Ele é desenhado para premiar quem lê o aviso do inimigo e esquiva na hora certa, não só quem tem número maior.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Rede e validação no servidor`, `Personagem e controles`, `Catálogo de poderes`

## Overview

Todo golpe (M1 ou habilidade) cria uma **área de acerto** no servidor, com forma e tamanho do Catálogo, na direção da mira. Cada inimigo dentro dela leva dano (fórmula do Catálogo), uma **reação** (atordoamento curto ou empurrão) e um efeito visual. Inimigos atacam com **aviso**: uma área vermelha com hachura que enche como um cronômetro, e o golpe só sai quando ela enche. Quem esquiva durante o aviso não leva dano; quem esquiva no **último instante** faz uma **esquiva perfeita**, um dos "momentos clipáveis" do jogo. Todo jogador tem uma **chance base de acerto crítico** (5%, dano ×1,5; decisão do Renan, 2026-12-08), igual para todos e sem depender de raridade, para dar um pico de emoção sem tirar o peso da habilidade (Pilar 3). No MVP jogadores não se machucam entre si; PvP fica na Arena (Vertical Slice).

*Escolhas de enquadramento (modo guided): visão do jogador + regras; a técnica de acerto sob latência é o ADR-0001; Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

**Golpes do jogador**

1. **Criação da área:** ao aceitar um golpe (Rede e validação), o servidor espera o `windup` do Catálogo (0 para M1) e então consulta a área (caixa, esfera ou linha) a partir da origem aceita do golpe (Rede, regra 10), na direção de mira recebida, contra os inimigos na posição em que o jogador os via (com limite) ou na atual ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)).
2. **Um acerto por alvo por golpe:** um mesmo golpe só acerta cada alvo uma vez, exceto habilidades com `hits > 1`, que acertam a cada `hitInterval` (do Catálogo) enquanto durarem.
3. **Dano:** `ability_damage` do Catálogo (base × raridade × despertar), e então o **crítico** (fórmula 5): cada acerto tem `critChance` de multiplicar o dano por `critMult`. O sorteio é feito no servidor, por acerto. Raridade e Despertar **não** mudam a chance nem o multiplicador no MVP (um futuro bônus de crítico precisa passar pela checagem do Pilar 2). Resultado inteiro, arredondado no final.
4. **Alvos válidos no MVP:** só inimigos (NPC hostis e chefes). Jogadores e NPCs amigáveis nunca são atingidos.
5. **Reações do alvo**, por golpe (definidas no Catálogo para cada golpe):
   - `leve` (M1 1–3): **atordoamento curto** `hitstunLight` 0,3 s (o inimigo para o ataque que estava preparando se ainda não passou de 50% do aviso) e empurrão de 6 studs/s.
   - `pesado` (M1 final, habilidades de impacto): atordoamento `hitstunHeavy` 0,6 s e empurrão forte para trás e para cima (protótipo: 90 para frente, 40 para cima).
   - `nenhuma` (golpes de muitos acertos, menos o último): só dano.
6. **Resistência (chefes):** chefes têm **postura**: acumulam o dano levado e só ficam atordoados quando passam `poiseThreshold` (fórmula 3). Inimigos comuns não têm postura.

**Ataques dos inimigos**

7. **Aviso obrigatório:** todo ataque inimigo que causa dano mostra uma área de aviso (art bible: vermelho #FF2A2A, hachura diagonal, enche de fora para dentro) por `enemyWindup` (0,6 s no protótipo; cada inimigo define o seu, mínimo 0,4 s) e toca um som de aviso. Não existe ataque inimigo sem aviso.
8. **O golpe inimigo** acerta quem está dentro da área quando o aviso termina de encher, e não estava invencível. Para ser justo com o ping, o servidor decide cada jogador um pouco depois (até 0,25 s), aceitando a hora em que a esquiva foi apertada ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)). O aviso vai para os clientes por atributos do inimigo (confiável), nunca pelo `Fx`.
9. **Dano no jogador:** `enemy_damage_to_player` (fórmula 2). O jogador fica atordoado 0,3 s em golpes `pesado` de inimigo; golpes leves não o atordoam.

**Defesa**

10. **Esquiva:** invencível por `dodgeIFrames` 0,4 s (Personagem e controles).
11. **Esquiva perfeita:** se o golpe inimigo teria acertado e a esquiva começou até `perfectWindow` (0,15 s) antes do aviso encher, é perfeita: aparece "PERFEITO!", efeito de câmera lenta **só visual e só para esse jogador** (0,4 s, a velocidade real do jogo não muda) e a recarga da esquiva é devolvida na hora. Não dá dano extra (Pilar 3: o prêmio é poder continuar atacando).
12. **Contra-ataque (Espírito, habilidade R do Guardião de Punho):** abre uma janela de 1,0 s; o primeiro golpe inimigo nela é anulado, o atacante leva o dano do contra-ataque e um atordoamento `pesado`. Se for nos últimos 0,15 s do aviso, também conta como perfeito (mesmo efeito da regra 11).

**Vida, morte e recompensa**

13. **Vida do jogador:** `player_max_hp` (fórmula 1). Fora de combate (sem levar dano por `regenDelay` 6 s) recupera `regenRate` 4% da vida máxima por segundo.
14. **Morte do jogador:** vida 0 → estado Morto → renasce em 5 s (Personagem e controles). Nada é perdido no MVP.
15. **Morte do inimigo:** vida 0 → morre e some em 1 s; renasce no seu ponto depois de `enemyRespawn` (Inimigos e IA).
16. **Crédito do abate:** todo jogador que causou pelo menos `creditThreshold` (10%) da vida máxima do inimigo recebe a recompensa **inteira** (XP, moeda, chance de Fragmento), sem dividir. Isso incentiva lutar junto, sem roubo de abate (Social, concept).
17. **Golpe final em chefe:** o último golpe que derruba um chefe toca a câmera lenta visual de 0,6 s para **todos** os jogadores que ganharam crédito (momento clipável).

### States and Transitions

Estado de combate de cada **inimigo**:

| Estado | Pode atacar | Leva dano | Vai para |
|---|---|---|---|
| Normal | Sim (começa aviso) | Sim | Avisando, Atordoado, Morto |
| Avisando (`enemyWindup`) | Golpe sai no fim | Sim | Normal (golpe saiu), Atordoado (cancelado), Morto |
| Atordoado | Não | Sim | Normal ao acabar |
| Morto | Não | Não | Removido; renasce depois |

O cancelamento por atordoamento leve só vale se o aviso está abaixo de 50% (regra 5); acima disso o golpe sai mesmo assim (o jogador não pode travar inimigos só com M1). Estados do **jogador**: ver Personagem e controles.

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Catálogo de poderes | Dano, área, `windup`, `hits`, reação de cada golpe |
| Rede e validação | Aceita o golpe; acerto calculado no servidor; efeitos por `Fx` |
| Personagem e controles | Esquiva e invencibilidade, estados Atordoado e Morto |
| Habilidades Q/E/R | Cada habilidade usa as regras 1–6; regras próprias (ex.: contra-ataque) |
| Inimigos e IA | Escolhem quando atacar; usam as regras 7–9; vida e `enemyRespawn` |
| Chefes | Postura (regra 6), golpe final (regra 17) |
| Treino e Despertar | Recebe XP de poder por dano causado e abates |
| Economia, Missões | Recebem o evento "abate" com a lista de quem tem crédito |
| Efeitos e sons | Impacto, avisos, câmera lenta, números de dano |
| HUD | Barra de vida, números de dano, "PERFEITO!" |

## Formulas

**1. Vida máxima do jogador**

The player_max_hp formula is defined as:

`player_max_hp = baseHp + hpPerLevel × (level − 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseHp | int | 100 | data file | Vida no nível 1 |
| hpPerLevel | int | 8 | data file | Vida ganha por nível |
| level | int | 1–maxLevel | Nível e espaços de poder | Nível do personagem |

**Output Range:** 100 no nível 1; 252 no nível 20 (`levelCap` do MVP, [nivel-e-espacos.md](nivel-e-espacos.md)). Nunca menor que 100.
**Example:** nível 10 = 100 + 8 × 9 = 172.

**2. Dano de inimigo no jogador**

The enemy_damage_to_player formula is defined as:

`enemy_damage_to_player = round(enemyBaseDamage × areaScale)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| enemyBaseDamage | int | 5–80 | data file (Inimigos e IA / Chefes) | Dano do golpe do inimigo |
| areaScale | float | 1,0–2,0 | data file (Área e mundo) | Multiplicador da área (Área 1 = 1,0) |

**Output Range:** 5 a 160. *Sem defesa do jogador no MVP* (o jogador se protege esquivando, Pilar 3).
**Example:** inimigo do protótipo (12) na Área 1 = 12. Um jogador nível 1 (100 de vida) aguenta 9 golpes; regra de projeto: **um inimigo comum nunca tira mais que 15% da vida de um jogador no nível esperado da área**, e um golpe de chefe nunca mais que 35%.

**3. Postura de chefe**

The poise_break formula is defined as:

`poise_break quando poise ≥ poiseThreshold`, com `poise(t) = max(0, poise(t₀) − poiseDecay × (t − t₀)) + dano recebido`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| poiseThreshold | int | 15–30% da vida máx. do chefe | data file (Chefes) | Dano acumulado para atordoar |
| poiseDecay | float | 1–5% da vida base por segundo (Área 1: 1%, [chefes.md](chefes.md)) | data file (Chefes) | Quanto a postura se recupera |
| hitstunBoss | float | 2,0 s | data file (Chefes) | Atordoamento quando a postura quebra |

**Output Range:** a postura fica entre 0 e o limite; ao quebrar, zera e o chefe fica atordoado 2 s (janela de dano para o grupo, momento de "abertura").
**Example** (ilustração da fórmula; os valores do chefe da Área 1 são 450 e 30/s, em [chefes.md](chefes.md)): chefe com 3.000 de vida, limite 20% = 600. Três jogadores causando 120/s cada (360/s) contra a recuperação de 150/s → acumulam 210/s → quebram a postura em ~2,9 s. Um jogador sozinho a 40/s nunca quebra (40 < 150), então chefes sozinhos são vencidos por esquiva e paciência, e em grupo têm aberturas (Social).

**4. Tempo para derrotar (regra de projeto)**

The time_to_kill formula is defined as:

`ttk = enemy_hp / (power_dps × rarityMult × awakenMult)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| enemy_hp | int | 60–5.000 | data file (Inimigos / Chefes) | Vida do inimigo |
| power_dps | float | 36–44 | Catálogo (fórmula 3) | Dano por segundo de um poder Comum |
| rarityMult, awakenMult | float | 1,00–1,25 / 1,00–1,50 | Catálogo / Treino | Multiplicadores |

**Alvos:** inimigo comum ≈ **3 s** com poder Comum não desperto (~120 de vida, como no protótipo); mini-chefe 15–25 s; chefe da área 60–120 s sozinho. Com Insano desperto o mesmo inimigo cai em 1,6 s: mais rápido, mas a mesma luta.
**Example:** 120 / 40 = 3,0 s; com Insano desperto 120 / (40 × 1,875) = 1,6 s.

**5. Acerto crítico**

The crit_damage formula is defined as:

`final_damage = round(ability_damage × (isCrit ? critMult : 1))`, com `isCrit = random() < critChance`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| ability_damage | float | 4–225 | Catálogo (fórmula 1) | Dano antes do crítico |
| critChance | float | 0,05 | data file | Chance base de crítico por acerto (igual para todos) |
| critMult | float | 1,5 | data file | Multiplicador do crítico |
| random() | float | 0–1 | calculated (servidor, gerador injetável para testes) | Sorteio do acerto |

**Output Range:** 4 a 338 por acerto. O dano médio sobe `critChance × (critMult − 1)` = **+2,5%**, então o orçamento de dano do Catálogo (36–44/s) passa a valer para o dano **médio com crítico**.
**Example:** golpe de base 20, Insano (25) → 25 normal, 38 com crítico (25 × 1,5 = 37,5 → 38).
*Limites:* com `critChance` 0 o jogo volta a ser sem crítico; nunca passar de 0,15 no MVP, senão a variação começa a decidir lutas de chefe mais que a esquiva (Pilar 3).

## Edge Cases

- **If o alvo morre no meio de um golpe de muitos acertos**: os acertos restantes param; o dano não "transborda" para outro alvo.
- **If dois golpes de jogadores diferentes matam o inimigo no mesmo frame**: os dois recebem crédito (se ambos passaram de 10%); o golpe que o servidor processou por último é o golpe final.
- **If um jogador causa 9% e outro 91%**: só o segundo recebe recompensa. Um jogador que causou menos de 10% vê "Ajude mais para ganhar recompensa" uma vez por luta.
- **If o inimigo renasce enquanto o jogador ainda está atacando o local**: o inimigo novo fica invencível por 1 s ao aparecer.
- **If o jogador é atingido por dois golpes inimigos no mesmo frame**: ambos causam dano; o atordoamento não acumula (vale o mais longo).
- **If o jogador esquiva um golpe que não ia acertá-lo**: não é perfeita (precisa de um golpe que teria acertado).
- **If o contra-ataque está ativo e chegam dois golpes juntos**: anula o primeiro processado; o segundo acerta normalmente.
- **If o jogador sai do jogo no meio de uma luta de chefe**: o dano que causou continua valendo para a postura, mas ele não recebe crédito (precisa estar no servidor no abate).
- **If o chefe tem a postura quebrada durante um aviso**: o ataque é cancelado (diferente da regra dos 50% dos comuns).
- **If o jogador fica parado sendo atingido por inimigos fracos para treinar (AFK)**: inimigos comuns não dão XP de poder se o jogador não causou dano nos últimos 10 s (anti-pilar: sem AFK farm).
- **If um golpe acerta um inimigo atrás de uma parede**: não acerta: um raio da origem do golpe até o alvo precisa passar livre pela geometria do mapa ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Rede e validação no servidor | Forte | Aceite dos golpes, acerto no servidor, `Fx` ([rede-e-validacao.md](rede-e-validacao.md)) |
| Personagem e controles | Forte | Estados, esquiva, renascer ([personagem-e-controles.md](personagem-e-controles.md)) |
| Catálogo de poderes | Forte | Dano, áreas, reações ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |
| Nível e espaços de poder | Forte (fórmula 1) | `level` |
| Treino e Despertar | Forte (dano) | `awakenMult` |

**Dependem deste sistema:** Habilidades Q/E/R, Inimigos e IA, Chefes, Efeitos e sons de combate, HUD e interface, Arena PvP, Raides em grupo.

*Nota de índice:* o índice lista Combate dependendo de Rede, Personagem e Catálogo; este documento também usa `level` (Nível) e `awakenMult` (Treino) como entradas de dados, sem criar dependência circular (esses sistemas não dependem do Combate para existir; Treino só recebe eventos).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| hitstunLight / hitstunHeavy | 0,3 / 0,6 s | 0,15–0,5 / 0,4–1,0 | Inimigos travados, luta fácil | Golpes não "pesam" |
| enemyWindup (mínimo) | 0,6 s (mín. 0,4) | 0,4–1,2 | Esquivar fica trivial | Impossível reagir com ping |
| perfectWindow | 0,15 s | 0,1–0,25 | "Perfeito" banal | Quase impossível com ping |
| baseHp / hpPerLevel | 100 / 8 | 80–150 / 5–15 | Inimigos não ameaçam | Morre demais |
| regenDelay / regenRate | 6 s / 4%/s | 4–10 s / 2–8% | — | Espera longa entre lutas |
| creditThreshold | 10% | 5–20% | Ajudante fica sem nada | Jogador "encosta" e ganha |
| poiseThreshold / poiseDecay | 15% / 1%/s (chefe da Área 1, [chefes.md](chefes.md)) | 10–25% / 0,5–3%/s | Chefe nunca abre | Chefe sempre atordoado |
| Alvos de ttk | 3 s comum | 2–5 s | Luta arrastada | Inimigo não é ameaça |
| critChance / critMult | 5% / 1,5 | 0–15% / 1,25–2,0 | A sorte decide lutas (Pilar 3) | Crítico não é notado |

*Interações:* `enemyWindup` e `perfectWindow` com o ping (Rede); `poiseDecay` decide se um jogador sozinho quebra postura; `ttk` depende do orçamento de dano do Catálogo.

## Visual/Audio Requirements

*Visão de arte (lente do art-director, aplicada aqui):*

- **Área de acerto do jogador** (art bible, Princípio 2): contorno sólido, preenchimento liso de 20%, **na cor do estilo** (Espírito #22E3D0, Broca #2BE36B), forma do golpe (círculo, cone, retângulo). Aparece no início do golpe (previsão no cliente) e some no impacto.
- **Aviso inimigo:** vermelho #FF2A2A, **hachura diagonal**, enche de fora para dentro como cronômetro, com som de aviso. Nunca confundir com a área do jogador (cor, padrão e movimento diferentes).
- **Impacto:** faísca curta na cor do estilo no ponto de acerto; golpe `pesado` com onda maior e tremor leve de câmera.
- **Números de dano:** brancos (#F2F0EA) sobre o alvo; **crítico** com número 40% maior, contorno na cor do estilo, pequeno salto e som de impacto mais agudo (nunca vermelho nem cor de raridade); o dano recebido pelo jogador em vermelho. Sem cor de raridade nos números (a raridade aparece na aura, não no dano).
- **Esquiva perfeita / golpe final:** câmera lenta visual de 0,4–0,6 s, leve dessaturação do fundo, texto "PERFEITO!" — feito para clipe de 15 s.
- **Som:** cada golpe tem som de saída (cliente, na hora) e som de impacto (quando o servidor confirma). O som de aviso inimigo é o mesmo para todos os inimigos (aprendizado rápido).

📌 **Asset Spec** — depois do art bible completo, rodar `/asset-spec system:combate` para listar efeitos, decals e sons.

## Game Feel

- **Impacto:** pausa de impacto (`hitstop`) de 0,05 s no golpe final do combo e em habilidades pesadas, só no personagem que bateu e no alvo.
- **Peso:** empurrões do protótipo (final: 90 + 40 para cima) ficam; os comuns empurram pouco (6) para não espalhar os inimigos.
- **Ritmo:** combo de 1,2 s; inimigo comum morre em ~3 s; sempre existe algo para esquivar a cada 2–3 s numa luta com 3 inimigos.
- **Leitura:** o jogador precisa conseguir prever **todo** dano que vai levar só olhando para a tela (regra 7).
- **Recompensa da habilidade:** esquiva perfeita devolve a esquiva; quem joga bem ataca mais tempo.

## UI Requirements

Barra de vida do jogador; barras de vida dos inimigos (só depois de levarem dano) e do chefe (fixa no topo, com barra de postura); números de dano; "PERFEITO!"; aviso "Ajude mais para ganhar recompensa". Detalhes no GDD de HUD.

📌 **UX Flag — Combate**: na Pré-produção, rodar `/ux-design` para a barra do chefe e os números de dano antes dos épicos.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Fórmula de dano | [catalogo-de-poderes.md](catalogo-de-poderes.md) fórmulas 1 e 3 | ability_damage, power_dps |
| Esquiva, estados | [personagem-e-controles.md](personagem-e-controles.md) | dodgeIFrames, Atordoado, Morto |
| Acerto no servidor | [rede-e-validacao.md](rede-e-validacao.md) regras 10–13 | Previsão no cliente; ADR-0001 |
| Cores e avisos | `design/art/art-bible.md` seções 3 e 4 | Área do jogador, aviso inimigo, vermelho só para perigo |
| Momentos clipáveis | `design/gdd/game-concept.md` Core Mechanics 8 | Esquiva perfeita, golpe final no chefe |
| Sem AFK farm | `design/gdd/game-concept.md` Anti-Pillars | Edge case de XP |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** sorteio de crítico injetado como verdadeiro e dano 25, **WHEN** o golpe acerta, **THEN** o dano é 38; **GIVEN** sorteio falso, **THEN** 25.
- **GIVEN** `critChance` 0,05 e 100.000 acertos simulados com semente fixa, **WHEN** conta os críticos, **THEN** ficam entre 4,8% e 5,2%.
- **GIVEN** nível 1, **WHEN** calcula a vida máxima, **THEN** é 100; **GIVEN** nível 10, **THEN** 172.
- **GIVEN** um golpe de 1 acerto e 3 inimigos na área, **WHEN** o golpe sai, **THEN** cada inimigo leva dano exatamente uma vez.
- **GIVEN** uma habilidade com `hits = 5` e um inimigo que morre no 3º, **WHEN** termina, **THEN** só 3 acertos foram aplicados e nenhum dano foi para outro alvo.
- **GIVEN** um inimigo avisando a 40% e um M1 leve acerta, **WHEN** processa, **THEN** o ataque inimigo é cancelado; **GIVEN** a 60%, **THEN** o ataque sai mesmo assim.
- **GIVEN** um golpe inimigo que acertaria o jogador, **WHEN** a esquiva começa 0,10 s antes do fim do aviso, **THEN** não há dano, a esquiva é perfeita e a recarga da esquiva volta a 0.
- **GIVEN** o mesmo caso com a esquiva 0,30 s antes, **THEN** não há dano e não é perfeita.
- **GIVEN** jogador A com 9% e B com 91% do dano, **WHEN** o inimigo morre, **THEN** só B recebe recompensa; **GIVEN** A com 10%, **THEN** os dois recebem a recompensa inteira.
- **GIVEN** chefe com 3.000 de vida, limite 600, recuperação 150/s, **WHEN** recebe 360/s, **THEN** a postura quebra entre 2,8 e 3,0 s; **WHEN** recebe 40/s, **THEN** nunca quebra.
- **GIVEN** jogador sem levar dano há 6 s com 50/172 de vida, **WHEN** passa 1 s, **THEN** a vida sobe ~6,9 (4% de 172).
- **GIVEN** um jogador que não causa dano há 10 s, **WHEN** um inimigo morre perto dele, **THEN** ele não ganha XP de poder.

*Integração:*

- **GIVEN** Guardião de Punho Insano não desperto, **WHEN** o Soco Distante (base 30) acerta sem crítico, **THEN** o número mostrado é 38 (30 × 1,25 = 37,5) e a vida do inimigo cai 38.
- **GIVEN** contra-ataque ativo, **WHEN** um inimigo ataca, **THEN** o golpe é anulado e o inimigo leva o dano do contra-ataque e fica atordoado 0,6 s.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** um inimigo atacando, **WHEN** captura a tela no meio do aviso, **THEN** a área é vermelha, com hachura, enchendo de fora para dentro, e diferente da área do jogador.
- **GIVEN** 3 playtesters novos, **WHEN** lutam 5 min na Área 1, **THEN** cada um consegue pelo menos 1 esquiva perfeita e diz o que significa o aviso vermelho sem explicação.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| ~~Compensação de atraso no acerto e linha de visão~~ | Resolvido no [ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) (Accepted) | — |
| Defesa/armadura do jogador em áreas avançadas | Alpha (Área 2) | Ao desenhar a Área 2 |
| PvP: dano entre jogadores, postura de jogador | Arena PvP | Vertical Slice |
| ~~`maxLevel` e `hpPerLevel` finais~~ | Resolvido: `levelCap` 20 no MVP, `hpPerLevel` 8 ([nivel-e-espacos.md](nivel-e-espacos.md)) | — |
| Câmera lenta visual funciona bem no celular | Controles de celular / Efeitos | Vertical Slice |
