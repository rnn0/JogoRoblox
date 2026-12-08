# Catálogo de poderes

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 1 (O poder é seu), Pilar 2 (Sorte abre, treino fecha), Pilar 4 (Homenagem, não cópia)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

O Catálogo de poderes é a lista, em dados, de tudo que um poder é: estilos, poderes, as 3 habilidades de cada um, as raridades e quais poderes cada tipo de Fragmento pode sortear. O jogador nunca abre o catálogo, mas tudo que ele rola, usa e desperta vem daqui. Ele existe para que adicionar um poder novo seja só acrescentar dados, e para que combate, roleta e interface leiam os mesmos números do mesmo lugar.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None` (dependentes: Combate, Habilidades Q/E/R, Roleta de Fragmentos, Nível e espaços de poder, Treino e Despertar, HUD e interface)

## Overview

O catálogo é uma tabela de dados lida pelo servidor (e copiada para o cliente só para exibição) que define cada **estilo** (Espírito Guardião, Broca Espiral), cada **poder** dentro do estilo, as **3 habilidades** (Q/E/R) e o golpe básico (M1) de cada poder, e as **5 raridades** (Comum a Insano) com sua cor e seu bônus. Também define os **conjuntos de sorteio** de cada Fragmento: o Fragmento de Poder comum sorteia entre todos os poderes ativos, e o Fragmento de mundo sorteia só os poderes do estilo daquele mundo. Para o jogador, o efeito é direto: é o catálogo que faz cada poder ter nome, cor, alcance e jeito de lutar próprios (Pilar 1). Raridade e poder são independentes: qualquer poder pode sair em qualquer raridade, e a raridade dá a cor e um bônus pequeno, porque o salto grande de força vem do Despertar (Pilar 2). Sem o catálogo, cada sistema teria seus próprios números, e a % mostrada na roleta, o dano no combate e o texto na tela poderiam discordar.

*Escolhas de enquadramento (modo guided): visão "dados + efeito no jogador"; sem ADR citado (ainda não existe nenhum); Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

**Estrutura dos dados**

1. **Estilo** tem: `id` (texto fixo, ex.: `espirito`), nome exibido, cor do estilo (do art bible), `worldId` (o mundo inspirado ligado a ele), modo de M1 (`perto` ou `a_distancia`) e `active` (se está no jogo).
2. **Poder** tem: `id` fixo (ex.: `espirito_punho`), `styleId`, nome exibido, descrição curta, golpe M1, 3 habilidades (Q, E, R), lista de formas de Despertar (no MVP, 1 forma) e `rollWeight` (peso no sorteio, padrão 1), e `active`.
3. **Habilidade** tem: tecla (Q/E/R), nome, tipo (`dano`, `movimento`, `contra-ataque`), `baseDamage`, `cooldown` em segundos, formato da área de acerto (`caixa`, `esfera` ou `linha`), tamanho, alcance, tempo de preparação (`windup`) e quantos acertos dá (`hits`). **Toda habilidade que causa dano tem uma área de acerto que é mostrada na tela** (regra do protótipo e do art bible).
4. **Raridade** tem: `id`, nome, ordem (1 a 5), cor (art bible) e `rarityMult` (bônus de dano). As chances de cada raridade **não** ficam aqui: são da Roleta de Fragmentos.
5. **Tipo de Fragmento** tem: `id` (`poder` ou `mundo_<styleId>`), nome exibido e a regra do conjunto de sorteio (todos os poderes ativos, ou os poderes ativos de um estilo).

**Regras**

6. **Ids nunca mudam e nunca são apagados.** O save do jogador guarda só ids (`powerId`, `rarityId`). Mudar o nome exibido é livre; mudar o id quebraria saves.
7. **Retirar um poder** = `active = false`. Ele sai de todos os conjuntos de sorteio, mas quem já tem continua usando.
8. **Raridade e poder são independentes.** A roleta sorteia o poder (pelo conjunto do Fragmento) e, separado, a raridade. Qualquer combinação existe (ex.: Broca Espiral Insano).
9. **Raridade muda só o dano e a cor.** Não muda cooldown, alcance, área de acerto nem habilidades (Pilar 3: a luta é igual para todos; Pilar 2: a raridade não decide sozinha).
10. **O Despertar muda a forma e é o salto grande.** O catálogo guarda qual forma cada Despertar tem (visual, área maior, habilidade melhorada); os números do bônus são do sistema Treino e Despertar.
11. **O servidor é a única fonte da verdade.** O cliente recebe uma cópia só para mostrar nomes, cores, cooldowns e áreas; nunca para calcular dano ou sorteio.
12. **Nomes seguem o Pilar 4**: arquétipo com nome próprio, sem nome oficial de anime e sem nome com letra trocada.

**Conteúdo do MVP** (nomes provisórios; Renan pode renomear)

| Estilo | Cor | Mundo | Poder (id) | M1 | Q | E | R |
|---|---|---|---|---|---|---|---|
| Espírito Guardião | #22E3D0 | mundo do Espírito | Guardião de Punho (`espirito_punho`) | a distância (o espírito faz o combo) | Rajada | Soco Distante | Contra-ataque |
| Espírito Guardião | #22E3D0 | mundo do Espírito | Guardião do Tempo (`espirito_tempo`) | a distância (o espírito faz o combo) | Lâminas Suspensas | Soco Temporal | Tempo Parado |
| Broca Espiral | #2BE36B | mundo da Broca | Broca Espiral (`broca_espiral`) | perto | Investida | Broca Ascendente | Broca Gigante |
| Broca Espiral | #2BE36B | mundo da Broca | Núcleo Espiral (`broca_nucleo`) | perto | Punho Foguete | Escudo Giratório | Perfuração Total |

O MVP pede 2 a 3 poderes por estilo; começamos com **2 por estilo** (4 no total) e um 3º por estilo fica como meta extra se o cronograma deixar. As linhas `espirito_punho` e `broca_espiral` são as do protótipo testado.

**Raridades**

| Ordem | Raridade | Cor (art bible) | rarityMult |
|---|---|---|---|
| 1 | Comum | #A3A8B0 | 1,00 |
| 2 | Raro | #3A62FF | 1,05 |
| 3 | Épico | #9A4DFF | 1,10 |
| 4 | Lendário | #FFB21F | 1,18 |
| 5 | Insano | Prisma Negro (#100C18 + borda branca iridescente) | 1,25 |

*Mudança em relação ao protótipo (1,0 a 1,8): o espaço entre Comum e Insano caiu para 25% para que um Comum desperto supere um Insano não desperto (ver Formulas).*

### States and Transitions

O catálogo em si não tem estados durante o jogo: ele é carregado quando o servidor liga e não muda até o próximo servidor. Cada poder tem só dois estados de publicação:

| Estado | Entra no sorteio | Quem já tem pode usar | Transição |
|---|---|---|---|
| Ativo (`active = true`) | Sim | Sim | → Retirado, numa atualização do jogo |
| Retirado (`active = false`) | Não | Sim | → Ativo, numa atualização do jogo |

Não existe estado "apagado" (regra 6).

### Interactions with Other Systems

| Sistema | O que recebe do catálogo | O que devolve | Dono da interface |
|---|---|---|---|
| Roleta de Fragmentos | Conjunto de sorteio de cada Fragmento, `rollWeight` de cada poder, lista de raridades | Nada (só lê) | Catálogo define os conjuntos; Roleta define as chances de raridade |
| Combate | `baseDamage`, área de acerto, `windup`, `hits`, modo de M1, `rarityMult` | Nada | Catálogo |
| Habilidades Q/E/R | As 3 habilidades de cada poder com cooldown e tipo | Nada | Catálogo |
| Treino e Despertar | Lista de formas de Despertar de cada poder | `awakenMult` (bônus do Despertar), usado na fórmula de dano | Treino e Despertar é dono do `awakenMult` |
| Nível e espaços de poder | Ids de poder válidos para colocar num espaço | Nada | Nível e espaços |
| Dados do jogador e salvamento | Lista de ids válidos (para checar saves) | Nada | Dados do jogador guarda só ids |
| HUD e interface | Nomes, descrições, cores, ícones, cooldowns, área de acerto para mostrar | Nada | Catálogo |
| Área e mundo / Economia | Qual estilo está ligado a cada mundo (`worldId`), para o Fragmento de mundo | Nada | Catálogo |

## Formulas

**1. Dano de uma habilidade**

The ability_damage formula is defined as:

`ability_damage = baseDamage × rarityMult × awakenMult`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseDamage | int | 4–120 | data file (catálogo) | Dano por acerto da habilidade ou do golpe M1 (o menor do MVP é o Escudo Giratório, 4) |
| rarityMult | float | 1,00–1,25 | data file (catálogo) | Bônus da raridade do poder |
| awakenMult | float | 1,00–1,50 (provisório) | data file (Treino e Despertar) | Bônus do Despertar; 1,00 sem despertar |

**Output Range:** 4 a 225 por acerto. Nunca é zero nem negativo, porque os três valores têm mínimo positivo; o servidor recusa ao carregar qualquer valor ≤ 0 (ver Edge Cases).
**Example:** um golpe com baseDamage 20, Insano (1,25), não desperto (1,00) = 25. O mesmo golpe Comum desperto (1,00 × 1,50) = 30. Insano desperto = 37,5, arredondado para 38.

*Arredondamento:* o resultado é arredondado para o inteiro mais próximo só no final.

*Checagem do Pilar 2 (limites):* Comum desperto (1,50) > Insano não desperto (1,25). Insano desperto (1,875) fica só 25% acima de Comum desperto (1,50), uma diferença que a habilidade do jogador cobre. Com os valores do protótipo (1,8), o Insano não desperto (1,8) passaria o Comum desperto (1,5) e quebraria o pilar. *awakenMult 1,50 confirmado em [treino-e-despertar.md](treino-e-despertar.md).*

**2. Chance de cada poder num Fragmento**

The power_pick_chance formula is defined as:

`power_pick_chance(p) = rollWeight(p) / Σ rollWeight(q) para todo q ativo no conjunto do Fragmento`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| rollWeight(p) | float | 0,1–10 | data file (catálogo) | Peso do poder p; padrão 1 |
| conjunto | lista | 1+ poderes ativos | calculated | Todos os ativos (Fragmento de Poder) ou os ativos de um estilo (Fragmento de mundo) |

**Output Range:** maior que 0 e até 1. Com conjunto vazio a soma é 0 (divisão por zero): esse Fragmento fica bloqueado (ver Edge Cases).
**Example:** Fragmento de Poder no MVP, 4 poderes com peso 1 = 25% cada. Fragmento do mundo do Espírito = 50% Guardião de Punho, 50% Guardião do Tempo.

*Esta % é a que a roleta mostra ao jogador por poder; a Roleta calcula a % de raridade em separado e as duas vêm do mesmo dado do servidor.*

**3. Orçamento de dano de um poder (regra de balanceamento)**

The power_dps_budget formula is defined as:

`power_dps = m1_dps + Σ (baseDamage(a) × hits(a) / cooldown(a)) para a em {Q, E, R}`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| m1_dps | float | 15–40 | calculated | Dano por segundo do combo M1 (dano do combo ÷ duração do combo) |
| baseDamage(a) | int | 4–120 | data file | Dano por acerto da habilidade a |
| hits(a) | int | 1–10 | data file | Quantos acertos a habilidade dá |
| cooldown(a) | float | 2–20 s | data file | Recarga da habilidade a |
| budgetTarget | float | 40 (provisório) | data file | Dano por segundo alvo de todo poder Comum não desperto |
| budgetTolerance | float | 0,10 | constant | Desvio aceito em relação ao alvo |

**Regra:** (o `power_dps` é o dano **médio**, já com o crítico base de +2,5% do GDD de Combate) todo poder ativo precisa ter `power_dps` entre `budgetTarget × 0,90` e `budgetTarget × 1,10` (36 a 44 com o alvo provisório). Poderes podem ser diferentes em alcance, área e estilo, mas não em dano total. Isso impede que um poder seja sempre a escolha certa (Pilar 1).
**Output Range:** 36 a 44 de dano por segundo por poder Comum não desperto. Cooldown nunca é 0 (mínimo 2 s), então não há divisão por zero.
**Example:** M1 de 8+8+8+16 = 40 de dano em 1,2 s ≈ 33/s; Q 30 dano/6 s = 5/s; E 20/4 s = 5/s; R 24/8 s = 3/s. Total ≈ 46/s: acima de 44, então o M1 ou uma habilidade precisa cair um pouco. (Valores do protótipo, que nunca foram balanceados; os valores do MVP estão em [habilidades-qer.md](habilidades-qer.md) e ficam entre 39,3 e 40,0.)

## Edge Cases

- **If o save de um jogador tem um `powerId` que não existe no catálogo**: o poder é trocado por um "poder perdido" que não pode ser usado nem sorteado, o jogador recebe 1 Fragmento de Poder de compensação e o caso é registrado no log. Isso só acontece por erro de dados, porque ids nunca são apagados (regra 6).
- **If o save tem um `rarityId` que não existe**: a raridade vira Comum e o caso é registrado no log.
- **If um poder é retirado (`active = false`) e o jogador já tem**: ele continua usando normalmente; o poder só sai dos sorteios.
- **If o conjunto de sorteio de um Fragmento fica vazio** (ex.: todos os poderes de um estilo retirados): esse tipo de Fragmento não pode ser usado; o botão de rolar fica desativado com o aviso "Nenhum poder disponível para este Fragmento", e o Fragmento não é gasto.
- **If um valor do catálogo está fora do intervalo** (`baseDamage` ≤ 0, `cooldown` < 2, `rollWeight` ≤ 0, raridade sem cor): o servidor recusa o catálogo ao ligar e usa a última versão válida; no Studio o erro aparece em vermelho no Output.
- **If um poder está fora do orçamento de dano** (fórmula 3): o teste automático do catálogo falha; o poder não pode ser publicado até ser ajustado.
- **If cliente e servidor têm versões diferentes do catálogo** (servidor atualizado, cliente antigo): o servidor vale. O cliente só mostra; se ele mostrar um cooldown errado, o servidor ainda bloqueia o uso antes da hora.
- **If o jogador tira um poder que já tem**: não é assunto do catálogo; a Roleta de Fragmentos decide (ex.: guardar duplicado ou converter).
- **If o Despertar de um poder não tem forma definida**: o poder não pode despertar e o Treino e Despertar mostra "Despertar em breve"; o teste do catálogo avisa (aviso, não erro) para todo poder ativo sem forma.

## Dependencies

**Este sistema depende de:** nenhum (camada Foundation). Usa só as cores do art bible (`design/art/art-bible.md`, seção 4).

**Dependem deste sistema:**

| Sistema | Tipo | Interface |
|---|---|---|
| Roleta de Fragmentos | Forte | Lê conjuntos de sorteio, `rollWeight`, lista de raridades |
| Combate | Forte | Lê `baseDamage`, área de acerto, `windup`, `hits`, modo de M1, `rarityMult` |
| Habilidades Q/E/R | Forte | Lê as 3 habilidades e cooldowns de cada poder |
| Treino e Despertar | Forte (nos dois sentidos) | Lê formas de Despertar; fornece `awakenMult` para a fórmula de dano |
| Nível e espaços de poder | Forte | Lê ids de poder válidos |
| Dados do jogador e salvamento | Forte | Valida ids salvos contra o catálogo |
| HUD e interface | Forte | Lê nomes, cores, ícones, cooldowns e áreas para mostrar |
| Economia / Área e mundo | Fraca | Lê `worldId` de cada estilo para o Fragmento de mundo |

Todos esses sistemas já têm GDD em `design/gdd/` e listam o Catálogo como dependência.

## Tuning Knobs

| Knob | Valor atual | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| rarityMult (Insano) | 1,25 | 1,15–1,35 | Insano não desperto passa Comum desperto (quebra Pilar 2) | Raridade deixa de importar; roleta perde emoção |
| rarityMult (Raro, Épico, Lendário) | 1,05 / 1,10 / 1,18 | sempre crescente entre 1,00 e o Insano | — | — |
| rollWeight por poder | 1 | 0,5–2 | Um poder aparece demais | Um poder fica quase impossível de tirar |
| budgetTarget | 40 | 30–60 | Inimigos morrem rápido demais (depende de Inimigos e IA) | Luta lenta e cansativa |
| baseDamage, cooldown, área por habilidade | ver tabela de cada poder | dentro do orçamento de dano | — | — |

*Interação:* `rarityMult (Insano)` e `awakenMult` (de Treino e Despertar) andam juntos: subir um exige checar o outro contra o Pilar 2.

## Visual/Audio Requirements

Mínimo para este sistema: cada estilo usa sua cor do art bible (Espírito #22E3D0, Broca #2BE36B) na área de acerto e nos efeitos; cada raridade usa sua cor na moldura e no nome. Os efeitos e sons de cada habilidade são do sistema Efeitos e sons de combate.

## Game Feel

Não se aplica diretamente (sistema de dados). A sensação de cada habilidade é definida em Combate e Habilidades Q/E/R.

## UI Requirements

O catálogo não tem tela própria. Ele fornece os textos e cores que a roleta, a barra de habilidades e o inventário de poderes mostram (sistema HUD e interface).

## Cross-References

| Este documento | Usa / é usado por | Elemento |
|---|---|---|
| Raridades (cores) | `design/art/art-bible.md` seção 4 | Cores Comum a Insano |
| Estilos (cores) | `design/art/art-bible.md` seção 4 | Espírito #22E3D0, Broca #2BE36B |
| Pilares 1, 2, 4 | `design/gdd/game-concept.md` | Regras 8, 9, 12 e fórmula 1 |
| Fragmento de mundo | `design/gdd/game-concept.md` (Core Mechanics 2 e 6) | Conjuntos de sorteio |
| awakenMult | [treino-e-despertar.md](treino-e-despertar.md) | Fórmula 1 (1,50) |
| Chances de raridade | [roleta-de-fragmentos.md](roleta-de-fragmentos.md) | Fórmula 2 só cobre o poder |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** o catálogo do MVP, **WHEN** o servidor liga, **THEN** ele carrega 2 estilos, 4 poderes, 12 habilidades e 5 raridades, sem erro no Output.
- **GIVEN** uma habilidade com baseDamage 20, raridade Insano (1,25) e awakenMult 1,00, **WHEN** o dano é calculado, **THEN** o resultado é 25.
- **GIVEN** baseDamage 20, raridade Comum e awakenMult 1,50, **WHEN** o dano é calculado, **THEN** o resultado (30) é maior que o do mesmo golpe Insano não desperto (25).
- **GIVEN** baseDamage 4 (mínimo), Comum, não desperto, **WHEN** o dano é calculado, **THEN** o resultado é 4 (nunca 0).
- **GIVEN** 4 poderes ativos com rollWeight 1, **WHEN** o Fragmento de Poder pede as chances, **THEN** cada poder tem 25% e a soma é 100%.
- **GIVEN** o Fragmento do mundo do Espírito, **WHEN** pede o conjunto, **THEN** só aparecem `espirito_punho` e `espirito_tempo`, 50% cada.
- **GIVEN** todos os poderes de um estilo com `active = false`, **WHEN** o Fragmento daquele mundo é usado, **THEN** o uso é recusado, o Fragmento não é gasto e a mensagem "Nenhum poder disponível para este Fragmento" é enviada.
- **GIVEN** um poder retirado que o jogador já tem, **WHEN** o jogador o equipa, **THEN** ele funciona normalmente, e ele não aparece em nenhum conjunto de sorteio.
- **GIVEN** um catálogo com uma habilidade de cooldown 0, **WHEN** o servidor tenta carregar, **THEN** ele recusa a versão nova, mantém a anterior e mostra o erro.
- **GIVEN** cada poder ativo, **WHEN** o teste de orçamento roda, **THEN** `power_dps` fica entre 36 e 44.
- **GIVEN** um save com `powerId` desconhecido, **WHEN** o jogador entra, **THEN** o poder vira "poder perdido", o jogador ganha 1 Fragmento de Poder e o log registra o id.
- **GIVEN** um save com `rarityId` desconhecido, **WHEN** o jogador entra, **THEN** a raridade vira Comum.

*Integração (com outro sistema):*

- **GIVEN** um poder Insano equipado, **WHEN** o jogador acerta um inimigo com uma habilidade, **THEN** o dano aplicado pelo Combate é igual ao da fórmula 1 com os valores do catálogo.
- **GIVEN** a roleta aberta, **WHEN** o jogador vê as %, **THEN** a % de cada poder é igual à da fórmula 2 calculada no servidor.

*Visual (captura de tela em `production/qa/evidence/`):*

- **GIVEN** cada poder do MVP, **WHEN** cada habilidade de dano é usada, **THEN** a área de acerto aparece na cor do estilo antes ou durante o golpe.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| ~~Valor final do `awakenMult`~~ | Resolvido: 1,50 ([treino-e-despertar.md](treino-e-despertar.md)) | — |
| ~~O que acontece ao tirar um poder repetido~~ | Resolvido: item separado, pode ser liberado ([roleta-de-fragmentos.md](roleta-de-fragmentos.md), regras 13–14) | — |
| Nomes finais dos 2 poderes novos (Guardião do Tempo, Núcleo Espiral) e das suas habilidades | Renan | Antes de produzir arte |
| `budgetTarget` final (40 é provisório) | Combate + Inimigos e IA | Depois do primeiro teste de balanceamento |
| ~~Qual mundo é a Área 1 do MVP~~ | Resolvido: mundo do Espírito ([area-1-e-mundo.md](area-1-e-mundo.md)) | — |
| Formato dos dados no código (ModuleScript, tipos Luau) | ADR | Na fase Technical Setup |
