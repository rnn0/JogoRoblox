<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again? -->
<!-- Date: 2026-12-08 -->

# Protótipo: luta + roleta (Despertar Multiverso)

**Status:** em andamento (escrito, ainda não jogado no Roblox Studio)

## Hipótese

> Se o jogador lutar contra inimigos com combo de M1, uma habilidade e esquiva, usando um poder que acabou de rolar, a luta vai parecer impactante e ele vai querer rolar de novo. **Saberemos que é verdade se, em 10 minutos, ele usar a esquiva de propósito e pedir pra rolar outro poder sem ninguém mandar.**

Maior risco testado: a luta ser gostosa por si só. Conceito: `design/gdd/game-concept.md`.

## Como rodar (uns 5 minutos)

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
| E | Habilidade do seu poder (precisa ter rolado um) |
| Q | Esquiva: dash curto com invencibilidade (andando, vai pra direção que você anda; parado, pula pra trás) |
| R | Rolar um poder (gasta 1 Fragmento de Flecha; você começa com 3) |

Os golpes vão na direção do **mouse**. Com o **Espírito Guardião**, o espírito fica flutuando atrás de você e é ele quem dá o combo e a habilidade, com mais alcance (ideia do Renan no primeiro teste). Os inimigos ficam **vermelhos** antes de atacar: é a hora de esquivar. Um golpe pesado (4º do combo ou final da habilidade) cancela o ataque deles. Cada inimigo derrotado tem 40% de chance de dar um Fragmento.

**Poderes:** Espírito Guardião (um espírito aparece e solta uma rajada de socos, com um soco final que arremessa) e Broca Espiral (você avança com uma broca que atravessa os inimigos). A raridade (Comum 50%, Raro 28%, Épico 14%, Lendário 6%, Insano 2%) aumenta o dano e muda a cor da aura.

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

_(preencher depois de jogar)_
