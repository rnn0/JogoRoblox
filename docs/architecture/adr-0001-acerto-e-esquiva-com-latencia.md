# ADR-0001: Acerto e esquiva com latência (lag)

## Status
Accepted

> Aceito por Renan em 2026-12-08. Atraso alto, esquiva com lag e celular ainda serão validados no playtest do Vertical Slice (ver Validation Criteria).

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
Com ping, o jogador vê os inimigos um pouco no passado e o servidor recebe a esquiva atrasada, então golpes que "pegaram na tela" erram e esquivas feitas na hora certa levam dano. Decidido: o servidor continua sendo quem decide tudo, mas (1) volta no tempo a posição dos inimigos para conferir o golpe do jogador, e (2) espera um pouco antes de aplicar o golpe de um inimigo, aceitando a hora em que a esquiva foi apertada. Nos dois casos, só o quanto o ping de cada jogador explica, e nunca mais que 0,25 s.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Networking |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — Roblox muda toda semana; "Server Authority" saiu em 2026 e não é usado aqui |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, [Server authority model](https://create.roblox.com/docs/projects/server-authority), [anúncio Server Authority (jul/2026)](https://about.roblox.com/newsroom/2026/07/creating-responsive-cheat-resistant-games-roblox-server-authority), [Chrono: lag compensation](https://parihsz.github.io/Chrono/guides/lag-compensation/), [GetNetworkPing ignora o atraso do Studio](https://devforum.roblox.com/t/playergetnetworkping-does-not-account-for-studios-incoming-replication-lag-setting/3278226) |
| **Post-Cutoff APIs Used** | Nenhuma. Usa só `workspace:GetServerTimeNow()`, `RemoteEvent`, `UnreliableRemoteEvent`, atributos de Instance, `GetPartBoundsInBox`/`GetPartBoundsInRadius`, `Raycast` |
| **Verification Required** | (1) `GetServerTimeNow()` fica sincronizado o bastante (erro < 30 ms) num servidor publicado; (2) atraso real de interpolação dos inimigos vistos no cliente (o `interpAllowance` de 0,10 s é chute); (3) o teste do Studio com atraso simulado afeta remotes e replicação como esperado |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None (é o primeiro ADR) |
| **Enables** | ADR-0003 (remotes e validação: assinaturas dos pedidos de combate), ADR-0004 (quem manda no movimento: este ADR não depende dele) |
| **Blocks** | Épicos de Combate, Habilidades Q/E/R, Inimigos e IA e Chefes: não começam antes deste ADR ser Accepted |
| **Ordering Note** | O teste em servidor real pelo PC (Validation Criteria) deve rodar antes de aceitar; o teste no celular fica para o Vertical Slice. Se o acerto atrasar 2+ semanas, vale a lista de cortes do gate (Mercador/poções, Fragmentos no mapa, histórias extras de NPC, Liberar) |

## Context

### Problem Statement
Toda mensagem leva tempo para ir e voltar (ping). Com 150 ms de ida e volta:

- **Atacar:** o jogador vê o inimigo onde ele estava ~0,15–0,25 s atrás (atraso de descida + suavização). Um inimigo andando a 14 studs/s já está 2–3 studs adiante quando o servidor confere o golpe. Um M1 de alcance curto "atravessa" o inimigo na tela e erra no servidor.
- **Esquivar:** o jogador vê o aviso vermelho terminar de encher atrasado e o servidor recebe o Shift atrasado de novo. Sem ajuste, a esquiva precisa sair um ping inteiro antes do que a tela mostra. Com 150 ms, a janela de esquiva perfeita (0,15 s, Combate regra 11) some; com 300 ms, até a esquiva normal falha.

O pilar "Luta que exige mão" depende de a tela dizer a verdade. Este é o maior risco técnico apontado no gate, e o GDD de Rede (regra 13) deixou a técnica para este ADR.

### Constraints
- Servidor decide acerto e dano (GDD Rede, regra 10); o cliente manda intenções.
- Primeiro jogo do Renan, ~6 meses, testes no Studio do Windows via Rojo: a solução precisa ser pequena e testável sem servidor dedicado.
- Foco PvE (inimigos são NPCs do servidor). PvP só no Vertical Slice.
- Celular depois do PC: pings de 150–300 ms são comuns em 4G.
- `Player:GetNetworkPing()` não enxerga o atraso simulado do Studio, então não serve para testar localmente.

### Requirements
- Golpe que acerta na tela com ping até 200 ms registra no servidor (≥ 95% dos casos claros).
- Esquiva apertada antes do aviso encher, como visto na tela, evita o dano com ping até 250 ms; a esquiva perfeita continua possível com 200 ms.
- Vantagem máxima que um trapaceiro ganha mentindo sobre o tempo: 0,25 s, nunca mais.
- Custo de CPU do servidor pequeno: ver Performance Implications.
- As funções de decisão são puras e testáveis por unidade (tempo e posições injetados).

## Decision

**Servidor autoritativo com compensação limitada nos dois sentidos.** Três peças:

### 1. Relógio comum
- Todo pedido de combate leva `pressTime = workspace:GetServerTimeNow()` do momento do botão.
- O servidor estima o atraso de cada jogador com um eco próprio: a cada 2 s manda `Ping(serverTime)` e o cliente devolve na hora; `rtt` é a média móvel (peso 0,2) de `agora − serverTime`. Uma ida ≈ `rtt / 2`. (Medição própria porque `GetNetworkPing` não vê o atraso do Studio.)
- No servidor publicado, o `rtt` do eco é limitado por `Player:GetNetworkPing()` (ida e volta medida pela engine) + `rttCapMargin` (0,10 s), para um trapaceiro não inflar o próprio ping respondendo o eco devagar. No Studio esse limite fica desligado, porque lá `GetNetworkPing` vale 0.
- **Tempo aceito** de um pedido: `acceptedTime = clamp(pressTime, receiveTime − playerRewind, receiveTime)`, com `playerRewind = min(rtt/2 + rewindMargin, maxRewind)` e `rewindMargin` 0,05 s. Cada jogador só volta no tempo o quanto o ping dele explica: quem tem 40 ms de ping não ganha 0,25 s de folga para esquivar depois de ver o golpe bater. Um `pressTime` fora de `[receiveTime − 2 s, receiveTime + 0,5 s]` é tratado como formato inválido (+1 suspeita, Rede regra 6) e o pedido usa `receiveTime`.

### 2. Golpe do jogador no inimigo (rebobinar inimigos)
- Inimigos e chefes **nunca** passam a ser do cliente: o servidor chama `SetNetworkOwner(nil)` nas peças soltas deles ao nascer (ou os move ancorados). Sem isso o Roblox entrega o inimigo ao cliente do jogador mais perto, e o histórico gravaria posições que um trapaceiro controla.
- O servidor grava a posição (CFrame da raiz + tamanho da caixa de acerto) de cada inimigo e chefe a 20 Hz num buffer circular de 1 s (`PositionHistory`).
- **Origem do golpe:** o cliente manda a posição da própria raiz (`origin`). O servidor aceita se estiver a até `originTolerance` (6 studs) da posição que ele tem do jogador; senão usa a posição do servidor (sem suspeita até 5× o alcance, como a Rede já define).
- **Hora do golpe:** `hitTime = acceptedTime + windup` (Catálogo).
  - Se `hitTime` já passou quando o pedido chega (M1, windups curtos com ping alto): confere **na hora**, com os inimigos rebobinados para `viewTime = hitTime − rtt/2 − interpAllowance`, limitado a `≥ receiveTime − viewRewind`, com `viewRewind = min(rtt + interpAllowance + rewindMargin, maxRewind)`. É maior que o `playerRewind` porque o inimigo na tela está atrasado uma ida e volta inteira mais a suavização, enquanto a hora do botão só atrasa uma ida.
  - Se `hitTime` ainda está no futuro: agenda a checagem para `hitTime` e usa as posições **atuais** (o cliente e o servidor veem quase a mesma coisa nesse caso).
- **Teste de acerto em Luau puro:** a área (caixa, esfera, linha) é testada contra a caixa orientada do alvo (CFrame + tamanho gravados) com matemática própria (`HitShapes`), nas duas posições. Não usar `GetPartBoundsInBox` para isso: ele só vê as peças onde estão agora e usa caixas alinhadas.
- **Regra das duas posições:** um inimigo é atingido se a área de acerto pega a caixa dele (aumentada `hitTolerance` = 1 stud) na posição rebobinada **ou** na posição atual. Isso absorve erro de estimativa sem favorecer muito ninguém.
- **Linha de visão:** um raio da origem até o centro do alvo, contra a geometria do mapa (grupo de colisão `Map`), precisa estar livre. Resolve o "acerto atrás da parede" que o Combate deixou para este ADR. Ligado por `requireLineOfSight` (padrão: sim).
- **Projéteis e golpes de muitos acertos:** projéteis saem da `origin` aceita e são simulados no servidor com posições atuais (eles viajam; rebobinar não faz sentido). Em habilidades com `hits > 1`, só o primeiro acerto usa rebobinar; os seguintes usam posições atuais.
- **Cancelar aviso com golpe leve (Combate regra 5):** o progresso do aviso é lido em `hitTime` (limitado pelo `maxRewind`), não na hora em que o pedido chegou.

### 3. Golpe do inimigo no jogador (espera do defensor)
- O aviso não vai mais por `Fx`: o servidor marca o inimigo com atributos confiáveis `TelegraphShape`, `TelegraphCFrame`, `TelegraphSize` e, **por último**, `TelegraphEndsAt` (hora do servidor). O cliente só começa a desenhar ao mudar `TelegraphEndsAt` (os outros já chegaram, porque atributos chegam em ordem) e lê os valores atuais quando um inimigo aparece pelo streaming. O desenha o enchimento com `GetServerTimeNow()`, então a tela mostra o fim do aviso **na hora certa do servidor**, não atrasada (só o começo aparece um pouco cheio).
- No fim do aviso (`T`), o servidor não aplica o dano na hora. Para cada jogador que pode ser atingido, agenda a decisão para `T + grace`, com `grace = clamp(rtt/2 + 0,03, 0, maxDefenderGrace)` e `maxDefenderGrace = 0,25 s`.
- **Na decisão:**
  - Posição: a posição do jogador que o servidor tem em `T + grace` (aproxima onde ele estava na própria tela em `T`; o servidor ainda vê o jogador um pouco mais atrasado por causa da suavização, a medir no teste junto com `interpAllowance`). Saiu da área → não leva dano. Isso depende de posição que o cliente controla, então depende da checagem de movimento da Rede (regra 14) e do ADR-0004.
  - Esquiva: invencível se existe esquiva aceita com `acceptedTime ≤ T + lateDodgeGrace` (0,03 s) e `T < acceptedTime + dodgeIFrames`.
  - Perfeita: se além disso `T − acceptedTime ≤ perfectWindow` (0,15 s).
  - Contra-ataque (R do Guardião de Punho) usa a mesma regra de tempo.
- As decisões agendadas ficam numa fila única, conferida a cada `Heartbeat` (precisão de um frame do servidor, ~16 ms), não num `task.delay` por golpe.
- Dano, atordoamento e "PERFEITO!" saem só nessa decisão. A animação do golpe do inimigo toca em `T` para todos; o número de dano aparece até 0,25 s depois.

### Architecture Diagram

```
CLIENTE                                   SERVIDOR
botão → anima já (previsão)               recebe pedido (receiveTime)
      → Combat:M1(aimDir, origin,  ─────▶   1 frequência / formato / estado (Rede 5-7)
                   pressTime)               2 acceptedTime = clamp(pressTime, ...)
                                            3 hitTime = acceptedTime + windup
                                              ├─ já passou → PositionHistory.sampleAt(viewTime)
                                              │              + posição atual (regra das duas)
                                              └─ futuro    → agenda, posições atuais
                                            4 linha de visão → dano (Catálogo) → Result/Fx
Inimigo avisa: atributos TelegraphEndsAt ◀── IA define T
cliente enche o aviso com GetServerTimeNow
Shift → Combat:Dodge(moveDir, pressTime) ─▶ guarda esquiva com acceptedTime
                                            em T: agenda T + grace(jogador)
                                            em T + grace: posição + esquiva → dano ou "PERFEITO!"
Ping(serverTime) ◀──── a cada 2 s ────────▶ eco → rtt (média móvel)
```

### Key Interfaces

Pedidos (substituem os da Rede, regra 1):

```lua
Combat.M1(aimDir: Vector3, origin: Vector3, pressTime: number)
Combat.Ability(slot: "Q" | "E" | "R", aimDir: Vector3, origin: Vector3, pressTime: number)
Combat.Dodge(moveDir: Vector3, pressTime: number)
Net.Ping(serverTime: number)   -- servidor → cliente; o cliente devolve o mesmo número
```

Módulos puros (servidor, testáveis sem Roblox rodando):

```lua
-- Tempo
LagComp.playerRewind(rtt: number, cfg: LagCompConfig): number
LagComp.viewRewind(rtt: number, cfg: LagCompConfig): number
LagComp.acceptedTime(pressTime: number, receiveTime: number, rtt: number, cfg: LagCompConfig): (number, boolean) -- (tempo, formatoOk)
LagComp.viewTime(hitTime: number, receiveTime: number, rtt: number, cfg: LagCompConfig): number
LagComp.defenderGrace(rtt: number, cfg: LagCompConfig): number
LagComp.dodgeCovers(dodgeTime: number, strikeTime: number, cfg: LagCompConfig): (boolean, boolean) -- (invencível, perfeita)

-- Histórico
PositionHistory.new(capacity: number): PositionHistory
PositionHistory:record(t: number, cframe: CFrame, size: Vector3)
PositionHistory:sampleAt(t: number): (CFrame, Vector3) -- interpola; fora do buffer usa a ponta mais próxima

-- Formas (Luau puro)
HitShapes.overlaps(area: AreaSpec, targetCFrame: CFrame, targetSize: Vector3, tolerance: number): boolean

-- Rtt
RttEstimator.new(alpha: number): RttEstimator
RttEstimator:addSample(rttSample: number)
RttEstimator:get(): number
```

`LagCompConfig` mora em dados (ex.: `ReplicatedStorage/Config/LagComp`), nunca no código:

| Chave | Valor | Faixa segura |
|---|---|---|
| maxRewind | 0,25 s | 0,15–0,35 |
| rewindMargin | 0,05 s | 0,02–0,08 |
| rttCapMargin | 0,10 s | 0,05–0,15 |
| maxDefenderGrace | 0,25 s | 0,10–0,30 |
| interpAllowance | 0,10 s | 0,05–0,15 (medir) |
| hitTolerance | 1 stud | 0,5–2 |
| originTolerance | 6 studs | 4–10 |
| lateDodgeGrace | 0,03 s | 0–0,05 |
| historyHz / historySeconds | 20 / 1,0 | 15–30 / ≥ maxRewind + 0,25 |
| pingInterval / rttAlpha | 2 s / 0,2 | — |
| requireLineOfSight | true | — |

### Implementation Guidelines
- O servidor **must** decidir todo acerto e dano; o cliente **must never** mandar alvo, dano ou "acertei".
- Todo uso de tempo do cliente **must** passar por `LagComp.acceptedTime`; nenhum código lê `pressTime` cru.
- Horas mandadas pelo cliente **must** respeitar `playerRewind`, e posições rebobinadas **must** respeitar `viewRewind`; nenhum dos dois passa de `maxRewind`.
- Inimigos e chefes **must** ter dono de rede = servidor (`SetNetworkOwner(nil)` ou ancorados); **never** deixar a engine passar um inimigo para um cliente.
- O teste de acerto **must** usar `HitShapes` nas duas posições (rebobinada e atual), **never** `GetPartBoundsInBox` para alvos rebobinados.
- `TelegraphEndsAt` **must** ser o último atributo gravado de um aviso.
- `StreamingTargetRadius` **must** cobrir o maior aviso de inimigo + a distância de aproximação dele (nenhum inimigo bate em quem não recebeu o aviso).
- O aviso de inimigo **must** ser mandado por atributos (confiável), **never** por `UnreliableRemoteEvent`.
- Tempo de combate no servidor **must** usar `workspace:GetServerTimeNow()` (mesmo relógio do cliente). Recargas da Rede continuam no relógio do servidor; `os.clock` só para medir desempenho.
- As funções de `LagComp`, `PositionHistory` e `RttEstimator` **must** receber tempo e posições como argumentos (injeção), para teste de unidade.
- Gravar posições **must** acontecer uma vez por passo de 1/20 s para todos os inimigos juntos (um laço só no `Heartbeat`), não um laço por inimigo.

## Alternatives Considered

### Alternative 1: Sem compensação (como o protótipo)
- **Description**: o servidor confere tudo com as posições do momento em que o pedido chega; a esquiva vale da hora em que chega.
- **Pros**: o mais simples; nada para trapacear com tempo.
- **Cons**: com 150 ms a esquiva perfeita some e golpes curtos erram inimigos em movimento; no celular piora.
- **Rejection Reason**: quebra o pilar "Luta que exige mão" justamente para o público que mais cresce (celular).

### Alternative 2: O cliente diz quem acertou e o servidor só confere
- **Description**: o cliente detecta o acerto na tela e manda "acertei o inimigo X"; o servidor confere distância e recarga.
- **Pros**: sensação perfeita para quem ataca; código de acerto só no cliente.
- **Cons**: contradiz a Rede ("o cliente nunca diz quem acertou"); um exploit manda acertos em todo inimigo dentro da folga; a esquiva continua sem solução.
- **Rejection Reason**: abre trapaça fácil de dano e não resolve o lado do defensor.

### Alternative 3: Server Authority do Roblox (previsão e rollback da engine)
- **Description**: ligar `Workspace.AuthorityMode = Server`, escrever a lógica em funções `RunService:BindToSimulation()` compartilhadas, entrada por `InputAction`; a engine prevê e corrige.
- **Pros**: solução oficial; também resolve trapaça de movimento (ADR-0004); a esquiva vira parte da simulação.
- **Cons**: muda o jeito de programar o jogo inteiro (simulação fixa, sinais adiados, estado em atributos, limite de 64 atributos, sem `Destroy`/mudar `Parent` dentro da simulação, Tools com suporte parcial); lançado em 2026, com relatos de dor no beta; a documentação não fala de acerto em combate nem de rebobinar alvos, então o problema do atacante continua nosso.
- **Rejection Reason**: risco e curva de aprendizado altos demais para o primeiro jogo e o prazo de 6 meses. Reavaliar no ADR-0004 (movimento). Este ADR não depende dele: os módulos puros servem nos dois modelos.

### Alternative 4: Rebobinar sem limite, pelo tempo que o cliente disser
- **Description**: igual à decisão, sem `maxRewind`.
- **Pros**: justo até com ping de 1 s.
- **Cons**: quem tem lag alto (ou finge ter) acerta coisas que já fugiram e esquiva golpes que já bateram; outros jogadores veem dano "do nada".
- **Rejection Reason**: o limite de 0,25 s é o preço que todos pagam pela justiça; acima disso, quem tem lag sente o lag.

## Consequences

### Positive
- Golpes e esquivas batem com a tela até ~250 ms de ping, que cobre a maioria do PC e boa parte do celular.
- A esquiva perfeita continua sendo uma questão de mão, não de conexão.
- Linha de visão resolvida junto.
- Lógica em funções puras: dá para testar por unidade antes de abrir o Studio.

### Negative
- O número de dano que o jogador leva aparece até 0,25 s depois da animação do inimigo.
- Um jogador com lag pode esquivar um golpe que, na tela de um amigo, já tinha batido nele (diferença ≤ 0,25 s). Aceito: PvE, ninguém perde nada com isso.
- Um trapaceiro pode ganhar até 0,25 s mentindo sobre o tempo. Aceito pelo limite.
- Mais um remote (`Ping`), quatro atributos por inimigo e um teste de formas em Luau próprio.
- Muda assinaturas da Rede e a forma do aviso: GDDs precisam acompanhar (ver GDD Requirements).

## Risks
- **`interpAllowance` errado** → golpes passam ou erram por 1–2 studs. Mitigação: regra das duas posições + medir no teste publicado e ajustar o dado.
- **Studio não simula igual ao servidor real** → números bons em casa e ruins online. Mitigação: o teste de aceite roda em Team Test (servidor real + atraso simulado) e no jogo publicado; o celular real entra no playtest do Vertical Slice.
- **Muitos inimigos** → gravar posições pesa. Mitigação: 20 Hz, um laço só; orçamento abaixo; se passar, cair para 15 Hz.
- **PvP no Vertical Slice** → jogadores atacando jogadores precisam rebobinar jogadores também, e a espera do defensor fica de mão dupla. Mitigação: `PositionHistory` já serve para personagens; um ADR próprio de PvP antes da Arena.
- **Relógio `GetServerTimeNow` fora de sincronia** (troca de rede no celular): a engine suaviza e nunca volta para trás, então ele demora para convergir em vez de saltar. Nesse meio tempo, pedidos caem no limite e usam `receiveTime`; só se perde a compensação.
- **Ping inflado de propósito** → o `rtt` do eco é limitado por `GetNetworkPing` no servidor publicado, e o rebobinar de cada um é limitado pelo próprio ping. Revisão do `security-engineer` antes do Alpha.
- **O `rtt` do eco lê um pouco alto** (até um frame de processamento de cada lado). Aceito: só deixa a compensação um pouco mais generosa, dentro do limite.
- **Server Authority ligado no futuro** (ADR-0004) muda o modelo de tempo: rever este ADR se isso acontecer.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| rede-e-validacao.md | Regra 10: acerto decidido no servidor, cliente nunca diz quem acertou | Servidor calcula a área e os alvos; o cliente manda só mira, origem e tempo |
| rede-e-validacao.md | Regra 13 / Open Question: compensação de atraso | Rebobinar limitado (atacante) + espera do defensor, `maxRewind` 0,25 s |
| rede-e-validacao.md | Regra 6: formato de cada argumento | `pressTime` e `origin` entram na checagem de formato |
| rede-e-validacao.md | Aceite: 200 ms simulados sem suspeita em golpe legítimo | Tempo fora do limite é só cortado, não pune; suspeita só com `pressTime` absurdo (> 2 s) |
| combate.md | Regra 1: área a partir da posição do personagem | Origem do cliente aceita com `originTolerance`, senão posição do servidor |
| combate.md | Regras 10–11: i-frames 0,4 s e esquiva perfeita 0,15 s | `LagComp.dodgeCovers` com o tempo aceito da esquiva |
| combate.md | Regra 5: golpe leve cancela aviso abaixo de 50% | Progresso lido em `hitTime` |
| combate.md | Edge case: acerto atrás da parede | Linha de visão contra o grupo `Map` |
| personagem-e-controles.md | `dodgeIFrames` maior que o impulso "para perdoar o ping" | A espera do defensor cobre o ping; a folga do impulso fica para o tempo de reação |
| inimigos-e-ia.md | Regra 4: direção do golpe fixa no início do aviso | Atributos `TelegraphCFrame`/`TelegraphSize` gravados no início, fixos |
| habilidades-qer.md | Regra 5: projéteis simulados no servidor | Saem da origem aceita, sem rebobinar |

## Performance Implications
- **CPU**: gravar 40 inimigos a 20 Hz = 800 cópias de CFrame/s, bem abaixo de 0,1 ms por frame. Rebobinar: uma busca no buffer e um teste de caixa orientada por alvo próximo, só por golpe aceito (~10/s por jogador). Orçamento total do ADR: < 0,3 ms por frame com 20 jogadores (a confirmar no ADR-0005).
- **Memory**: 20 amostras × ~40 inimigos × ~64 bytes ≈ 50 KB.
- **Load Time**: nenhum.
- **Network**: +2 números por pedido de combate; `Ping` a cada 2 s (desprezível); 4 atributos por aviso de inimigo.

## Migration Plan
Protótipo de validação: [`prototypes/teste-lag-spike/`](../../prototypes/teste-lag-spike/README.md) (2026-12-08).

O protótipo (`prototypes/luta-roleta-concept/`) não é migrado; ele continua como referência de sensação. O código real em `src/` nasce já com estes módulos. Ordem sugerida: `LagComp` + `RttEstimator` + `PositionHistory` com testes de unidade → aviso por atributos no cliente → integrar no Combate.

## Validation Criteria
- **Unidade:** `acceptedTime` corta em `playerRewind` (nunca acima de 0,25 s); `HitShapes` acerta/erra nas bordas da caixa orientada; `dodgeCovers` dá perfeita com esquiva 0,10 s antes de `T` e normal com 0,30 s antes (casos do Combate); `sampleAt` interpola entre duas amostras; `defenderGrace` nunca passa de 0,25 s.
- **Studio (atraso simulado 0 / 100 / 200 / 300 ms):** registrar por golpe se decidiu a posição rebobinada ou a atual, e por golpe inimigo a margem da esquiva.
- **Servidor real (teste do gate):** Renan não tem celular com 4G, então o aceite usa o PC: Team Test (servidor real do Roblox) com a rede simulada do Studio no perfil Ruim (150/150 ms, jitter 100 ms, perda 0,5%), somada ao ping real, e uma rodada no jogo publicado sem simulação. Aceita se: ≥ 95% dos golpes que "pegaram na tela" registram; nenhuma esquiva apertada visivelmente antes do aviso encher leva dano; pelo menos 1 esquiva perfeita na rodada Ruim.
- **Celular (pendente, não bloqueia o aceite):** repetir a rodada sem simulação com um celular real no primeiro playtest do Vertical Slice. Se falhar, ajustar o `LagCompConfig` (dados), sem mudar a decisão. O risco que sobra é a variação de rede do celular (troca de antena, picos), que a simulação só imita em parte.
- **Resultado parcial (2026-12-08, [teste-lag-spike](../../prototypes/teste-lag-spike/README.md#resultados)):** Studio sem atraso simulado: 37 testes de unidade ok; golpes que pegaram na tela registraram 23/23 com compensação e 10/23 sem. **Não validados:** atraso alto, esquiva com lag e celular. O Renan decidiu parar os testes aqui; esses casos passam para o primeiro playtest do Vertical Slice, e uma falha ali ajusta o `LagCompConfig`, não a decisão.
- **Trapaça:** um cliente que manda `pressTime` 5 s no passado ganha +1 suspeita e nenhum rebobinar além de 0,25 s; um cliente com 40 ms de ping que manda `pressTime` 0,2 s no passado só volta ~0,07 s (`rtt/2 + rewindMargin`).

## Related
- **ADR-0007** altera a seção 3: o aviso do inimigo ganha ritmo (`TelegraphProgress`, `TelegraphAt`, `TelegraphRate`) para Congelar e Lento, e mudar o ritmo reagenda a decisão do golpe. `TelegraphEndsAt` continua sendo o último atributo escrito.
- GDDs: [rede-e-validacao.md](../../design/gdd/rede-e-validacao.md), [combate.md](../../design/gdd/combate.md), [personagem-e-controles.md](../../design/gdd/personagem-e-controles.md), [habilidades-qer.md](../../design/gdd/habilidades-qer.md), [inimigos-e-ia.md](../../design/gdd/inimigos-e-ia.md)
- Próximos: ADR-0003 (remotes e validação) usa as assinaturas daqui; ADR-0004 (movimento) reavalia Server Authority.
