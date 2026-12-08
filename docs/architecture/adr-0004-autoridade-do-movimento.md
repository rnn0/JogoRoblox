# ADR-0004: Quem manda no movimento do personagem

## Status
Accepted

> Aceito por Renan em 2026-12-08. As verificações no Studio (correção chega ao cliente; 200 ms sem suspeita) ficam para quando o código existir.

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
No Roblox padrão, o computador de cada jogador move o próprio personagem e o servidor só copia a posição, então um trapaceiro pode correr rápido, voar ou atravessar paredes; o GDD de Rede só conferia a distância horizontal. Decidido: no MVP o jogador **continua movendo o próprio personagem** (modelo padrão, Server Authority desligado) e um módulo do servidor, `MovementGuard`, confere a cada 0,5 s a velocidade horizontal, a subida e o tempo no ar (eixo vertical) e se o personagem atravessou parede, com folgas concedidas pelo servidor para esquiva, avanços e empurrões; quem passa do limite volta para a última posição válida e ganha suspeita (ADR-0003).

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Networking / Physics |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH para a alternativa rejeitada (Server Authority teve lançamento completo em 2026, depois do meu corte de conhecimento); MEDIUM para a decisão, que usa só APIs antigas |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, [Server authority model](https://create.roblox.com/docs/projects/server-authority) (requisitos: `Workspace.AuthorityMode = Server`, `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem`, `SignalBehavior = Deferred`, `UseFixedSimulation`, `StreamingEnabled`; lógica em `RunService:BindToSimulation()`, entrada por `InputAction`, tempo por `time()`), título do anúncio "[Full Release] Ship Fair And Competitive Games with Server Authority" no DevForum (o fórum estava em manutenção e o texto não pôde ser lido) |
| **Post-Cutoff APIs Used** | Nenhuma. Usa `HumanoidRootPart` replicado, `workspace:Raycast`, `RaycastParams`, grupos de colisão, `RunService.Heartbeat`, `PivotTo` |
| **Verification Required** | (1) Corrigir a posição pelo servidor (`PivotTo` na raiz) chega ao cliente dono do personagem e não volta; (2) com o Network Simulator do Studio em 200 ms, andar, pular, esquivar e usar a Investida por 2 min não gera correção nem suspeita |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0003 (Accepted: `Suspicion`, `Log`, `RemoteGate`); ADR-0001 (Accepted: a decisão de golpe inimigo usa a posição do jogador no servidor) |
| **Enables** | ADR-0005 (orçamento do servidor: inclui o custo desta checagem); ADR futuro de PvP (Arena, Vertical Slice) |
| **Blocks** | Épicos Personagem e controles, Combate (esquiva e Investida), Habilidades Q/E/R com movimento, Chefes (empurrão do rugido). Não começam antes deste ADR ser Accepted |
| **Ordering Note** | Reavaliar Server Authority antes da Arena de PvP (Vertical Slice) ou se os logs mostrarem trapaça de movimento frequente |

## Context

### Problem Statement
Por padrão o Roblox dá ao cliente o controle físico do próprio personagem: o servidor recebe a posição pronta. Isso deixa a luta responsiva, mas abre trapaças de velocidade, voo e atravessar paredes. O GDD [rede-e-validacao.md](../../design/gdd/rede-e-validacao.md) (regra 14, fórmula 3) previa só uma checagem de distância **horizontal**, e o gate apontou que o eixo vertical ficou sem checagem. O ADR-0001 também depende disso: na decisão do golpe inimigo, "saiu da área" usa a posição que o cliente informa. Em 2026 o Roblox lançou o **Server Authority** (o servidor simula tudo e o cliente só manda entradas), então é preciso decidir entre ele e o modelo padrão com checagens.

### Constraints
- Primeiro jogo do Renan, ~6 meses, testes no Studio do Windows.
- Combate (ADR-0001) e remotes (ADR-0003) já aceitos no modelo padrão: tempo por `GetServerTimeNow`, compensação própria (`LagComp`), remotes por ação.
- Foco PvE no MVP: um trapaceiro de movimento atrapalha pouco os outros (não há PvP), mas pode farmar mais rápido e fugir de golpes.
- Servidor com até 16 jogadores (Área 1).

### Requirements
- Velocidade horizontal limitada (GDD fórmula 3), com folga para esquiva e habilidades de movimento.
- Subida e voo limitados (eixo vertical).
- Atravessar parede detectado.
- Erro honesto (ping alto, empurrão, queda) não pune; correção só volta a posição.
- A animação e o movimento continuam saindo no mesmo frame do botão.

## Decision

### 1. Modelo padrão, Server Authority desligado
- `Workspace.AuthorityMode` fica no padrão (não `Server`). O personagem de cada jogador continua com dono de rede = o próprio cliente; o código **nunca** chama `SetNetworkOwner` no personagem de um jogador.
- Esquiva e Investida rodam **no cliente**, na hora do botão, com `LinearVelocity` (`VelocityConstraintMode` em `Plane` ou `Line`, para a gravidade continuar valendo, e `MaxForce` finito), removido com `task.delay` no fim. Só mudar `AssemblyLinearVelocity` não basta (o `Humanoid` sobrescreve no chão), e `BodyVelocity` é antigo e não é usado. O servidor aceita ou nega pelo `RemoteGate` (ADR-0003) e, se aceitou, concede a folga de movimento (seção 3).
- Empurrões em **jogadores** (rugido do chefe, 6 studs): o servidor manda `Result("Knockback", {dir, speed, duration})` e o cliente aplica; o servidor concede a folga ao mesmo tempo. Se um trapaceiro ignorar o empurrão, só ele "ganha" (PvE); aceito.
- `walkSpeed` e `JumpHeight` vêm do `MovementConfig` no servidor; o valor do `Humanoid` no cliente nunca é lido para checagem.

### 2. `MovementGuard` (servidor)
Um único laço no `Heartbeat` percorre todos os jogadores a cada `checkInterval` (0,5 s), com a posição da raiz (`HumanoidRootPart`) que o servidor tem. Para cada jogador `Loaded` e vivo:

| Checagem | Regra | Falha |
|---|---|---|
| **Horizontal** | distância XZ desde a última amostra ≤ `walkSpeed × Δt × speedTolerance + folgaHorizontal` (GDD fórmula 3) | volta para a última posição válida, +3 suspeita |
| **Subida** | ganho de altura desde a última amostra ≤ `maxRisePerCheck` (altura do pulo 7,2 + `riseTolerance` 3 = 10,2 studs) `+ folgaVertical` | volta, +3 |
| **Tempo no ar** | se a raiz está a mais de `groundGap` (5 studs; a raiz fica ~3 acima do chão em pé) acima do chão e **não desceu** desde a amostra anterior, soma tempo pairando; passar `maxHoverTime` (1,5 s) sem folga ativa = voo. O raio para o chão (até 50 studs) ignora **só o próprio personagem**: em cima de um chefe, de outro jogador ou de uma caixa conta como chão. Água conta como chão (`IgnoreWater = false`) | volta para a última posição no chão, +3 |
| **Parede** | a cada `Heartbeat` em que a raiz andou mais de 0,1 stud, raio da posição anterior até a nova, só contra o grupo de colisão `Map`, encolhido 1 stud nas pontas (passos curtos não cortam quinas nem pegam a cerca que o jogador pulou); se bate, atravessou | volta, sem suspeita; +3 só a partir da 3ª vez em 10 s |
| **Fora do mapa** | Y abaixo de `killY` (ex.: −100) | renasce (sem suspeita; pode ser queda honesta) |

- **Queda** nunca é punida: descer é livre (só a distância horizontal conta na queda, como o GDD já diz).
- "Última posição válida" só avança quando todas as checagens passam. A posição no chão (para o voo) só avança quando a raiz está a até `groundGap` do chão.
- A correção tem duas partes, sempre juntas: `character:PivotTo(ultimaValida)` no servidor **e** `Result("Correct", {cframe})` para o cliente, que apaga os próprios `LinearVelocity` de esquiva/empurrão, zera `AssemblyLinearVelocity` e se reposiciona. Sem a segunda parte, um impulso ainda ativo no cliente continuaria empurrando depois da correção. O `MovementGuard` ignora a amostra seguinte (dá tempo de a correção chegar).
- Passou do limite, sempre corrige. Se o excesso é pequeno (até `softCorrectFactor` 1,5× o limite), corrige **sem** suspeita, para ping oscilando; acima disso, **com** +3 (fórmula 4 da Rede). Na prática: andar até 2,25× a velocidade normal (1,5 × 1,5) só puxa de volta; acima disso também soma suspeita.
- **Sem escadas, treliças (`TrussPart`) e água funda no MVP.** Subir uma treliça alta ou nadar subindo seria lido como voo. Se o mapa ganhar uma, a peça leva a tag `Climbable` e quem está a até 3 studs dela fica isento do tempo no ar (nunca usar o estado do `Humanoid` no servidor, que vem do cliente).

### 3. Folgas concedidas pelo servidor
`MovementGuard:grant(player, { horizontal: number, vertical: number, duration: number, reason: string })`:
- Esquiva aceita: horizontal = distância da esquiva + 4 (13,2 + 4), vertical 0, duração 0,5 s.
- Investida aceita: horizontal = 28 + 4, duração 0,6 s.
- Empurrão do chefe: horizontal = 6 + 4, vertical 3, duração 0,6 s.
- Folgas somam enquanto ativas e expiram sozinhas; o handler de cada habilidade concede a sua (valores no Catálogo/`MovementConfig`).
- Renascer, teleporte do jogo e entrada no mapa chamam `MovementGuard:reset(player, cframe)`, que define a nova posição válida sem checar.

### 4. Server Authority: quando reavaliar
Fica desligado no MVP. Reavaliar (novo ADR, substituindo este) se **qualquer** um acontecer: (a) começar a Arena de PvP; (b) os logs mostrarem trapaça de movimento em mais de 1% das sessões; (c) o Roblox tornar o recurso o padrão para jogos novos. Ligar exige reescrever movimento, esquiva e combate dentro de `BindToSimulation`, com `InputAction` e `time()`, e revisar o ADR-0001.

### Architecture Diagram

```
CLIENTE (dono do próprio personagem)        SERVIDOR
WASD / pulo → física local ───────────────▶ posição replicada da raiz
Shift → impulso local + Combat.Dodge ─────▶ RemoteGate → aceita → MovementGuard:grant(esquiva)
Q (Investida) → avanço local + Ability ───▶ RemoteGate → aceita → grant(investida)
Result("Knockback") ◀──────────────────────  chefe empurra → grant(empurrão)

                                            MovementGuard (Heartbeat, a cada 0,5 s, todos juntos)
                                              horizontal │ subida │ tempo no ar │ parede │ killY
                                              ok    → avança última posição válida
                                              falha → PivotTo(última válida) + Suspicion.add(+3)
```

### Key Interfaces

```lua
--!strict
-- Servidor: MovementGuard
MovementGuard.new(deps: {
    config: MovementConfig,
    suspicion: Suspicion,                         -- ADR-0003
    clock: () -> number,                          -- GetServerTimeNow; falso nos testes
    wallRay: (origin: Vector3, dir: Vector3) -> RaycastResult?,              -- só grupo Map; falso nos testes
    groundRay: (player: Player, origin: Vector3) -> number?,                  -- distância ao chão; ignora só o próprio personagem
    correct: (Player, CFrame) -> (),              -- PivotTo + Result("Correct"); falso nos testes
}): MovementGuard
MovementGuard:track(player: Player, startCFrame: CFrame)
MovementGuard:untrack(player: Player)
MovementGuard:reset(player: Player, cframe: CFrame)          -- renascer / teleporte do jogo
MovementGuard:grant(player: Player, allowance: Allowance)
MovementGuard:check(player: Player, sample: Sample): CheckOutcome  -- núcleo puro, usado pelos testes
MovementGuard:stepWall(player: Player, from: Vector3, to: Vector3): CheckOutcome  -- a cada Heartbeat com movimento

export type Allowance = { horizontal: number, vertical: number, duration: number, reason: string }
export type Sample = { position: Vector3, groundDistance: number?, time: number }
export type CheckOutcome = "ok" | "soft_correct" | "correct" | "respawn"
```

`MovementConfig` (dados, `ReplicatedStorage/Shared/Config/Movement`):

| Chave | Valor | Faixa segura |
|---|---|---|
| walkSpeed | 16 | 14–20 (Personagem) |
| jumpHeight | 7,2 | padrão do Roblox |
| checkInterval | 0,5 s | 0,25–1,0 |
| speedTolerance | 1,5 | 1,2–2,0 |
| softCorrectFactor | 1,5 | 1,2–2,0 |
| riseTolerance | 3 studs | 2–5 |
| groundGap | 5 studs | 4–7 (raiz em pé ~3) |
| maxHoverTime | 1,5 s | 1,0–2,5 (pulo normal fica ~0,54 s no ar: 2·√(2·7,2/196,2)) |
| wallStrikeLimit / wallStrikeWindow | 3 / 10 s | 2–5 / 5–20 s |
| groundRayLength | 50 studs | — |
| killY | −100 | abaixo do ponto mais baixo do mapa |
| allowancePadding | 4 studs | 2–6 |

### Implementation Guidelines
- O personagem de um jogador **must** continuar com dono de rede = o próprio cliente; o código **must never** chamar `SetNetworkOwner` nele nem ligar `Workspace.AuthorityMode = Server` sem um novo ADR.
- Toda checagem de movimento **must** usar valores do `MovementConfig` no servidor, **never** propriedades do `Humanoid` lidas do cliente.
- Toda ação que move o jogador além do andar normal (esquiva, avanço, empurrão, lançamento) **must** conceder folga com `MovementGuard:grant` no mesmo handler que a aceita.
- Todo reposicionamento feito pelo jogo (renascer, teleporte) **must** chamar `MovementGuard:reset`.
- A checagem **must** rodar num laço só para todos os jogadores: 1 raio para o chão por jogador a cada 0,5 s e 1 raio de parede por jogador por `Heartbeat` em que ele se moveu.
- Raios de parede **must** usar só o grupo de colisão `Map`; o raio para o chão **must** ignorar só o próprio personagem.
- Toda correção **must** mandar `PivotTo` no servidor **e** `Result("Correct")` ao cliente.
- Impulsos no cliente **must** usar `LinearVelocity` com `MaxForce` finito e **must never** usar `BodyVelocity`.
- Queda **must never** gerar suspeita; correção pequena (até `softCorrectFactor`) **must** voltar a posição sem suspeita.
- O núcleo (`MovementGuard:check`) **must** receber tempo, posições e raios por injeção, para teste de unidade.

## Alternatives Considered

### Alternative 1: Server Authority do Roblox
- **Description**: `Workspace.AuthorityMode = Server`; o servidor simula personagens e física, o cliente manda entradas por `InputAction` e prevê com rollback.
- **Pros**: solução oficial; acaba com voo, velocidade e parede de verdade, não por amostragem; esquiva e dash viram parte da simulação.
- **Cons**: exige `SignalBehavior` Deferred, simulação fixa, replicação nova e Input Action System; a lógica de jogo vai para `BindToSimulation` com `time()` em vez de `GetServerTimeNow`; ferramentas (`Tool`) só em parte; contradiz o modelo dos ADRs 0001 e 0003 já aceitos; recurso novo, com poucos tutoriais e bugs relatados (ex.: sessões recebendo estado em taxa reduzida); mais CPU no servidor; curva alta para um primeiro jogo.
- **Rejection Reason**: risco e retrabalho altos para um jogo PvE de 6 meses. Reavaliar antes do PvP (seção 4).

### Alternative 2: Servidor move o personagem (dono de rede = servidor)
- **Description**: `SetNetworkOwner(nil)` no personagem; o cliente manda as teclas por remote e o servidor move.
- **Pros**: sem trapaça de movimento.
- **Cons**: cada passo atrasa um ping inteiro (andar fica "pesado"); o Roblox não faz previsão nesse modelo sem Server Authority; quebra a regra "apertou, saiu na hora".
- **Rejection Reason**: piora a sensação de controle, que é o Pilar 3.

### Alternative 3: Só a checagem horizontal do GDD
- **Description**: manter a fórmula 3 como está.
- **Pros**: mais simples.
- **Cons**: voo, pulo infinito e atravessar parede passam livres; foi exatamente o ponto do gate.
- **Rejection Reason**: deixa o buraco aberto.

## Consequences

### Positive
- Andar, pular e esquivar continuam instantâneos, sem nada novo para aprender.
- Velocidade, voo e parede passam a ter checagem, com custo pequeno.
- Compatível com os ADRs 0001 e 0003 sem mudanças.
- Testável sem Roblox (`check` com raios falsos).

### Negative
- Checagem por amostragem: um trapaceiro esperto pode andar um pouco acima do normal (até a folga) sem ser pego.
- Jogadores com ping muito alto podem levar algumas correções (voltar um pouco), sem suspeita na maioria dos casos.
- Um trapaceiro pode ignorar empurrões em si mesmo.

## Risks
- **Correção que "puxa" jogador honesto** (ping oscilando, pacotes juntos). Mitigação: `softCorrectFactor` corrige sem suspeita; teste com Network Simulator em 200 ms antes do Vertical Slice; valores em dados.
- **Plataformas móveis, trampolins ou elevadores** no mapa (não há no MVP) gerariam falso voo. Mitigação: qualquer peça assim **must** conceder folga ou chamar `reset`; listado para o GDD de mapa.
- **Correção pelo servidor brigar com a física do cliente.** Mitigação: `PivotTo` + `Result("Correct")` sempre juntos (seção 2); verificação 1 no Studio.
- **Velocidade até 2,25× sem suspeita** (só correção). Aceito: correção já tira a vantagem; a suspeita fica para o que não é rede ruim.
- **Nadar subindo** pode passar da subida por checagem. Mitigação: sem água funda no MVP.
- **Server Authority virar padrão** e este modelo ficar antigo. Mitigação: gatilhos de reavaliação na seção 4; o núcleo puro de regras de jogo (Catálogo, `LagComp`) é reaproveitável.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| rede-e-validacao.md | Regra 14 e fórmula 3: checagem de velocidade a cada 0,5 s, volta para a última posição válida | `MovementGuard`, checagem horizontal |
| rede-e-validacao.md | Gate, ponto 6: eixo vertical sem checagem | Subida, tempo no ar, `killY` |
| rede-e-validacao.md | Edge Case: `walkSpeed` alterado no cliente | Valores só do `MovementConfig` no servidor |
| rede-e-validacao.md | Edge Case: ping alto corrigido várias vezes não chega a kick | Correção leve sem suspeita |
| rede-e-validacao.md | Open Question: Server Authority para movimento | Rejeitado no MVP, com gatilhos de reavaliação |
| personagem-e-controles.md | Regras 5 e 8: esquiva no cliente, `walkSpeed` 16 | Esquiva local + `grant`; config no servidor |
| habilidades-qer.md | Investida 28 studs; parede para o avanço sem suspeita | `grant` 28 + 4; raio de parede só bate se atravessou |
| chefes.md | Regra 2: rugido empurra jogadores 6 studs | `Result("Knockback")` + `grant` |
| ADR-0001 | Decisão do golpe inimigo usa a posição do jogador no servidor | A posição passa a ser conferida |

## Performance Implications
- **CPU**: 16 jogadores: 32 raios para o chão por segundo + até ~960 raios de parede por segundo (1 por `Heartbeat` por jogador em movimento), curtos e só contra o grupo `Map`; desprezível.
- **Memory**: poucas dezenas de bytes por jogador.
- **Load Time**: nenhum.
- **Network**: nenhum tráfego novo, exceto `Knockback` e correções raras.

## Migration Plan
O protótipo não tem checagem de movimento e não é migrado. O código novo nasce com `MovementGuard`.

## Validation Criteria
- **Testes unitários** (`check` com relógio e raios falsos): 30 studs em 0,5 s sem folga → corrige e +3 (critério do GDD); o mesmo com Investida aceita → ok; subir 20 studs num intervalo sem folga → corrige; ficar 2 s a 10 studs do chão sem descer → corrige para a última posição no chão; cair 60 studs → ok; raio de parede bate → corrige sem suspeita, e a 3ª batida em 10 s soma +3; em cima de um chefe por 3 s → ok (o chão inclui outras peças); excesso de 1,3× → corrige sem suspeita; depois de `reset` → a amostra seguinte não pune.
- **Studio (curto):** Network Simulator em 200 ms, 2 min andando, pulando, esquivando e usando a Investida → nenhuma correção com suspeita no Output.
- **Studio (trapaça simulada):** mudar `WalkSpeed` para 50 no cliente pela linha de comando do Studio → o personagem é puxado de volta.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md) — posição do defensor na decisão do golpe inimigo.
- [ADR-0003](adr-0003-remotes-e-validacao.md) — `Suspicion`, `RemoteGate`, `Result`.
- [design/gdd/rede-e-validacao.md](../../design/gdd/rede-e-validacao.md), [design/gdd/personagem-e-controles.md](../../design/gdd/personagem-e-controles.md) — atualizados junto com este ADR.
