# Control Manifest

> **Engine**: Roblox (live, referência fixada em 2026-12-08), Luau `--!strict`, Rojo 7.7.0
> **Last Updated**: 2026-12-08
> **Manifest Version**: 2026-12-08
> **ADRs Covered**: ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007
> **ADRs Left Out**: nenhum (os 7 estão Accepted)
> **Status**: Active — regenerate with `/create-control-manifest update` when ADRs change

`Manifest Version` é a data em que este manifesto foi gerado. As histórias guardam essa data quando são escritas, e o `/story-readiness` compara para achar histórias feitas com regras antigas.

Folha rápida para quem programa: o que fazer e o que nunca fazer, tirado dos ADRs aceitos, de `.claude/rules/luau-code.md` e de `docs/engine-reference/roblox/`. O porquê de cada regra está no ADR citado.

**Caminhos valem pelo ADR-0006** (quando um ADR antigo cita outro caminho, vale este): `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`, `src/shared` → `ReplicatedStorage.Shared`, `src/packages` → `ServerStorage.Packages`, `src/character` → `StarterPlayer.StarterCharacterScripts` (ADR-0007). `PlayerData` fica em `ServerScriptService.Server.Data`; `LagComp` em `ReplicatedStorage.Shared.Config.LagComp`.

---

## Foundation Layer Rules

*Vale para: rede e remotes, salvamento, movimento, orçamento do servidor, organização do código e testes (ADRs 0001–0006)*

### Required Patterns
- **Projeto:** só dois scripts de entrada em `src/` (`Main.server.luau`, `Main.client.luau`), mais as duas exceções de `src/character` (script `Health` vazio e o LocalScript dos estados do `Humanoid`); todo o resto é `ModuleScript` — source: ADR-0006, ADR-0007
- **Módulos com estado recebem dependências em `X.new(deps)`**; `require` direto só para módulos sem estado (tipos, config, `HitShapes`, funções puras) — source: ADR-0006
- **`Main.server`/`Main.client` saem sem iniciar nada quando `ServerScriptService` tem o atributo `TestMode`** — source: ADR-0006
- **Valores de jogo em `src/shared/Config/`** (ou `src/server/` se forem segredo); `src/shared` só tem o que o cliente pode ver — source: ADR-0006, ADR-0003
- **Todo módulo de lógica tem um `tests/unit/<sistema>/<Modulo>.spec.luau`** antes da história fechar; specs usam `TestKit`, relógio, `rng` e armazenamento falsos — source: ADR-0006
- **PR só entra com `stylua --check`, `selene`, `luau-lsp analyze` e `rojo build` (jogo e teste) passando** no GitHub — source: ADR-0006
- **Todo remote está no `NetSchema`**, um remote por ação em `Remotes/<Área>/<Ação>`, criado pelo `RemoteGate` ao iniciar — source: ADR-0003
- **Todo pedido do cliente passa pelo `RemoteGate`** na ordem frequência → formato → estado → handler; handlers recebem só `(player, ...args validados)` e rodam em `xpcall` — source: ADR-0003
- **Validadores rejeitam NaN, infinito, `table`, `Instance`, `buffer` e string longa**; argumento faltando = inválido, sobrando = ignorado — source: ADR-0003
- **Negado por estado ou regra responde `Result("Denied", {action, reason, cooldownEndsAt?})`**; negado por frequência ou formato não responde nada — source: ADR-0003
- **`State` manda só seções mudadas, no máximo 1 envio por jogador a cada 0,1 s**; `State`, `Result` e `Fx` levam só tabelas sem buracos e sem `Instance` — source: ADR-0003
- **Recargas e tempo de combate no servidor usam `workspace:GetServerTimeNow()`**; `os.clock` só para medir desempenho e para o intervalo de gravação do `PlayerData` — source: ADR-0001, ADR-0002, ADR-0003
- **Suspeita só por `Suspicion.add`**; kick em 20 pontos (no Studio só log) — source: ADR-0003
- **Todo acesso a dados salvos passa por `PlayerData`**; mudanças são síncronas (sem yield entre ler e escrever) e gasto + prêmio da mesma ação vão na mesma função (ex.: `applyRoll`) — source: ADR-0002
- **Gravação importante por `PlayerData.requestImportantSave`** (rolar, despertar, comprar, concluir missão); `minWriteGap` 7 s — source: ADR-0002
- **`profile.Data` só com string, número, booleano e tabela** (lista sem buraco ou mapa com chave string); datas em `os.time()` — source: ADR-0002
- **No Studio o armazenamento é `PlayerData_dev`**, escolhido num único lugar (`PlayerDataConfig`); `loadTimeout` 60 s obrigatório (passar `Cancel` desliga o limite da ProfileStore) — source: ADR-0002
- **Kick quando `OnLastSave("External")`**; não usar `OnSessionEnd` para isso — source: ADR-0002
- **Jogador fora de `Loaded` tem pedidos de progresso recusados** (só `Net.Ping` passa em `Loading`; `ReadOnly` só onde `readOnlyOk`) — source: ADR-0002, ADR-0003
- **Personagem do jogador continua do próprio cliente**; checagem de movimento pelo `MovementGuard` num laço só, com valores do `MovementConfig` do servidor — source: ADR-0004
- **Toda ação que move o jogador além do andar (esquiva, avanço, empurrão, lançamento) chama `MovementGuard:grant` no mesmo handler que a aceita**; todo teleporte e renascer chama `MovementGuard:reset` — source: ADR-0004, ADR-0007
- **Toda correção = `PivotTo` no servidor + `Result("Correct", {cframe})`** ao cliente — source: ADR-0004
- **Impulsos no cliente usam `LinearVelocity` com `MaxForce` finito** — source: ADR-0004
- **Raios de parede só contra o grupo de colisão `Map`; raio para o chão ignora só o próprio personagem** — source: ADR-0004
- **Um só `Heartbeat` de jogo chama os sistemas em ordem, cada um dentro de `PerfMonitor:measure` com a etiqueta da tabela de orçamento** — source: ADR-0005
- **Números de desempenho em `PerfConfig`/`EnemyPerfConfig`** — source: ADR-0005

### Forbidden Approaches
- **Nunca `RemoteFunction`** (`InvokeServer`/`InvokeClient`) — `Result` cobre o caso sem risco de travar o servidor — source: ADR-0003
- **Nunca conectar `OnServerEvent` fora do `RemoteGate`** nem criar `RemoteEvent` fora dele — pula frequência, formato e estado — source: ADR-0003
- **Nunca biblioteca de rede** (Blink, Zap, ByteNet, Packet, Warp) no MVP — custo maior que o ganho; rever no Vertical Slice — source: ADR-0003
- **Nunca confiar em dano, alvo, resultado, preço ou posição final vindos do cliente** — source: ADR-0001, ADR-0003
- **Nunca importar ProfileStore ou `DataStoreService` fora do `PlayerData`**; nunca `SetAsync` em dados de jogador; nunca `params.Steal` fora de ferramenta de suporte; nunca gravar de novo no `BindToClose` — source: ADR-0002
- **Nunca ProfileService, DataStore2 ou código próprio de trava** — source: ADR-0002
- **Nunca `SetNetworkOwner` no personagem de um jogador nem `Workspace.AuthorityMode = Server`** sem novo ADR — source: ADR-0004
- **Nunca `BodyVelocity`**; nunca só `AssemblyLinearVelocity` para impulso — source: ADR-0004
- **Nunca ler propriedades do `Humanoid` do cliente para checar movimento ou estado** — source: ADR-0004, ADR-0007
- **Nunca escadas, `TrussPart` ou água para nadar no mapa do MVP** sem a tag `Climbable` / `SeaZone` — source: ADR-0004, ADR-0007
- **Nunca `while true` nem `task.delay` por inimigo ou por golpe**; nunca um segundo `Heartbeat` de jogo — source: ADR-0005, ADR-0006
- **Nunca yield dentro de `PerfMonitor:measure`** — source: ADR-0005
- **Nunca `RemoteGate:processAs` ligado a um remote** (só testes) — source: ADR-0005
- **Nunca `TweenService` no servidor em peça que se move** — source: ADR-0005
- **Nunca criar instâncias à mão no Studio dentro de `Server`, `Client`, `Shared`, `Packages`** (o Rojo apaga) — source: ADR-0006
- **Nunca `require` de algo em `prototypes/`**; código de protótipo é copiado e revisado — source: ADR-0006
- **Nunca `tests/` no `default.project.json`**; nunca `rojo serve test.project.json` com o `Despertar.rbxl` aberto — source: ADR-0006
- **Nunca vários scripts soltos, um por sistema** — source: ADR-0006

### Performance Guardrails
- **Servidor**: média ≥ 58 quadros/s; nunca abaixo de 45 por mais de 2 s; nosso código ≤ 8 ms/quadro em média, p95 ≤ 12 ms — source: ADR-0005
- **`MovementGuard`**: 0,5 ms/quadro; 1 raio de chão por jogador a cada 0,5 s + 1 raio de parede por `Heartbeat` com movimento — source: ADR-0005, ADR-0004
- **`RemoteGate` + `PlayerData` + `State`**: 0,5 ms/quadro — source: ADR-0005
- **Folga**: 1,5 ms/quadro reservados — source: ADR-0005
- **Banda**: servidor → cliente ≤ 30 KB/s em média (pico 50); cliente → servidor ≤ 2 KB/s — source: ADR-0005
- **`Fx`**: < 1000 bytes por pacote, só para jogadores a até `fxRadius` (150 studs) — source: ADR-0003
- **DataStore**: ~9 pedidos/min/jogador no pior caso; save de 5–30 KB — source: ADR-0002
- **Teste de carga no Studio**: passa com média ≤ 4 ms (metade do orçamento) — source: ADR-0005

---

## Core Layer Rules

*Vale para: combate, vida e dano, estados do jogador, habilidades (ADRs 0001 e 0007)*

### Required Patterns
- **O servidor decide todo acerto e dano**; o cliente manda só intenções (`aimDir`, `origin`, `pressTime`) — source: ADR-0001
- **Todo tempo do cliente passa por `LagComp.acceptedTime`**; rebobinar respeita `playerRewind`/`viewRewind`, nunca acima de `maxRewind` (0,25 s) — source: ADR-0001
- **Teste de acerto com `HitShapes` nas duas posições** (rebobinada e atual), com `hitTolerance`, e linha de visão contra o grupo `Map` — source: ADR-0001
- **Histórico de posições num laço só a 20 Hz para todos os inimigos** — source: ADR-0001
- **Golpe inimigo decidido em `T + grace` numa fila única conferida a cada `Heartbeat`**, com a regra da esquiva (`dodgeCovers`) — source: ADR-0001
- **Aviso de inimigo por atributos com ritmo**: `TelegraphShape`, `TelegraphCFrame`, `TelegraphSize`, `TelegraphProgress`, `TelegraphAt`, `TelegraphRate` e por último `TelegraphEndsAt` (`-1` se pausado), via `Telegraph.start/setRate` — source: ADR-0001, ADR-0007
- **Mudar o ritmo do aviso (Congelar, Lento) reagenda a decisão do golpe** — source: ADR-0007
- **Projéteis simulados no servidor a partir da origem aceita, com posições atuais**; em `hits > 1`, só o primeiro acerto rebobina — source: ADR-0001
- **Vida e estados moram em `Health` e `CombatState` no servidor**; atributos `Hp`, `MaxHp`, `CombatState`, `StunEndsAt` espelham para o cliente — source: ADR-0007
- **Todo dano passa por `Damage.apply`**, na ordem: morto/protegido → esquiva/contra → crítico → escudo → congelado → postura → vida → crédito → reação → morte — source: ADR-0007
- **`Humanoid` só espelha:** `MaxHealth` antes de `Health`, espelho nunca abaixo de 1 com renascer pendente; `BreakJointsOnDeath = false`, `RequiresNeck = false`, estado `Dead` desligado (no cliente dono para jogador, no servidor para inimigo); script `Health` padrão substituído; `CharacterAutoLoads = false`; botão de reset desligado — source: ADR-0007
- **Renascer com `LoadCharacter` numa tarefa própria com `pcall`**, depois `MovementGuard:reset` — source: ADR-0007
- **`FallenPartsDestroyHeight` abaixo do `killY`** — source: ADR-0007
- **Atordoado e Morto conferidos no servidor** (estado do `RemoteGate`); o cliente só aplica a velocidade (30%) e bloqueia botões — source: ADR-0007
- **Todo sorteio usa o `rng` injetado** (`Random.new()` do servidor; testes com semente) — source: ADR-0007
- **Tempo de combate e avisos usam `GetServerTimeNow`; o cliente desenha o aviso com o mesmo relógio** — source: ADR-0001

### Forbidden Approaches
- **Nunca o cliente dizer quem acertou** — trapaça fácil — source: ADR-0001
- **Nunca rebobinar sem limite** nem pelo tempo que o cliente disser — source: ADR-0001
- **Nunca `GetPartBoundsInBox` para alvo rebobinado** — só vê a posição atual e usa caixa alinhada — source: ADR-0001
- **Nunca aviso de inimigo por `UnreliableRemoteEvent`/`Fx`** — source: ADR-0001, ADR-0003
- **Nunca deixar a engine passar um inimigo para um cliente** — source: ADR-0001
- **Nunca escrever `hp`, o atributo `Hp` ou `Humanoid.Health` fora de `Damage.apply`/`Health:heal`/`Health:setMax`**; nunca ler `Humanoid.Health` para decidir algo — source: ADR-0007
- **Nunca `humanoid:TakeDamage` nem `Humanoid.Died` como fonte da verdade** — source: ADR-0007
- **Nunca `math.random`** — source: ADR-0007
- **Nunca pausar o aviso apagando e recriando o aviso** — source: ADR-0007
- **Nunca Server Authority do Roblox no MVP** — reavaliar antes da Arena PvP — source: ADR-0001, ADR-0004

### Performance Guardrails
- **Combate** (acertos, `LagComp`, histórico 20 Hz, `Damage.apply`, reagendamentos): 1,5 ms/quadro — source: ADR-0005, ADR-0007
- **Histórico**: 20 amostras × ~40 inimigos ≈ 50 KB — source: ADR-0001

---

## Feature Layer Rules

*Vale para: inimigos e IA, chefes, roleta, economia, missões, nível, treino (ADRs 0002, 0005, 0007)*

### Required Patterns
- **Inimigos: `Humanoid` + `MoveTo`, estados não usados desligados ao nascer** (`Climbing`, `Swimming`, `Seated`, `FallingDown`, `Ragdoll`, `Flying`, `PlatformStanding`) — source: ADR-0005
- **`HumanoidRootPart:SetNetworkOwner(nil)` ao nascer e toda vez que acordar, depois de desancorar**; nunca em peça ancorada — source: ADR-0005, ADR-0001
- **Dormindo (sem jogador a 120 studs): raiz ancorada, sem pensar, sem histórico** — source: ADR-0005
- **No máximo `maxAwakeEnemies` (60) acordados + chefe**; os mais longe dormem primeiro; extras de escala não nascem com o limite cheio — source: ADR-0005
- **IA pensa por turnos espalhados (`EnemyScheduler`, 12 turnos, 0,2 s)** — source: ADR-0005
- **`ComputeAsync` só pela `PathQueue`, em `pcall`**: ≤ 8/s no servidor, ≤ 4 ao mesmo tempo, ≤ 1/s por inimigo; `NoPath` = linha reta — source: ADR-0005
- **Modo econômico em degraus só mexe em IA ociosa, inimigos acordados, extras e `fxRadius`** — source: ADR-0005
- **Economia, Missões, Treino e Chefes recebem abates só por `CombatEvents.Killed`** (e `PerfectDodge`, `CounterHit`, `PlayerDied`); callbacks nunca esperam — source: ADR-0007
- **Crédito calculado na morte, só com jogadores ainda no servidor, ≥ 10% da vida máxima** — source: ADR-0007
- **Limites diários pelo `DayClock` (UTC−3, deslocamento em dados)**; poções guardam `remainingSeconds` que só desconta com o jogador no jogo — source: ADR-0007
- **Avisos no chat e na fila do HUD só por `Result("Announce", {text, priority, scope})`** — source: ADR-0007
- **Itens de Coletar: registro no servidor (`QuestDrops`), `Result("Drop")` só para o dono, pegar por `Quest.Collect` com dono, validade e distância conferidos** — source: ADR-0007
- **Compras com Robux (Vertical Slice): `ProcessReceipt` idempotente via `receipts` + `PlayerData.saveNowAsync`**; só `PurchaseGranted` com gravação confirmada — source: ADR-0002

### Forbidden Approaches
- **Nunca inimigos sem `Humanoid` (raiz ancorada movida por `CFrame`)** salvo se o teste de carga mandar — source: ADR-0005
- **Nunca o Combate chamar Economia/Missões/Treino direto** — usar o sinal — source: ADR-0007
- **Nunca `BindableEvent` para eventos de jogo** — usar o `Signal` em Luau puro — source: ADR-0007
- **Nunca o modo econômico cortar combate, avisos, `LagComp` ou salvamento** — source: ADR-0005

### Performance Guardrails
- **Inimigos e IA**: 3,0 ms/quadro — source: ADR-0005
- **Chefe**: 0,5 ms/quadro — source: ADR-0005
- **Missões, Economia, Fragmentos no mapa**: 0,5 ms/quadro, por evento — source: ADR-0005

---

## Presentation Layer Rules

*Vale para: HUD, efeitos, sons, câmera (cliente)*

### Required Patterns
- **A interface é só cliente; toda ação que muda o jogo é um pedido** por `NetClient.get(...)`; a previsão é desfeita ao receber `Result("Denied")` — source: ADR-0003
- **HUD lê vida e estados dos atributos `Hp`/`MaxHp`/`CombatState`/`StunEndsAt` e os dados do `State`** — source: ADR-0007, ADR-0003
- **Aviso de inimigo desenhado com `Telegraph.progressAt` e `GetServerTimeNow()`**, relendo ao mudar `TelegraphEndsAt` — source: ADR-0001, ADR-0007
- **Avisos no chat com `TextChannel:DisplaySystemMessage` no cliente** (`TextChatService`, canal `RBXGeneral`) — source: ADR-0007
- **Tween de efeitos só no cliente** — source: ADR-0005

### Forbidden Approaches
- **Nunca o cliente mostrar dano ou resultado que o servidor não confirmou** (som de impacto só com confirmação) — source: ADR-0003
- **Nunca o servidor tentar escrever direto no chat** — source: ADR-0007

---

## Global Rules (All Layers)

### Naming Conventions
| Element | Convention | Example | Source |
|---------|-----------|---------|--------|
| Módulos / tipos | PascalCase | `RemoteGate`, `PlayerData`, `LagCompConfig` | ADR-0003, ADR-0006 (`naming.*` não configurado) |
| Funções e métodos | camelCase | `requestImportantSave`, `acceptedTime` | ADR-0001, ADR-0002 |
| Ações de rede | `<Área>.<Ação>` | `Combat.M1`, `Quest.Accept` | ADR-0003 |
| Arquivos | nome do módulo + `.luau`; scripts `.server.luau`/`.client.luau`; testes `.spec.luau` | `MovementGuard.luau`, `RemoteGate.spec.luau` | ADR-0006 |
| Atributos | PascalCase | `TelegraphEndsAt`, `StunEndsAt` | ADR-0001, ADR-0007 |
| Constantes / config | camelCase em tabelas de config | `maxRewind`, `minWriteGap` | ADR-0001, ADR-0002 |

### Performance Budgets
| Target | Value | Source |
|--------|-------|--------|
| Framerate do servidor | 60 (média ≥ 58) | ADR-0005 (`performance.*` não configurado) |
| Frame budget (nosso código) | 8 ms média, 12 ms p95 | ADR-0005 |
| Banda por jogador | 30 KB/s média, 50 pico | ADR-0005 |
| Draw calls / memória | não definidos (cliente; celular no Vertical Slice) | — |

### Approved Libraries / Addons
- **ProfileStore 1.0.3** (MadStudio, Apache-2.0), arquivo único em `src/packages` com `LICENSE` — salvamento — source: ADR-0002
- **Ferramentas (Rokit):** rojo 7.7.0, selene, stylua, luau-lsp (versões fixas em `rokit.toml`) — source: ADR-0006
- **`TestKit`** nosso (não Jest Lua no MVP) — source: ADR-0006

### Forbidden APIs (Roblox live)
`docs/engine-reference/roblox/` não tem `deprecated-apis.md`; estas vêm das regras de Luau do projeto e dos ADRs:
- `wait`, `spawn`, `delay` — usar `task.wait`/`task.spawn`/`task.delay` — source: `.claude/rules/luau-code.md`
- `BodyVelocity` e outros `Body*` — source: ADR-0004
- `RemoteFunction` — source: ADR-0003
- `math.random` — source: ADR-0007

### Cross-Cutting Constraints
- **Todo arquivo começa com `--!strict`** e funções públicas têm tipos e comentário de documentação — source: ADR-0006, `.claude/rules/luau-code.md`
- **Serviços pegos uma vez no topo** (`game:GetService`) — source: `.claude/rules/luau-code.md`
- **Toda chamada a DataStore, MarketplaceService e HttpService em `pcall`** — source: `.claude/rules/luau-code.md`, ADR-0002
- **Desconectar conexões que não servem mais; sem alocação em `Heartbeat`/`RenderStepped`** — source: `.claude/rules/luau-code.md`, ADR-0005
- **Números de jogo em config, nunca no meio da lógica** — source: ADR-0001–0007, `.claude/rules/luau-code.md`
- **Funções puras e núcleos testáveis recebem tempo, posições, raios e `rng` por injeção** — source: ADR-0001, ADR-0003, ADR-0004, ADR-0007
- **Exploiters controlam o cliente por completo:** moeda, inventário e compras só no servidor — source: `docs/engine-reference/roblox/current-best-practices.md`
- **Itens aleatórios pagos mostram as chances** (política do Roblox) — source: `docs/engine-reference/roblox/current-best-practices.md`
