# ADR-0005: Orçamento de desempenho do servidor

## Status
Accepted

> Aceito por Renan em 2026-12-08. Os números são metas até o primeiro teste de carga no Studio (ver Validation Criteria); ajustar valores em dados não exige novo ADR.

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
Com 16 jogadores, até 73 inimigos, um chefe, rebobinar de posições (ADR-0001), a porta de pedidos (ADR-0003) e a checagem de movimento (ADR-0004) no mesmo servidor, sem limites claros a luta pode travar para todos quando o servidor ficar lento. Decidido: o servidor precisa manter **60 quadros por segundo** com o servidor cheio; o código do jogo tem **8 ms por quadro** divididos por sistema, no máximo **60 inimigos acordados** ao mesmo tempo (mais o chefe), a IA pensa espalhada pelos quadros, cada jogador recebe em média até **30 KB/s**, e um módulo `PerfMonitor` mede tudo isso para o teste de carga e para o log.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Core (desempenho do servidor) |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — o Roblox não publica limites de CPU ou banda por servidor; os números aqui são metas nossas, a confirmar no teste de carga |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, [Melhorar o desempenho](https://create.roblox.com/docs/performance-optimization/improve) (sem números de servidor; recomenda: não replicar todo quadro, mandar só o que mudou, desligar estados de `Humanoid` não usados, animar NPC no cliente quando der, espalhar trabalho pelos quadros, `debug.profilebegin`), [Identificar problemas de desempenho](https://create.roblox.com/docs/performance-optimization/identify) |
| **Post-Cutoff APIs Used** | Nenhuma. Usa `RunService.Heartbeat`, `os.clock`, `debug.profilebegin/profileend`, `Stats`, `PathfindingService`, `Humanoid:SetStateEnabled` |
| **Verification Required** | (1) O teste de carga no Studio (seção 5) mede o tempo por sistema e a média fica dentro do orçamento; (2) no jogo publicado, o Console do Desenvolvedor (F9 → Server Stats) mostra o servidor a ~60 quadros/s com jogadores reais |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0003, ADR-0004 (Accepted: são os sistemas que entram no orçamento) |
| **Enables** | ADR-0006 (organização do código e testes: onde mora o `PerfMonitor` e o teste de carga) |
| **Blocks** | Épicos de Inimigos e IA, Chefes e Área 1 (quantidade e densidade de inimigos). Não começam antes deste ADR ser Accepted |
| **Ordering Note** | Os números são metas até o primeiro teste de carga; ajustar valores em dados não exige novo ADR, mudar a regra de corte (seção 4) exige |

## Context

### Problem Statement
O gate apontou "sem orçamento de desempenho do servidor (tempo por quadro, limite de inimigos, banda)". O GDD de Inimigos deixou "limite de inimigos acordados (60 é palpite)" para este ADR, e a Área 1 usa "≤ 80 ativos" como regra de projeto. O servidor do Roblox roda os scripts uma vez por quadro (`Heartbeat`, ~60 por segundo; a física dá passos internos mais rápidos, até 240 Hz); quando o código passa do tempo, o servidor inteiro fica lento: os inimigos travam, os avisos atrasam e a compensação de atraso do ADR-0001 erra. Sem números por sistema, ninguém sabe quem está gastando demais.

### Constraints
- 16 jogadores por servidor (Área 1, regra 8); até 73 inimigos + chefe (Área 1, fórmula 2).
- O Roblox não publica limite de CPU por servidor; a meta precisa deixar folga para física, replicação e o próprio Roblox.
- Renan testa no PC dele: o teste de carga precisa rodar no Studio, sem 16 pessoas reais.
- Celular vem no Vertical Slice: banda e efeitos precisam caber depois.

### Requirements
- Servidor estável a 60 quadros/s com o servidor cheio na Área 1.
- Cada sistema com uma fatia de tempo conhecida e medida.
- Limite de inimigos acordados que segure o pior caso.
- Banda por jogador que caiba no celular depois.
- Plano do que cortar primeiro quando o orçamento estourar.

## Decision

### 1. Meta do servidor
- **Quadros:** média ≥ 58 quadros/s em qualquer minuto; nunca abaixo de 45 por mais de 2 s seguidos, com 16 jogadores e o máximo de inimigos.
- **Tempo do nosso código por quadro:** média ≤ **8 ms** (metade de 16,7 ms; a outra metade fica para física, replicação e o Roblox), pico (percentil 95) ≤ 12 ms.

### 2. Fatias por sistema (média por quadro, servidor cheio)

| Sistema | Fatia | Como cabe |
|---|---|---|
| Inimigos e IA (pensar, caminho) | 3,0 ms | Ver seção 3 |
| Combate (acertos, `LagComp`, histórico de posições 20 Hz) | 1,5 ms | Histórico num laço só (ADR-0001); testes de forma em Luau puro |
| Chefe | 0,5 ms | Mesmo modelo dos inimigos |
| `MovementGuard` (ADR-0004) | 0,5 ms | ~1.000 raios curtos/s só contra `Map` |
| `RemoteGate` + `PlayerData` + `State` (ADRs 0002–0003) | 0,5 ms | Pedidos pequenos; `State` juntado a 10/s |
| Missões, Economia, Fragmentos no mapa | 0,5 ms | Por evento, sem laço por quadro |
| **Folga** | 1,5 ms | Para o que ninguém previu |
| **Total** | **8,0 ms** | |

### 3. Inimigos
- **No máximo `maxAwakeEnemies` = 60 inimigos acordados** ao mesmo tempo (mais o chefe). Se mais de 60 tiverem jogador por perto, os mais longe de qualquer jogador dormem primeiro, e os extras de escala do acampamento (Inimigos, regra 11) não nascem enquanto o limite estiver cheio. Responde a pergunta aberta do GDD de Inimigos e troca o "≤ 80" da Área 1.
- **Pensar espalhado:** cada inimigo recebe um "turno" fixo ao nascer (1 de `thinkSlots` = 12); o agendador soma o `dt` de cada quadro e avança um turno a cada `thinkInterval / thinkSlots` (0,2 s / 12), então cada inimigo pensa a cada 0,2 s de tempo real e cada quadro processa ~1/12 dos acordados. Se o servidor ficar lento, mais de um turno pode rodar no mesmo quadro (até 2; o resto espera). Um laço só para todos, nunca um `while` ou `task.delay` por inimigo.
- **Caminho:** `PathfindingService:ComputeAsync` só quando não há linha de visão até o alvo, no máximo 1 por inimigo a cada 1 s, no máximo `maxPathsPerSecond` (8) no servidor inteiro e no máximo `maxPathsInFlight` (4) calculando ao mesmo tempo, pela `PathQueue`. Como `ComputeAsync` espera (yield) e pode falhar, cada cálculo roda numa tarefa própria da fila (a única exceção à regra "nenhuma tarefa por inimigo"), dentro de `pcall`; `PathStatus.NoPath` é um resultado normal (vai em linha reta). Sem vaga na fila, o inimigo continua com o caminho velho ou vai em linha reta. `MoveTo` é chamado de novo a cada ponto do caminho (ele desiste sozinho depois de ~8 s).
- **Modelo:** inimigos usam `Humanoid` (anda com `MoveTo`, caminho do Roblox) com os estados que não usamos desligados (`Climbing`, `Swimming`, `Seated`, `FallingDown`, `Ragdoll`, `Flying`, `PlatformStanding`), física do servidor (ADR-0001).
- **Dono da física:** ao nascer e **toda vez que acordar (depois de desancorar a raiz)**, `HumanoidRootPart:SetNetworkOwner(nil)`. Ancorar apaga o dono escolhido, e `SetNetworkOwner` dá erro em peça ancorada; sem chamar de novo ao acordar, o Roblox entrega o inimigo ao jogador mais perto. Animações tocadas pelo `Animator` do servidor no MVP (mais simples); se o teste de carga mostrar custo alto, passam para o cliente por atributo de estado.
- **Dormindo** (sem jogador a 120 studs, Inimigos regra 13): para as animações, ancora a raiz; não pensa, não anda, não grava histórico de posição. Ao acordar: desancora, `SetNetworkOwner(nil)`, volta a pensar.

### 4. Rede e o que cortar primeiro
- **Banda por jogador (servidor → cliente):** média ≤ **30 KB/s** em luta, pico ≤ 50 KB/s; do cliente para o servidor ≤ 2 KB/s. `Fx` só a 150 studs (ADR-0003), `State` só seções mudadas, avisos por atributo.
- Nada de `TweenService` no servidor para coisa que se move; tween de efeito é no cliente.
- **Quando o orçamento estoura** (média acima de 8 ms por 10 s seguidos, ou quadros abaixo de 45 por 2 s), o `PerfMonitor` ativa o **modo econômico** em degraus, um por vez, a cada 10 s enquanto continuar estourado, e desfaz na ordem inversa depois de 60 s dentro do orçamento:
  1. `thinkInterval` de inimigos sem alvo sobe para 0,4 s;
  2. `maxAwakeEnemies` cai para 45;
  3. extras de escala dos acampamentos param de nascer;
  4. `fxRadius` cai para 100 studs.
  Cada degrau vai para o log. Combate, avisos e salvamento **nunca** são cortados.

### 5. Medir: `PerfMonitor` e teste de carga
- `PerfMonitor` (servidor) mede o tempo de cada sistema por quadro com `os.clock()` em volta da chamada, usando as mesmas etiquetas do `debug.profilebegin` (aparecem no MicroProfiler). Código medido **não pode esperar** (yield): `profilebegin` e `profileend` precisam fechar no mesmo quadro; por isso o tempo de espera do `ComputeAsync` não entra na conta (só a parte que roda). Quadros/s vêm do `dt` do `Heartbeat`.
- A cada 60 s escreve no log: quadros/s, média e percentil 95 por sistema, inimigos acordados e a banda **total** que o servidor envia (`Stats` `DataSendKbps` + `PhysicsSendKbps`; o movimento dos inimigos conta como física). Por jogador só dá para estimar (total ÷ jogadores). Conferir a unidade desses campos na documentação antes de fixar o limite em código.
- **Teste de carga de CPU no Studio** (`StressTest`, modo Run, só servidor, sem cliente): scripts não podem criar `Player`, então o `RemoteGate` tem uma entrada de teste `RemoteGate:processAs(sender: PlayerLike, action, args)` que passa pela mesma fila, e o `MovementGuard`/inimigos aceitam o mesmo `PlayerLike`. O teste cria 15 bonecos (`Players:CreateHumanoidModelFromDescription`, física do servidor) que andam com `MoveTo` e "atacam" por `processAs`, acorda os 73 inimigos e o chefe, roda 3 minutos e imprime o relatório. Passa se a média e o percentil 95 ficarem dentro da seção 1 e de cada fatia da seção 2. O PC do Renan é mais rápido que um servidor do Roblox, então a aprovação usa metade do orçamento (4 ms).
- **Teste de banda no Studio** (separado): "Servidor local" com 2 a 4 clientes reais e os inimigos acordados; cada cliente lê `Stats` (`DataReceiveKbps` + `PhysicsReceiveKbps`). Passa se cada cliente ficar ≤ 30 KB/s em média lutando.

### Architecture Diagram

```
Heartbeat (60/s) ──▶ PerfMonitor.measure("enemies")  ─▶ EnemyScheduler: turno do quadro (~1/12 dos acordados)
                 ├─▶ PerfMonitor.measure("combat")   ─▶ PositionHistory (20 Hz) + fila de golpes agendados
                 ├─▶ PerfMonitor.measure("movement") ─▶ MovementGuard
                 └─▶ PerfMonitor.measure("net")      ─▶ State juntado
PerfMonitor: média/p95 por sistema ─▶ log a cada 60 s
          └─ estourou? ─▶ modo econômico (degraus 1→4) ─▶ log
EnemyScheduler: acordados ≤ maxAwakeEnemies (mais longe dorme primeiro)
PathQueue: ≤ 8 ComputeAsync/s no servidor
```

### Key Interfaces

```lua
--!strict
-- Servidor: PerfMonitor
PerfMonitor.new(deps: { clock: () -> number, config: PerfConfig, log: Log, stats: StatsReader }): PerfMonitor
PerfMonitor:measure<T...>(label: string, fn: (T...) -> (), ...: T...)  -- os.clock + debug.profilebegin; fn não pode esperar
PerfMonitor:report(): PerfReport                    -- média e p95 por etiqueta, quadros/s, KB/s
PerfMonitor:economyLevel(): number                  -- 0 a 4
PerfMonitor.EconomyChanged: Signal<(number)>

-- Servidor: EnemyScheduler
EnemyScheduler.new(deps: { config: EnemyPerfConfig, clock: () -> number }): EnemyScheduler
EnemyScheduler:register(enemy: EnemyHandle): ()     -- recebe turno fixo
EnemyScheduler:step(frame: number, players: {Vector3}): ()  -- acorda/dorme, chama think do turno
EnemyScheduler:awakeCount(): number

-- Servidor: PathQueue
PathQueue:request(enemy: EnemyHandle, goal: Vector3): ()   -- 1/s por inimigo, maxPathsPerSecond, maxPathsInFlight; pcall

-- Teste: quem manda o pedido sem Player de verdade
export type PlayerLike = { UserId: number, Name: string, Character: Model? }
RemoteGate:processAs(sender: PlayerLike, action: string, args: {any}): ProcessOutcome
```

`PerfConfig` / `EnemyPerfConfig` (dados):

| Chave | Valor | Faixa segura |
|---|---|---|
| frameBudgetMs | 8 | 6–10 |
| frameBudgetP95Ms | 12 | 10–14 |
| stressPassMs | 4 | 3–6 |
| maxAwakeEnemies | 60 | 40–80 |
| economyAwakeEnemies | 45 | 30–60 |
| thinkInterval / economyThinkInterval | 0,2 / 0,4 s | 0,1–0,3 / 0,3–0,6 |
| maxPathsPerSecond / maxPathsInFlight | 8 / 4 | 4–16 / 2–8 |
| thinkSlots | 12 | 6–20 |
| pathMinInterval | 1 s | 0,5–2 |
| fxRadius / economyFxRadius | 150 / 100 studs | 100–200 / 60–150 |
| bandwidthTargetKBs / bandwidthPeakKBs | 30 / 50 | — |
| economyTriggerSeconds / economyRecoverSeconds | 10 / 60 s | — |

### Implementation Guidelines
- Todo sistema que roda por quadro **must** rodar dentro de `PerfMonitor:measure` com uma etiqueta da tabela da seção 2.
- O projeto **must** ter um só `Heartbeat` de jogo que chama os sistemas em ordem; nenhum sistema **must ever** criar o próprio laço `while true` ou um `task.delay` por inimigo ou por golpe.
- A IA **must** pensar por turnos espalhados (`EnemyScheduler`), nunca todos no mesmo quadro.
- `ComputeAsync` **must** passar pela `PathQueue`, dentro de `pcall`.
- A raiz de todo inimigo **must** receber `SetNetworkOwner(nil)` ao nascer e ao acordar (depois de desancorar); **never** chamar em peça ancorada.
- Código dentro de `PerfMonitor:measure` **must never** esperar (yield).
- `RemoteGate:processAs` **must** existir só para testes e **must never** ser ligado a um remote.
- Inimigos **must** desligar os estados de `Humanoid` não usados ao nascer.
- O servidor **must never** usar `TweenService` em peças que se movem; tween é no cliente.
- O modo econômico **must never** mexer em combate, avisos, `LagComp` ou salvamento.
- Números deste ADR **must** estar em `PerfConfig`/`EnemyPerfConfig`, nunca no código.

## Alternatives Considered

### Alternative 1: Sem orçamento; otimizar quando ficar lento
- **Description**: escrever tudo e só medir no fim.
- **Pros**: nenhum trabalho agora.
- **Cons**: quando ficar lento não dá para saber quem gasta; consertar a IA depois de pronta é caro; o gate pediu isso.
- **Rejection Reason**: o problema aparece justo no playtest com muita gente, tarde demais.

### Alternative 2: Inimigos sem `Humanoid` (raiz ancorada movida pelo servidor)
- **Description**: `AnimationController` e a raiz ancorada, movida por `CFrame` num laço do servidor.
- **Pros**: mais leve no servidor.
- **Cons**: perde `MoveTo` e o caminho do Roblox; mudar `CFrame` de peça ancorada todo quadro replica mais e fica "picotado" sem suavização própria no cliente; mais código para um primeiro jogo.
- **Rejection Reason**: o teste de carga decide; só trocar se o `Humanoid` estourar a fatia da IA.

### Alternative 3: Menos jogadores por servidor (ex.: 10)
- **Description**: baixar `maxPlayers`.
- **Pros**: folga imediata.
- **Cons**: servidor parece vazio; menos disputa e cooperação; decisão de design da Área 1.
- **Rejection Reason**: só se o teste de carga falhar mesmo com o modo econômico; fica como último recurso.

## Consequences

### Positive
- Cada sistema sabe quanto pode gastar; o log mostra quem passou.
- O servidor se protege sozinho (modo econômico) sem cortar o que importa para a luta.
- Teste de carga roda no PC do Renan, sem precisar de 16 pessoas.

### Negative
- Mais um módulo (`PerfMonitor`), um agendador de IA e uma fila de caminho para escrever.
- Números são metas até o primeiro teste: podem mudar.
- Com o limite de 60, um servidor cheio e espalhado pode ver inimigos dormindo um pouco mais longe.

## Risks
- **PC do Renan não representa o servidor do Roblox.** Mitigação: aprovar com metade do orçamento (4 ms) no Studio; conferir F9 → Server Stats no jogo publicado.
- **`Humanoid` caro demais com 60 inimigos.** Mitigação: estados desligados, raiz ancorada ao dormir; plano B é a Alternativa 2.
- **Animações no servidor gastarem banda.** Mitigação: medir KB/s no teste; plano B é animar no cliente por atributo.
- **Modo econômico ligando e desligando sem parar.** Mitigação: sobe um degrau a cada 10 s e só desce depois de 60 s dentro do orçamento.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| inimigos-e-ia.md | Open Question: limite de inimigos acordados (60 é palpite) | `maxAwakeEnemies` 60 |
| inimigos-e-ia.md | Regras 13–14: dormir sem jogador a 120 studs; pensar a cada 0,2 s | Dormir detalhado; turnos espalhados |
| area-1-e-mundo.md | Regra 8 e fórmula 3: 16 jogadores, ativos ≤ 80 | Meta com 16 jogadores; ativos ≤ 60 + chefe |
| efeitos-e-sons.md | Efeitos no cliente; poucos dados pela rede | `Fx` a 150 studs; tween só no cliente |
| rede-e-validacao.md | `State` só quando muda | Banda por jogador ≤ 30 KB/s |
| Gate (ponto 8) | Sem orçamento de desempenho do servidor | Este ADR |

## Performance Implications
- **CPU**: define o orçamento (8 ms/quadro); `PerfMonitor` custa ~0,05 ms.
- **Memory**: relatório com poucas centenas de números.
- **Load Time**: nenhum.
- **Network**: define a meta de 30 KB/s por jogador.

## Migration Plan
Nada a migrar: o protótipo não segue este orçamento e é descartável.

## Validation Criteria
- **Testes unitários:** `EnemyScheduler` com 60 inimigos chama ~5 por quadro e cada um a cada 12 quadros; com 70 perto de jogadores, 60 acordados e os 10 mais longe dormindo; `PathQueue` não passa de 8 por segundo; `PerfMonitor` sobe um degrau depois de 10 s estourado e desce depois de 60 s bom.
- **Teste de carga no Studio (curto, 3 min, modo Run):** 15 bonecos + 73 inimigos + chefe → média do nosso código ≤ 4 ms no PC do Renan, cada fatia dentro da proporção da seção 2.
- **Teste de banda (Servidor local com 2–4 clientes):** cada cliente ≤ 30 KB/s em média lutando; inimigos continuam com dono = servidor ao acordar.
- **Jogo publicado (Vertical Slice):** F9 → Server Stats com o servidor cheio a ~60 quadros/s.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md), [ADR-0003](adr-0003-remotes-e-validacao.md), [ADR-0004](adr-0004-autoridade-do-movimento.md) — sistemas dentro do orçamento.
- [design/gdd/inimigos-e-ia.md](../../design/gdd/inimigos-e-ia.md), [design/gdd/area-1-e-mundo.md](../../design/gdd/area-1-e-mundo.md) — atualizados junto com este ADR.
