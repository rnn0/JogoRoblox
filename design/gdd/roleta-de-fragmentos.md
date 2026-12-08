# Roleta de Fragmentos

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 2 (Sorte abre, treino fecha), Pilar 1 (O poder é seu)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

A Roleta transforma um Fragmento em um poder: o jogador aperta ROLAR PODER, escolhe o tipo de Fragmento, vê a animação de revelação e recebe um poder com uma raridade. Ela define as chances de cada raridade, como as chances aparecem na tela (regra do Roblox para itens aleatórios pagos), a garantia de Lendário, o efeito das poções de sorte e o que fazer com o poder que saiu. É a principal fonte de emoção do jogo e um dos momentos mais "clipáveis".

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Catálogo de poderes`, `Dados do jogador e salvamento`, `Rede e validação no servidor`

## Overview

Cada rolagem gasta 1 Fragmento e faz **dois sorteios independentes no servidor**: qual poder (pelo conjunto do Fragmento, Catálogo fórmula 2) e qual raridade (fórmula 1 deste documento). O resultado é gravado na hora (Dados do jogador, salvamento importante) e só então enviado ao cliente, que toca a animação de caça-níquel do protótipo. As chances completas ficam sempre visíveis antes de rolar, com os números vindos do mesmo dado que o servidor usa. Depois de **50 rolagens sem Lendário ou melhor**, a próxima é garantida Lendário ou Insano (garantia). Tirar um Insano dispara um aviso para todo o servidor e um efeito de tela cheia. Todo poder que sai vai para o inventário do jogador como um item separado; poderes repetidos podem ser liberados em troca de moeda.

Como Fragmentos também serão vendidos por Robux (Vertical Slice), a roleta segue desde já a [política de itens aleatórios pagos do Roblox](https://create.roblox.com/docs/production/monetization/paid-random-items): chances numéricas que somam 100% antes da compra, poções e garantia explicadas com números, e tratamento especial para jogadores de países onde isso é restrito.

*Escolhas de enquadramento (modo guided): dados + efeito no jogador; sem ADR; Player Fantasy não escrito (opcional no nível standard). Decisões tomadas por mim: garantia de Lendário em 50 rolagens e "liberar" repetidos por moeda; o Renan pode ajustar.*

## Detailed Design

### Core Rules

**Fluxo da rolagem**

1. O jogador aperta **ROLAR PODER** (botão pulsante do protótipo). Abre o painel da roleta com: os tipos de Fragmento que ele tem (com a quantidade), o tipo escolhido, um resumo das chances e o botão **Detalhes** com a tabela completa (regra 9).
2. O jogador escolhe o tipo de Fragmento e aperta **Rolar**. O cliente manda `Roll(fragmentType)` (Rede e validação).
3. O servidor confere: dados carregados, jogador fora de combate (HUD e interface, regra 6), tem esse Fragmento, inventário não está cheio (`powerStorageCap`), limitador de frequência, e (para Fragmento comprado) a política do jogador (regra 12).
4. O servidor sorteia o **poder** (Catálogo, fórmula 2) e a **raridade** (fórmula 1, com poção e garantia), gasta 1 Fragmento, adiciona o poder ao inventário com um `uid` novo, atualiza o contador da garantia e pede **gravação importante** (Dados do jogador). O Fragmento gasto e o poder novo vão na mesma gravação.
5. O servidor manda o resultado. O cliente toca a animação de revelação (`revealTime` 2,5 s; o jogador pode pular depois de 0,8 s clicando) e mostra o cartão do poder: nome, raridade com a cor do art bible, as 3 habilidades.
6. No cartão: **Equipar** (vai para o espaço ativo), **Guardar** (fica no inventário) ou **Liberar** (regra 7).

**Sorteio**

7. **Raridade e poder independentes** (Catálogo, regra 8). Chances base da raridade:

| Raridade | Chance base |
|---|---|
| Comum | 55% |
| Raro | 27% |
| Épico | 12% |
| Lendário | 5% |
| Insano | 1% |

*Mudança do protótipo (50/28/14/6/2): Insano caiu para 1% para durar mais como meta de longo prazo; o pilar 2 garante que Comum desperto continua competindo.*

8. **Garantia:** o jogador tem um contador `pityCount` de rolagens desde o último Lendário ou Insano. Se `pityCount` chegar a `pityThreshold − 1` (49), a próxima rolagem (a 50ª) sorteia só entre Lendário e Insano, na proporção das chances deles (5 : 1 → 83,3% Lendário, 16,7% Insano). O contador zera ao sair Lendário ou Insano, por garantia ou por sorte. O contador é um só para todos os tipos de Fragmento.
9. **Poção de sorte:** multiplica as chances de Raro, Épico, Lendário e Insano por `luckBonus` (1,10) e a Comum fica com o que sobra (fórmula 2). Só uma poção ativa por vez; o tempo restante aparece no painel.

**Mostrar as chances (política do Roblox)**

10. Antes de rolar, o painel mostra o resumo: a chance de cada raridade (já com poção, se ativa) e a chance de cada poder do Fragmento escolhido. O botão **Detalhes** (com o texto "Detalhes", não só um ícone) abre a tabela de **todos os resultados possíveis** (poder × raridade), cada um com sua % e somando 100%, e explica a garantia: "Lendário ou melhor garantido em X rolagens". Quando faltar 1 rolagem para a garantia, a tabela mostra as chances reais daquela rolagem (só Lendário e Insano).
11. Os números da tela vêm do **mesmo dado do servidor** (Catálogo + esta tabela), enviados no `State`. Nunca há números escritos à mão na interface.

**Fragmentos pagos e política regional**

12. O save guarda Fragmentos **ganhos** e **comprados** separados (`fragments.poder` e `fragments.poder_pago`, etc.). Ao rolar, usa-se primeiro o ganho; o painel mostra quantos de cada. Para jogadores com `ArePaidRandomItemsRestricted = true` (via `PolicyService:GetPolicyInfoForPlayerAsync`): a compra de Fragmentos e de poções de sorte por Robux fica **bloqueada** com uma mensagem, e eles continuam ganhando Fragmentos jogando normalmente (caminho gratuito). Poderes vindos de Fragmento comprado levam a marca `fromPaid = true`, para a Troca (futuro) respeitar `IsPaidItemTradingAllowed`.

**Resultado**

13. **Todo resultado é um item separado** no inventário, mesmo se for o mesmo poder e raridade de outro. A maestria e o Despertar são do tipo de poder (`powerId`), não da cópia (Treino e Despertar, regra 1): uma "Broca Espiral Lendária" nova já chega com todo o treino da "Broca Espiral Comum".
14. **Liberar:** troca um poder do inventário (não equipado) por MultiChips (moeda do jogo), pelo valor da raridade (`releaseValue`, definido na Economia). Liberar um poder Lendário ou Insano pede confirmação ("Tem certeza? Isso não pode ser desfeito"). Liberar nunca apaga a maestria nem o Despertar, que ficam guardados no `powerId`.
15. **Inventário cheio:** o botão Rolar fica desativado com "Inventário cheio (30/30). Libere um poder para rolar." O Fragmento não é gasto.
16. **Insano:** além do cartão, efeito de tela cheia Prisma Negro (art bible), som próprio e aviso para **todo o servidor**: "[Nome] tirou um poder INSANO: [Poder]!". **Lendário:** fanfarra só para o jogador, e aviso no chat local para quem está perto (40 studs).

### States and Transitions

Painel da roleta (cliente):

| Estado | Vai para |
|---|---|
| Fechado | Aberto (botão ROLAR PODER; luta bloqueada, andar permitido) |
| Aberto | Esperando servidor (Rolar), Fechado |
| Esperando servidor | Revelando (resultado chegou), Aberto (recusado, com mensagem) |
| Revelando (2,5 s, pulável após 0,8 s) | Resultado |
| Resultado | Aberto (Rolar de novo), Fechado (Equipar/Guardar/Liberar) |

Os novos dados chegam no `State` durante a revelação, mas a interface só mostra o resultado no fim da animação (protótipo: o resultado não pode vazar antes).

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Catálogo de poderes | Conjuntos de sorteio, raridades, nomes e cores |
| Dados do jogador | Gasta Fragmento + adiciona poder na mesma gravação; `pityCount`; inventário |
| Rede e validação | `Roll` passa pela sequência de checagem; sorteio só no servidor |
| Economia | Fontes de Fragmento, poções, valor de Liberar |
| Nível e espaços de poder | Equipar a partir do cartão |
| Loja e monetização (VS) | Venda de Fragmentos e poções; respeita a regra 12 |
| HUD e interface | Painel, Detalhes, animação, cartão, avisos |
| Efeitos e sons | Revelação, Insano, Lendário |
| Métricas (Alpha) | Registra cada rolagem para conferir as chances reais |

## Formulas

**1. Chance de cada raridade**

The rarity_chance formula is defined as:

`rarity_chance(r) = baseChance(r) × luck(r)` para Raro, Épico, Lendário e Insano, e `rarity_chance(Comum) = 100% − Σ das outras` (fórmula 2); se `pityCount = pityThreshold − 1`, só Lendário e Insano entram, normalizados: `rarity_chance(r) = baseChance(r) × luck(r) / Σ (baseChance × luck) de Lendário e Insano`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseChance(r) | float | 1–55% | data file | Tabela da regra 7 |
| luck(r) | float | 1,00 ou luckBonus | calculated | luckBonus para Raro+ com poção ativa; 1,00 para Comum e sem poção |
| luckBonus | float | 1,10 | data file (Economia) | Força da poção (decisão do Renan: fraca) |
| pityCount | int | 0–49 | Dados do jogador | Rolagens desde o último Lendário+ |
| pityThreshold | int | 50 | data file | Rolagem garantida |

**Output Range:** cada raridade entre 0 e 100%; a soma é sempre 100%. Sem poção: 55 / 27 / 12 / 5 / 1. Com poção: ver fórmula 2. Na garantia: 0 / 0 / 0 / 83,33 / 16,67.
**Example:** rolagem 50 sem Lendário: 5 / (5 + 1) = 83,33% Lendário, 1 / 6 = 16,67% Insano.

**2. Chances com poção de sorte**

The luck_adjusted formula is defined as:

`chance(r) = baseChance(r) × luckBonus` para r ∈ {Raro, Épico, Lendário, Insano}; `chance(Comum) = 100% − Σ das outras`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseChance(r) | float | ver regra 7 | data file | Chance base |
| luckBonus | float | 1,00–1,25 | data file | 1,10 no lançamento |

**Output Range:** com 1,10: Raro 29,7%, Épico 13,2%, Lendário 5,5%, Insano 1,1%, Comum 50,5%. O limite é `luckBonus` ≤ 2,22 (acima disso a Comum ficaria negativa: 45 × 2,22 ≈ 100); por segurança o teto do knob é 1,25.
**Example:** sem poção, Lendário ou melhor = 6%; com poção = 6,6% (+10% relativo, como decidido).

**3. Chance de um resultado exato (para a tabela Detalhes)**

The outcome_chance formula is defined as:

`outcome_chance(p, r) = power_pick_chance(p) × rarity_chance(r)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| power_pick_chance(p) | float | 0–1 | Catálogo fórmula 2 | Chance do poder no Fragmento |
| rarity_chance(r) | float | 0–1 | fórmula 1 | Chance da raridade |

**Output Range:** a soma de todos os (p, r) é 100% porque os dois sorteios são independentes. Valores exibidos com até 4 dígitos depois do primeiro dígito não-zero e o aviso "As chances são arredondadas; a soma exibida pode não ser exatamente 100%."
**Example:** Fragmento de Poder (4 poderes), Guardião do Tempo Insano = 25% × 1% = **0,25%**. Fragmento do mundo do Espírito, mesmo resultado = 50% × 1% = **0,5%**.

**4. Rolagens esperadas até um Lendário+ (regra de projeto)**

The expected_rolls formula is defined as:

`E[rolagens] = Σ_{k=1}^{pityThreshold} k × q^(k−1) × p_k`, com `q = 1 − p`, `p = chance de Lendário+`, e `p_50 = 1` (garantia)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| p | float | 0,06 (0,066 com poção) | fórmula 1 | Chance de Lendário ou Insano |
| pityThreshold | int | 50 | data file | Garantia |

**Output Range:** sem poção ≈ **15,9 rolagens** (sem garantia seriam 16,7); a garantia só é usada por ~4,8% dos jogadores (0,94⁴⁹). Insano sem garantia própria: média de 100 rolagens.
**Example:** a Economia usa isso para decidir quantos Fragmentos por hora o jogador ganha (alvo provisório: um Lendário+ a cada ~3–5 horas de jogo gratuito).

## Edge Cases

- **If o jogador fecha o jogo durante a animação**: o resultado já está salvo; ao voltar aparece "Você tirou [poder] enquanto estava fora" (Rede e validação).
- **If o servidor falha ao gravar depois do sorteio**: o resultado fica em memória e a gravação tenta de novo (Dados do jogador); o cliente só recebe o resultado depois que a gravação for aceita **ou** depois da 1ª tentativa falhar (para não travar a tela), com o aviso "salvando..." até confirmar.
- **If o conjunto do Fragmento está vazio**: rolar fica desativado (Catálogo, Edge Cases).
- **If a poção acaba no meio da animação**: vale a poção do momento do sorteio no servidor.
- **If o jogador clica Rolar várias vezes rápido**: o limitador (2 por vez, 1/s) e o estado "Esperando servidor" impedem rolagens duplicadas; cada rolagem aceita gasta exatamente 1 Fragmento.
- **If a garantia e a poção estão ativas juntas**: a garantia manda (só Lendário/Insano); a poção muda a proporção entre eles (5,5 : 1,1, ou seja, 83,3% / 16,7%, igual).
- **If um jogador restrito pela política tem Fragmentos comprados antes** (mudou de país ou a regra mudou): eles ficam guardados e não podem ser usados enquanto a restrição valer; os ganhos funcionam normalmente.
- **If o jogador tenta liberar o único poder equipado**: proibido; precisa equipar outro antes.
- **If o jogador não tem nenhum poder** (novo): o primeiro Fragmento grátis do onboarding funciona normalmente; a garantia não muda.
- **If um novo poder entra no catálogo**: as chances por poder mudam (Catálogo fórmula 2) e o painel mostra os novos números automaticamente (regra 11).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Catálogo de poderes | Forte | Conjuntos, raridades ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |
| Dados do jogador e salvamento | Forte | Fragmentos, inventário, `pityCount`, gravação importante ([dados-do-jogador.md](dados-do-jogador.md)) |
| Rede e validação no servidor | Forte | `Roll`, sorteio só no servidor ([rede-e-validacao.md](rede-e-validacao.md)) |

**Dependem deste sistema:** Economia, Loja e monetização, Loja de Fragmentos rotativa, HUD e interface, Missões (recompensas em Fragmento passam por aqui ao usar).

*Nota para Dados do jogador:* adiciona os campos `pityCount`, `fragments.*_pago` e `fromPaid` em cada poder (formato v1, ainda não publicado).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| Chances base | 55/27/12/5/1 | Insano 0,5–2%, Lendário 3–8% | Raros viram comuns, perdem valor | Frustração; ninguém vê Insano |
| pityThreshold | 50 | 30–100 | Garantia nunca importa | Lendário garantido demais, perde valor |
| luckBonus | 1,10 | 1,05–1,25 | Pago vira vantagem (Pilar 2) | Poção inútil |
| revealTime | 2,5 s | 1,5–4 s | Cansa em rolagens seguidas | Sem suspense |
| Pular animação após | 0,8 s | 0,5–1,5 s | — | — |
| Alcance do aviso de Lendário | 40 studs | 20–100 | Spam no chat | Ninguém vê |

*Interações:* `pityThreshold` e as chances decidem a fórmula 4, que a Economia usa para o ritmo de Fragmentos.

## Visual/Audio Requirements

*Lente do art-director:* animação de caça-níquel do protótipo (cartão com `UIScale` e `UIStroke`), girando nomes de poderes e cores de raridade e desacelerando até parar. A cor da borda acompanha a raridade que está passando. O som de "tique" do protótipo foi trocado por um mais suave e baixo (feedback do Renan). **Insano**: a tela escurece, o cartão vira Prisma Negro (núcleo #100C18, borda branca iridescente), som grave forte, raios brancos; feito para gravar (momento clipável). **Lendário**: brilho dourado #FFB21F e fanfarra curta. Nenhum vermelho na roleta (vermelho só para perigo).

📌 **Asset Spec** — rodar `/asset-spec system:roleta-de-fragmentos` depois do art bible completo.

## Game Feel

- O sorteio é instantâneo no servidor; o suspense é só da animação. Por isso o resultado nunca pode vazar antes do fim (protótipo).
- A desaceleração final deve passar "perto" de uma raridade alta antes de parar só quando o resultado for Épico ou menor e só às vezes (`nearMissChance` 0: **desligado no MVP**, para não enganar o jogador; decisão a revisitar com cuidado).
- Rolar de novo logo após um resultado deve ser 1 clique.

## UI Requirements

Painel da roleta, seletor de tipo de Fragmento (ganhos e comprados), resumo de chances, botão **Detalhes** com a tabela completa e a garantia, cartão de resultado com Equipar/Guardar/Liberar, confirmação de Liberar raro, aviso de inventário cheio, tempo restante da poção.

📌 **UX Flag — Roleta de Fragmentos**: na Pré-produção, rodar `/ux-design` para o painel, a tela Detalhes e o cartão antes dos épicos.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Conjuntos e raridades | [catalogo-de-poderes.md](catalogo-de-poderes.md) regras 5, 8 e fórmula 2 | |
| Gravação importante, inventário | [dados-do-jogador.md](dados-do-jogador.md) regras 7, 12 | `powerStorageCap` 30 |
| `Roll`, resultado fora do jogo | [rede-e-validacao.md](rede-e-validacao.md) regra 1 e Edge Cases | |
| Poção fraca | `design/gdd/game-concept.md` Monetization | +10% relativo |
| Cores e Prisma Negro | `design/art/art-bible.md` seção 4 | |
| Política de itens aleatórios pagos | [create.roblox.com](https://create.roblox.com/docs/production/monetization/paid-random-items) | Regras 10–12 |

## Acceptance Criteria

*Testes automáticos (lógica, gerador aleatório com semente injetada):*

- **GIVEN** sem poção e `pityCount` 0, **WHEN** 1.000.000 rolagens simuladas, **THEN** cada raridade fica a ±0,2 ponto percentual da tabela (55/27/12/5/1).
- **GIVEN** poção ativa, **WHEN** calcula as chances, **THEN** são 50,5 / 29,7 / 13,2 / 5,5 / 1,1 e somam 100.
- **GIVEN** `pityCount` 49, **WHEN** rola, **THEN** o resultado é Lendário ou Insano e `pityCount` vira 0.
- **GIVEN** `pityCount` 10, **WHEN** sai Lendário, **THEN** `pityCount` vira 0; **WHEN** sai Épico, **THEN** vira 11.
- **GIVEN** 1 Fragmento e inventário 29/30, **WHEN** rola, **THEN** gasta 1 Fragmento, inventário 30/30, e Fragmento e poder estão na mesma gravação.
- **GIVEN** inventário 30/30, **WHEN** tenta rolar, **THEN** é recusado, nenhum Fragmento é gasto e aparece a mensagem da regra 15.
- **GIVEN** um jogador com `ArePaidRandomItemsRestricted = true`, **WHEN** tenta comprar Fragmento por Robux, **THEN** a compra é bloqueada com mensagem; **WHEN** rola um Fragmento ganho, **THEN** funciona.
- **GIVEN** 1 Fragmento ganho e 1 comprado, **WHEN** rola, **THEN** gasta o ganho primeiro.
- **GIVEN** a tabela Detalhes do Fragmento de Poder, **WHEN** soma as 20 linhas, **THEN** dá 100% (antes de arredondar) e Guardião do Tempo Insano mostra 0,25%.

*Integração:*

- **GIVEN** o servidor com o Catálogo e esta tabela, **WHEN** o cliente abre Detalhes, **THEN** cada número na tela é igual ao calculado no servidor (nenhum número fixo na interface).
- **GIVEN** um jogador tira Insano, **WHEN** a animação termina, **THEN** todos os jogadores do servidor veem o aviso com o nome dele e do poder.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** uma rolagem, **WHEN** captura a tela no meio da animação, **THEN** o resultado final ainda não aparece em nenhum lugar da interface.
- **GIVEN** um Insano forçado no Studio, **WHEN** revela, **THEN** a captura mostra o efeito Prisma Negro de tela cheia e o aviso do servidor.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Garantia de 50 e "liberar por MultiChips" (decididas por mim) | Renan | Na revisão deste documento |
| Garantia própria para Insano (ex.: 300)? | Renan / Economia | GDD de Economia |
| ~~Valor de Liberar por raridade~~ | Resolvido ([economia.md](economia.md), regra 5) | — |
| ~~Fragmentos por hora de jogo gratuito~~ | Resolvido: ~5/h ([economia.md](economia.md), fórmula 1) | — |
| Pass "roleta rápida" e rolar vários de uma vez | Loja e monetização | Vertical Slice |
| `nearMissChance` (passar perto de raro antes de parar) | Renan, com cuidado ético | Depois do MVP |
