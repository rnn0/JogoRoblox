<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again? -->
<!-- Date: 2026-12-08 -->

# Protótipo: luta + roleta (Despertar Multiverso)

**Status:** concluído em 2026-12-08, veredito **PROCEED** (ver [REPORT.md](REPORT.md))

## Hipótese

> Se o jogador lutar contra inimigos com combo de M1, uma habilidade e esquiva, usando um poder que acabou de rolar, a luta vai parecer impactante e ele vai querer rolar de novo. **Saberemos que é verdade se, em 10 minutos, ele usar a esquiva de propósito e pedir pra rolar outro poder sem ninguém mandar.**

Maior risco testado: a luta ser gostosa por si só. Conceito: `design/gdd/game-concept.md`.

## Como rodar

**Jeito rápido:** baixe [`LutaRoleta.rbxlx`](LutaRoleta.rbxlx) e dê dois cliques (ou, no Studio, **Arquivo → Abrir do arquivo**). Já vem com o chão, o spawn e os dois scripts. Aperte **Play**. A cada versão nova, baixe o arquivo de novo. (Gerado por `python3 build_place.py`.)

**Jeito manual (colar os scripts):**


1. Abra o **Roblox Studio** → **New** → **Baseplate**.
2. No painel **Explorer**, passe o mouse em **ServerScriptService**, clique no **+** e escolha **Script**. Renomeie pra `CombatServer`. Apague o `print("Hello world!")` e cole todo o conteúdo de [`CombatServer.server.luau`](CombatServer.server.luau).
3. No Explorer, abra **StarterPlayer** → passe o mouse em **StarterPlayerScripts** → **+** → **LocalScript**. Renomeie pra `CombatClient`. Apague o que vier escrito e cole todo o conteúdo de [`CombatClient.client.luau`](CombatClient.client.luau).
4. Abra a janela **Output** (aba **View** → **Output**) pra ver mensagens e erros.
5. Aperte **Play** (F5).

Se aparecer erro vermelho no Output, copie e cole na conversa que eu corrijo.

## Controles

| Tecla | O que faz |
|---|---|
| Clique | Combo de 4 golpes; o 4º é pesado e arremessa |
| Q / E / R | As 3 habilidades do seu poder (precisa ter rolado um) |
| Shift | Esquiva: dash curto com invencibilidade (andando, vai pra direção que você anda; parado, pula pra trás) |
| Botão **ROLAR PODER** (canto inferior direito) | Rola um poder com animação (gasta 1 Fragmento de Flecha; você começa com 3) |

O Shift Lock é desligado pelo script porque o Shift virou esquiva. Se mesmo assim o Shift travar a câmera, clique em **StarterPlayer** no Explorador e desmarque **EnableMouseLockOption** nas Propriedades.

Os golpes vão na direção do **mouse**. Os inimigos ficam **vermelhos** antes de atacar: é a hora de esquivar. Um golpe pesado cancela o ataque deles. Cada inimigo derrotado tem 40% de chance de dar um Fragmento.

### Habilidades

| Poder | Q | E | R |
|---|---|---|---|
| **Espírito Guardião** (o espírito flutua atrás de você e dá o combo com mais alcance, ideia do Renan) | **Rajada**: chuva de socos na direção do mouse (6s) | **Soco Distante**: o espírito avança longe e dá um soco pesado (4s) | **Contra-ataque**: por 1s, se um inimigo te atacar, o espírito bloqueia e revida forte (8s) |
| **Broca Espiral** | **Investida**: você avança girando a broca e atravessa os inimigos (6s) | **Broca Ascendente**: joga os inimigos da frente pro alto (5s) | **Broca Gigante**: uma broca enorme gira ao seu redor e arremessa todo mundo perto (12s) |

A raridade (Comum 50%, Raro 28%, Épico 14%, Lendário 6%, Insano 2%) aumenta o dano e muda a cor da aura e dos efeitos.

## O que observar enquanto joga

- Bater nos inimigos é gostoso? Dá sensação de impacto (números, tremida, arremesso)?
- Você esquivou **de propósito** quando o inimigo ficou vermelho?
- Quando acabou um Fragmento, deu vontade de caçar outro pra rolar de novo?
- Qual poder foi mais divertido? A raridade fez diferença que você sentiu?
- O que foi chato, confuso ou travado?

Dica: chame alguém que nunca viu o jogo, não explique nada além dos controles e só observe.

## O que foi cortado de propósito

Salvar progresso, níveis, despertar, menus, celular, compras, animações de verdade e sons próprios (usa só sons embutidos do Studio, que podem não tocar). Tudo é feito com blocos e efeitos simples.

## Limitação

Testando sozinho no Studio não há lag de rede. Isso mostra se a luta é **interessante**, não se ela vai parecer boa com jogadores reais em servidores com latência.

## Descobertas

Controles e habilidades respondem bem; Rajada do Espírito e Broca Ascendente foram as mais divertidas; a Broca Ascendente precisa de área de acerto visível; faltam efeitos e modelos. Detalhes em [REPORT.md](REPORT.md).
