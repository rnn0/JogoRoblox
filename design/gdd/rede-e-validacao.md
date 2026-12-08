# Rede e validação no servidor

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08 (ADR-0003)
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão): ganha quem joga melhor, não quem trapaceia; Pilar 2: sorte e progresso não podem ser forjados
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este sistema define como o cliente (o computador do jogador) e o servidor conversam, e o que o servidor confere antes de aceitar qualquer ação: golpes, habilidades, esquiva, roleta, missões e compras. O jogador sente que a luta responde na hora e que ninguém no servidor tem dano ou sorte impossíveis. Ele existe porque, no Roblox, um trapaceiro pode mandar qualquer pedido, com qualquer valor, quantas vezes quiser.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `Catálogo de poderes`, `Dados do jogador e salvamento`

## Overview

O cliente só manda **intenções** ("quero dar o M1 nesta direção", "quero rolar um Fragmento de Poder"), nunca resultados ("acertei 500 de dano", "tirei um Insano"). O servidor recebe cada intenção, passa por uma sequência fixa de checagens (frequência, formato, estado, regra do jogo) e só então executa e avisa o resultado. Para a luta parecer instantânea, o cliente já mostra a animação e a área de acerto na hora, mas quem decide se acertou e quanto de dano deu é sempre o servidor, como no protótipo. O guia oficial resume a regra: trate todo dado do cliente como possivelmente manipulado e faça do servidor a fonte da verdade ([táticas de segurança](https://create.roblox.com/docs/scripting/security/security-tactics)).

*Escolhas de enquadramento (modo guided): visão técnica com efeito no jogador; a técnica exata de acerto sob latência é o ADR-0001 (risco aberto do gate); Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

**Canais**

1. **Do cliente para o servidor**, um `RemoteEvent` **por ação**, em pastas por área em `ReplicatedStorage/Remotes` (ex.: `Remotes/Combat/M1`), criados pelo servidor a partir do esquema `NetSchema` ([ADR-0003](../../docs/architecture/adr-0003-remotes-e-validacao.md)):
   - `Combat`: `M1(aimDir, origin, pressTime)`, `Ability(slot, aimDir, origin, pressTime)`, `Dodge(moveDir, pressTime)` (`pressTime` = `GetServerTimeNow()` do botão; [ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md))
   - `Net`: `Ping(serverTime)` do servidor a cada 2 s; o cliente devolve na hora (mede o atraso de cada jogador). O eco passa pela fila como qualquer pedido, é aceito até durante o carregamento, e só vale se for o último `serverTime` mandado
   - `Roll`: `Roll(fragmentType)`
   - `Quest`: `Accept(questId)`, `TurnIn(questId)`, `Abandon(questId)`, `PickUpFragment(spawnId)`
   - `Loadout`: `Equip(slotIndex, powerUid)`, `Unequip(slotIndex)`, `SetActive(slotIndex)` (teclas 1/2/3), `Release(powerUid)` (Liberar)
   - `Npc`: `Buy(itemId)` (Mercador), `Awaken(powerId)` (Mestre), `UsePotion(potionType)`
   - `Shop` (Vertical Slice): só abre a janela de compra; a entrega é pelo `ProcessReceipt` do Roblox, nunca por pedido do cliente.
2. **Do servidor para o cliente:**
   - `State` (`RemoteEvent` confiável): dados que o HUD mostra (poderes, Fragmentos, nível, cooldowns).
   - `Result` (confiável): resultado de roleta, missão, despertar, mensagens.
   - `Fx` (`UnreliableRemoteEvent`): efeitos visuais de golpes para todos os jogadores por perto. Se um pacote se perder, some só um efeito, nunca dano ou progresso.
3. **Nenhum `RemoteFunction` do cliente para o servidor** que o servidor precise esperar, e nenhum do servidor para o cliente (um cliente que não responde travaria o servidor).
4. Lógica e dados ficam em `ServerScriptService` e `ServerStorage`; o cliente só recebe cópias de exibição.

**Sequência de checagem (todo pedido, nesta ordem)**

5. **Frequência:** o pedido passa pelo limitador da ação (fórmula 1). Acima do limite, é descartado em silêncio.
6. **Formato:** cada argumento tem tipo e faixa conferidos. Vetor de mira precisa ser `Vector3`, sem NaN nem infinito, com tamanho entre 0,9 e 1,1 (é normalizado depois). Textos e ids precisam estar numa lista conhecida (`slot` ∈ {Q, E, R}; `fragmentType` existe no Catálogo). Qualquer falha = descarte + 1 ponto de suspeita.
7. **Estado:** jogador com dados no estado "Carregado" (ver Dados do jogador), personagem vivo, não atordoado, com poder equipado no slot pedido, cooldown terminado no **relógio do servidor** (fórmula 2), Fragmento disponível etc. Falha = descarte sem suspeita (pode ser só atraso de rede).
8. **Regra do jogo:** distância e alcance calculados com a posição do personagem **no servidor** (ex.: NPC a até `npcRange` 12 studs, que é o aviso "F" de 8 studs de Personagem e controles mais folga para atraso; Fragmento no mapa a até 8 studs + `rangeTolerance`). Falha = descarte; distâncias absurdas dão suspeita.
9. **Execução:** o servidor aplica o efeito (dano, sorteio, recompensa) usando só valores do Catálogo e dos Dados do jogador, e avisa os clientes.

**Combate**

10. **Acerto decidido no servidor:** a área de acerto é calculada pelo servidor, a partir da `origin` mandada pelo cliente se ela estiver a até `originTolerance` (6 studs) da posição do personagem no servidor (senão, da posição do servidor), na direção de mira recebida, com tamanho do Catálogo. O cliente nunca diz quem acertou ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)).
11. **Previsão no cliente:** o cliente toca a animação, o som e mostra a área de acerto na hora em que o botão é apertado (sem esperar o servidor). O número de dano e o efeito de impacto só aparecem quando o servidor confirma.
12. **Esquiva:** o cliente move o personagem (física do Roblox é do cliente para o próprio personagem), mas a invencibilidade só vale se o servidor aceitou a esquiva (cooldown e estado), e conta a partir da hora em que o botão foi apertado, limitada pelo ping do jogador (regra 13). Distância da esquiva é checada pela regra 14.
13. **Atraso alto ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)):** o servidor volta no tempo a posição dos inimigos para conferir golpes do jogador e espera um pouco antes de aplicar golpes de inimigos, aceitando a hora da esquiva. Nos dois casos só o quanto o ping de cada jogador explica, nunca mais que `maxRewind` 0,25 s.

**Movimento**

14. **Checagem de movimento** ([ADR-0004](../../docs/architecture/adr-0004-autoridade-do-movimento.md), `MovementGuard`): o jogador continua movendo o próprio personagem (Server Authority desligado no MVP). A cada 0,5 s, o servidor compara quanto o personagem andou na horizontal com o máximo permitido (fórmula 3), quanto subiu (até a altura do pulo + 3 studs) e há quanto tempo está parado no ar (até 1,5 s); a cada frame confere se ele atravessou parede. Acima do limite, o personagem volta para a última posição válida; excesso pequeno (até 1,5× o limite) volta sem suspeita, acima disso +3. Esquiva, Investida e empurrões aceitos pelo servidor dão folga. Sem escadas, treliças nem água funda no MVP.

**Suspeita e punição**

15. Cada jogador tem um contador de **suspeita** que cai com o tempo (fórmula 4). Ao passar `suspicionKickThreshold`, o jogador é desconectado com "Conexão instável detectada" e o caso vai para o log com o motivo. Não existe banimento automático no MVP: banir é decisão humana, com os logs.
16. **Erro honesto não pune:** pedidos negados por estado (regra 7) ou levemente fora de alcance (até `rangeTolerance`) não somam suspeita. Só formato inválido, frequência muito acima do humano e movimento impossível somam.

### States and Transitions

Por jogador, para a rede:

| Estado | Aceita pedidos | Vai para |
|---|---|---|
| Conectando (dados carregando) | Não, tudo é descartado | Ativo, ou Desconectado |
| Ativo | Sim, com a sequência 5–9 | Sob suspeita, Morto, Desconectado |
| Morto | Só pedidos de interface (ex.: Equip fora de luta) | Ativo ao renascer |
| Sob suspeita (contador > metade do limite) | Sim, e tudo é registrado no log em detalhe | Ativo (contador cai), Desconectado |
| Desconectado | — | — |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Catálogo de poderes | Fonte de dano, alcance, área e cooldown usados na checagem e na execução |
| Dados do jogador | Fonte do que o jogador tem; toda mudança passa pelas funções de Dados |
| Personagem e controles | Lê a entrada do jogador e manda as intenções; recebe a confirmação |
| Combate, Habilidades Q/E/R | Usam a sequência 5–10 para cada golpe |
| Roleta de Fragmentos | O sorteio acontece só no servidor; o cliente recebe o resultado para animar |
| Missões e NPC, Economia | Distância ao NPC/Fragmento conferida no servidor |
| Efeitos e sons | Recebem `Fx` (não confiável) |
| HUD | Recebe `State` e `Result` |
| Métricas (Alpha) | Recebe os logs de suspeita |

## Formulas

**1. Limitador de frequência (balde de fichas)**

The rate_limit formula is defined as:

`tokens(t) = min(bucketSize, tokens(t₀) + refillRate × (t − t₀))`; o pedido passa se `tokens ≥ 1`, e gasta 1 ficha.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| bucketSize | int | 2–10 | data file (por ação) | Quantos pedidos seguidos o jogador pode mandar de uma vez |
| refillRate | float | 0,5–10 /s | data file (por ação) | Fichas que voltam por segundo |
| t − t₀ | float | ≥ 0 s | calculated (relógio do servidor) | Tempo desde o último pedido |

Valores por ação (MVP): M1 `bucketSize 4, refillRate 5/s` (o M1 tem recarga de 0,3 s ≈ 3,3/s; folga de 50% para atraso de rede); Ability `3, 2/s`; Dodge `2, 1/s`; Roll `2, 1/s`; Quest e Loadout `5, 2/s`; Npc `3, 1/s`.
**Output Range:** 0 a bucketSize fichas. Com refillRate > 0, nunca trava para sempre; com `t − t₀` negativo (relógio não volta no servidor) não acontece.
**Example:** trapaceiro manda 100 M1 em 1 s: passam 4 (balde cheio) + 5 (recarga) = 9, e os outros 91 são descartados. Os 9 ainda passam pela checagem de cooldown (fórmula 2), então só ~3 viram golpe.

**2. Cooldown com tolerância de rede**

The cooldown_ready formula is defined as:

`ready = (serverNow − lastUseServer) ≥ cooldown − cooldownGrace`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| serverNow | float | — | calculated | Relógio do servidor (`workspace:GetServerTimeNow()`, ADR-0003; permite mandar `cooldownEndsAt` ao cliente) |
| lastUseServer | float | — | calculated | Quando o servidor aceitou o último uso |
| cooldown | float | 0,3–20 s | data file (Catálogo) | Recarga da ação |
| cooldownGrace | float | 0,08 s | data file | Folga para pacotes que chegam juntos por oscilação da rede |

**Output Range:** verdadeiro/falso. `cooldownGrace` precisa ser menor que o menor cooldown (0,3 s); com 0,08 s, um M1 pode sair no máximo ~27% mais rápido num caso extremo de pacotes juntos, e nunca de forma contínua (a média continua limitada pela fórmula 1).
**Example:** Soco Distante, recarga 4 s, usado em 10,00 s. Novo pedido chega em 13,95 s: 3,95 ≥ 3,92 → aceito.

**3. Distância máxima de movimento**

The max_move formula is defined as:

`maxMove = walkSpeed × Δt × speedTolerance + dodgeAllowance`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| walkSpeed | float | 16 studs/s | data file (Personagem) | Velocidade normal |
| Δt | float | 0,5 s | data file | Intervalo da checagem |
| speedTolerance | float | 1,5 | data file | Folga para quedas, empurrões, atraso |
| dodgeAllowance | float | 0–32 studs | calculated | Se o servidor aceitou uma esquiva ou habilidade de movimento nesse intervalo: a distância dessa ação (Personagem e controles / Catálogo) + 4 studs; senão 0. Esquiva = 13,2 + 4 ≈ 17; Investida da Broca = 28 + 4 = 32 |

**Output Range:** 12 studs por checagem sem esquiva; ~29 com esquiva; 44 com a Investida da Broca. Queda livre é descontada (só a distância horizontal conta). Subida, tempo no ar e parede são checados à parte (ADR-0004).
**Example:** personagem andou 30 studs em 0,5 s sem esquiva aceita: 30 > 12 → volta para a última posição válida e +3 de suspeita.

**4. Suspeita**

The suspicion formula is defined as:

`suspicion(t) = max(0, suspicion(t₀) − suspicionDecay × (t − t₀)) + pontos do evento novo`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| suspicionDecay | float | 1 ponto / 10 s | data file | Quanto a suspeita cai com o tempo |
| pontos do evento | int | 1–5 | data file | Formato inválido 1; frequência > 3× o limite em 1 s 2; movimento impossível 3; distância absurda (> 5× o alcance) 5 |
| suspicionKickThreshold | int | 20 | data file | Limite para desconectar |

**Output Range:** 0 a ~25. Nunca negativo.
**Example:** um jogador com conexão ruim tem 2 correções de movimento por minuto: +6/min e −6/min → fica perto de 0. Um teleporte repetido (+3 a cada 0,5 s) passa de 20 em ~3,5 s → desconectado.

## Edge Cases

- **If o cliente manda um argumento NaN, infinito ou de tipo errado**: descartado, +1 suspeita (regra 6). Nunca chega a nenhum cálculo.
- **If o pedido chega antes dos dados carregarem**: descartado sem suspeita.
- **If o jogador morre com um pedido de habilidade a caminho**: o servidor descarta (estado: morto). O cliente desfaz a animação prevista.
- **If o cliente previu um golpe que o servidor negou** (cooldown por atraso): o cliente para a animação e devolve o ícone ao estado de recarga com o tempo que o servidor mandar. Nenhum dano aparece.
- **If dois jogadores pegam o mesmo Fragmento do mapa no mesmo instante**: vale o primeiro pedido que o servidor processar; o segundo recebe "Alguém pegou primeiro!".
- **If o jogador rola um Fragmento e cai a conexão antes do resultado chegar**: o sorteio e a gravação já aconteceram no servidor; o resultado aparece quando ele voltar (notificação "Você tirou X enquanto estava fora").
- **If um jogador legítimo com ping muito alto (> 400 ms) é corrigido pela checagem de movimento várias vezes**: a suspeita sobe só 3 por correção e cai 6 por minuto; um caso honesto raramente chega a 20. Se chegar, a mensagem é neutra ("Conexão instável") e não há banimento.
- **If um exploit permite mudar `walkSpeed` no cliente**: a fórmula 3 usa o `walkSpeed` do Catálogo/servidor, não o do cliente.
- **If o servidor fica lento (queda de frames)**: as checagens de tempo usam o relógio do servidor, então só ficam mais tolerantes, nunca punem.
- **If uma compra de Robux chega**: só o `ProcessReceipt` entrega (ver Dados do jogador); qualquer pedido de cliente dizendo "comprei" é ignorado.

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Catálogo de poderes | Forte | Valores de dano, alcance, área, cooldown ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |
| Dados do jogador e salvamento | Forte | Estado "Carregado" e funções de mudança ([dados-do-jogador.md](dados-do-jogador.md)) |

**Dependem deste sistema:** Combate, Roleta de Fragmentos, Loja e monetização, Troca entre jogadores (diretos, no índice); e na prática todo sistema que recebe pedido do cliente (Habilidades, Missões, Economia, Nível e espaços).

*Nota de índice:* o índice lista Rede e validação sem dependências; este documento adiciona Catálogo e Dados do jogador (atualizado no índice).

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| bucketSize / refillRate por ação | ver fórmula 1 | refillRate ≥ 1,3 × (1/cooldown) | Trapaça de frequência passa mais | Jogador legítimo perde golpes com ping oscilando |
| cooldownGrace | 0,08 s | 0,03–0,15 s (sempre < menor cooldown) | Ações levemente mais rápidas que o normal | Golpes negados com rede oscilando |
| speedTolerance | 1,5 | 1,2–2,0 | Trapaça de velocidade leve passa | Correções em jogadores honestos |
| suspicionKickThreshold | 20 | 10–40 | Trapaceiro fica mais tempo | Jogador honesto com rede ruim é desconectado |
| suspicionDecay | 1 / 10 s | 1/5 s – 1/30 s | Limite quase nunca é atingido | Erros honestos acumulam |
| rangeTolerance | +2 studs | 1–4 | Pega coisas de mais longe | Negações chatas com ping alto |

*Interações:* `cooldownGrace` precisa ficar abaixo do menor cooldown do Catálogo; `refillRate` do M1 depende de `m1Cooldown`.

## Visual/Audio Requirements

Nenhum próprio. O que o cliente mostra ao prever e ao ter um golpe negado está em Combate e HUD.

## Game Feel

A sensação a proteger é: **apertou, saiu na hora**. A previsão no cliente (regra 11) garante animação, som e área de acerto no mesmo frame do botão. O número de dano chega depois de uma ida e volta ao servidor (normalmente 50 a 150 ms), o que é aceitável porque o impacto visual principal já aconteceu.

## UI Requirements

Só as mensagens "Alguém pegou primeiro!", "Você tirou X enquanto estava fora" e "Conexão instável detectada" (texto final no HUD).

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Valores de combate | [catalogo-de-poderes.md](catalogo-de-poderes.md) | baseDamage, cooldown, área, alcance |
| Estado "Carregado", ProcessReceipt | [dados-do-jogador.md](dados-do-jogador.md) | Regras 8 e Edge Cases de compra |
| Acerto sob latência | [ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) | Regra 13 |
| Remotes e fila de checagem | [ADR-0003](../../docs/architecture/adr-0003-remotes-e-validacao.md) | Regras 1–9, 15–16 |
| Risco do gate | `production/gate-checks/2026-12-08-concept-to-systems-design.md` | Primeiro ADR = acerto sob latência |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** o limitador do M1 cheio (4 fichas, 5/s), **WHEN** chegam 100 pedidos em 1 s, **THEN** no máximo 9 passam pelo limitador.
- **GIVEN** um pedido `Ability` com `slot = "X"`, **WHEN** chega ao servidor, **THEN** é descartado e a suspeita sobe 1.
- **GIVEN** um `aimDir` com NaN, **WHEN** chega, **THEN** é descartado antes de qualquer cálculo de acerto, +1 suspeita.
- **GIVEN** um `aimDir` de tamanho 50, **WHEN** chega, **THEN** é descartado (fora de 0,9–1,1).
- **GIVEN** Soco Distante usado em 10,00 s com recarga 4 s, **WHEN** um pedido chega em 13,95 s, **THEN** é aceito; **WHEN** chega em 13,90 s, **THEN** é negado sem suspeita.
- **GIVEN** um personagem que andou 30 studs em 0,5 s sem esquiva aceita, **WHEN** roda a checagem, **THEN** ele volta para a última posição válida e a suspeita sobe 3.
- **GIVEN** o mesmo deslocamento com a Investida da Broca aceita no intervalo, **WHEN** roda a checagem, **THEN** nada acontece (30 ≤ 44).
- **GIVEN** suspeita 19, **WHEN** um evento de +3 acontece, **THEN** o jogador é desconectado com "Conexão instável detectada" e o log registra o motivo.
- **GIVEN** suspeita 12, **WHEN** passam 120 s sem eventos, **THEN** a suspeita é 0.
- **GIVEN** um pedido de qualquer ação antes do estado "Carregado", **WHEN** chega, **THEN** é descartado sem suspeita.

*Integração / playtest:*

- **GIVEN** 2 jogadores perto do mesmo Fragmento do mapa, **WHEN** os dois apertam para pegar ao mesmo tempo, **THEN** só um recebe o Fragmento e o outro vê "Alguém pegou primeiro!".
- **GIVEN** um cliente com 200 ms de atraso simulado (Studio: Network Simulator), **WHEN** o jogador usa M1 e habilidades por 2 min, **THEN** nenhum golpe legítimo gera suspeita e a animação sai no mesmo frame do botão.
- **GIVEN** um cliente que dispara `Combat.M1` com dano no argumento, **WHEN** o servidor recebe, **THEN** o argumento extra é ignorado e o dano aplicado é o do Catálogo.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| ~~Compensação de atraso no acerto (voltar posições no tempo ou não)~~ | Resolvido no [ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md) (Accepted) | — |
| ~~Usar o recurso "Server Authority" do Roblox para movimento~~ | Resolvido: desligado no MVP, reavaliar antes da Arena de PvP ([ADR-0004](../../docs/architecture/adr-0004-autoridade-do-movimento.md)) | — |
| Painel de logs de suspeita para revisão humana | Métricas e analytics | Alpha |
| ~~Biblioteca pronta de rede ou código próprio~~ | Resolvido: remotes comuns + módulo `RemoteGate` ([ADR-0003](../../docs/architecture/adr-0003-remotes-e-validacao.md)) | — |
