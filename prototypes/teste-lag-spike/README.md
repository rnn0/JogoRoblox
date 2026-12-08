<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping? -->
<!-- Date: 2026-12-08 -->

# Teste de lag (ADR-0001)

**Status:** concluído em 2026-12-08 com resultado **parcial** (Renan decidiu parar aqui). Ver Resultados.

## Hipótese

> Com a compensação do [ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md), golpes e esquivas batem com o que a tela mostra até ~250 ms de ping. **Saberemos que é verdade se**, com ping de 200 ms, pelo menos 95% dos golpes que pegaram na tela forem registrados e nenhuma esquiva feita a tempo na tela levar dano. Sem compensação, os números devem ficar claramente piores.

## O que tem na cena

- Um **inimigo** (um boneco cinza) que anda de um lado para o outro e, a cada ~3 s, faz um **aviso vermelho** no chão onde você está. Quando o aviso termina de encher, ele bate.
- **Clique** = golpe M1 na direção do mouse (aparece uma caixa turquesa).
- **Shift** = esquiva (no celular, botão **ESQUIVA**).
- **C** = liga ou desliga a compensação para o servidor todo (no celular, botão **Compensação**). **L** zera os números.
- Um **painel** no canto mostra o ping que o servidor mediu e compara o que **sua tela** mostrou com o que o servidor decidiu **com** e **sem** compensação. O servidor sempre calcula os dois jeitos; o C só escolhe qual vale de verdade (dano em você, letreiro na tela).
- Ao abrir, o servidor roda os **testes de unidade** das regras de tempo. O resultado aparece no painel ("37 ok, 0 falharam") e no Output.

## Como rodar no Studio

**Jeito rápido:** baixe [`TesteLag.rbxlx`](TesteLag.rbxlx) e dê dois cliques (ou no Studio: **Arquivo → Abrir do arquivo**).

**Com Rojo** (como você já faz): na pasta `prototypes/teste-lag-spike`, rode `rojo serve`, abra um **Baseplate** novo no Studio e conecte o plugin do Rojo.

Depois:

1. Abra a janela **Output** (aba **Exibir → Saída**). Confira a linha `[TesteLag] Testes de unidade: 37 ok, 0 falharam`. Se houver erro vermelho, copie e cole na conversa.
2. Simule o lag em **Arquivo → Configurações do Studio → Network** (em inglês: *Studio Settings → Network*). Use os valores sugeridos pelo Roblox:

   | Rodada | Latência (entrada/saída) | Jitter | Perda |
   |---|---|---|---|
   | Boa | 50 / 50 ms | 10 ms | 0% |
   | Ruim | 150 / 150 ms | 100 ms | 0,5% |

   Se o painel mostrar ping perto de 0 mesmo com isso ligado, use a aba **Testar → Clientes e servidores** com 1 jogador em vez do Play simples.
3. Aperte **Play**. Em cada rodada, jogue **3 minutos com a compensação LIGADA**, aperte **L** para zerar, troque com **C** e jogue **3 minutos DESLIGADA**. Antes de zerar, tire um print do painel.
4. Tente acertar o inimigo **enquanto ele anda** e esquivar **bem no fim** do aviso vermelho.

## Como rodar num servidor de verdade (o teste que conta, só no PC)

Sem celular, o jeito de juntar **servidor real do Roblox + ping ruim** é o **Team Test**: o jogo roda num servidor do Roblox, e a simulação de rede do Studio soma ao seu ping real.

1. No Studio, com o lugar aberto: **Arquivo → Publicar no Roblox**. Crie uma experiência nova, por exemplo "Teste de Lag". Pode deixar **privada**.
2. Ainda em **Configurações do Studio → Network**, deixe a rodada **Ruim** (150/150 ms, jitter 100 ms, perda 0,5%).
3. Na aba **Testar**, escolha **Team Test** e depois **Entrar no jogo** (*Start / Join Game*). O Studio abre uma janela de jogador ligada a um servidor real.
4. Jogue as duas rodadas de 3 minutos (compensação ligada e desligada), com print do painel em cada uma.
5. Sem simulação: entre no jogo publicado pelo **app do Roblox no PC** (menu **Criações**) e jogue 3 minutos com a compensação ligada. É o seu ping de verdade.
6. Os registros do servidor ficam no **console do desenvolvedor** (F9 → aba **Servidor**).

O celular fica para depois: quando alguém com celular puder jogar (um amigo, no playtest do Vertical Slice), repetimos a rodada 5 com ele.

## O que me mandar

Os prints do painel de cada rodada (Studio boa, Studio ruim, Team Test ruim, jogo publicado no PC), com a compensação ligada e desligada, e o que você **sentiu**: algum golpe "atravessou" o inimigo? Alguma esquiva que você jurava que pegou levou dano? Com os números eu ajusto o `Config` e marco o ADR-0001 como aceito ou proponho mudanças.

## Critérios (do ADR-0001)

- Golpes que pegaram na tela, registrados COM compensação: **≥ 95%** com ping ≤ 200 ms.
- Esquivas a tempo na tela, salvas COM compensação: **100%** com ping ≤ 250 ms.
- Pelo menos **1 esquiva perfeita** na rodada Ruim do Team Test (o celular fica para o playtest do Vertical Slice).
- "Acertos que NÃO pegaram na tela" devem ser raros (o servidor não deve dar golpes de graça).

## Arquivos

| Arquivo | O quê |
|---|---|
| `shared/Config.luau` | Todos os números (ADR-0001 e GDDs) |
| `shared/HitShapes.luau` | Testes de forma em Luau puro (caixa girada, esfera, círculo do aviso) |
| `server/LagComp.luau` | Regras de tempo do ADR (hora aceita, quanto voltar, espera do defensor, esquiva) |
| `server/PositionHistory.luau` | Histórico de posições do inimigo (20 por segundo, 1 s) |
| `server/RttEstimator.luau` | Média do ping medido pelo eco |
| `server/Tests.luau` | Testes de unidade das peças acima |
| `server/LagTestServer.server.luau` | Inimigo, golpes, esquiva, decisões com e sem compensação |
| `client/LagTestClient.client.luau` | Controles, aviso vermelho, painel |
| `build_place.py` | Gera o `TesteLag.rbxlx` |

Os módulos puros são candidatos a virar código de verdade em `src/`, mas pela regra de protótipos eles serão **reescritos**, não copiados.

## Resultados

**Rodada única, 2026-12-08, Studio (Play), sem atraso simulado.** O ping real era baixo. A estimativa de ping começou em ~690 ms (medição pegando o carregamento) e foi caindo até ~55 ms, então o servidor rebobinou 160–250 ms durante a rodada. Isso foi corrigido depois (primeiros 5 s ignorados).

| Medida | Resultado |
|---|---|
| Testes de unidade | 37 ok, 0 falharam (primeira compilação do Luau, no Studio) |
| Golpes que pegaram na tela, registrados COM compensação | 23 de 23 (100%) |
| Os mesmos golpes, SEM compensação | 10 de 23 (43%) |
| Acertos que não pegaram na tela, mas valeram COM compensação | 3 (com o ping inflado; a tolerância de 1 stud e o rebobinar exagerado explicam) |
| Esquivas perto de um golpe | nenhuma (não testado) |

**O que isso mostra:** mesmo com ping baixo, o inimigo que a tela mostra está atrás do servidor (suavização do Roblox), e conferir só a posição atual erra mais da metade dos golpes. A regra das duas posições do ADR resolveu todos os casos vistos.

**O que NÃO foi validado** (fica para o playtest do Vertical Slice):
- Atraso alto (150/150 ms) no Studio ou no Team Test.
- Esquiva e esquiva perfeita com lag (a espera do defensor).
- Celular.
- Acertos "de graça" com o ping medido certo: conferir se continuam raros.

**Veredito:** seguir com o ADR-0001. Os números do `Config` são o ponto de ajuste se o playtest mostrar problema.
