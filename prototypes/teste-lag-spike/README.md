<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping? -->
<!-- Date: 2026-12-08 -->

# Teste de lag (ADR-0001)

**Status:** em andamento. Falta rodar o teste no Studio e num servidor publicado.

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

## Como rodar num servidor publicado (o teste que conta)

1. No Studio, com o lugar aberto: **Arquivo → Publicar no Roblox**. Crie uma experiência nova chamada, por exemplo, "Teste de Lag". Pode deixar **privada**: o dono pode entrar.
2. Entre no jogo pelo **PC** (site ou app do Roblox, menu **Criações**) e jogue como no passo 3 acima, sem simulação (o lag é o real).
3. Entre pelo **celular usando 4G** (Wi-Fi desligado), na mesma conta ou com um amigo. Se o 4G for bom demais, teste num lugar com sinal fraco.
4. Os registros detalhados do servidor ficam no **console do desenvolvedor** (F9 no PC → aba **Servidor**).

## O que me mandar

Os prints do painel de cada rodada (Studio boa, Studio ruim, PC publicado, celular 4G), com a compensação ligada e desligada, e o que você **sentiu**: algum golpe "atravessou" o inimigo? Alguma esquiva que você jurava que pegou levou dano? Com os números eu ajusto o `Config` e marco o ADR-0001 como aceito ou proponho mudanças.

## Critérios (do ADR-0001)

- Golpes que pegaram na tela, registrados COM compensação: **≥ 95%** com ping ≤ 200 ms.
- Esquivas a tempo na tela, salvas COM compensação: **100%** com ping ≤ 250 ms.
- Pelo menos **1 esquiva perfeita** no celular.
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

*(preencher depois do teste)*
