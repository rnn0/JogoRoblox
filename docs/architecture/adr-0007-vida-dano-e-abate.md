# ADR-0007: Vida, dano, estados do jogador e evento de abate

## Status
Accepted

> Aceito por Renan em 2026-12-08 (card). Valores continuam em dados; ajustar números não exige novo ADR.

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho, a partir da revisão de arquitetura de 2026-12-08), roblox-specialist (validação de engine: sem bloqueios; notas incorporadas)

## Summary
A revisão de arquitetura achou que nenhum ADR decide onde fica a vida de jogadores e inimigos, como o dano é aplicado, como valem os estados Atordoado e Morto num personagem que o cliente move, e como Economia, Missões e Treino ficam sabendo de um abate; o modelo de aviso do ADR-0001 também não previa Congelar e Lento. Decidido: a vida e os estados moram em módulos nossos no servidor (`Health`, `CombatState`), todo dano passa por **uma única função** (`Damage.apply`) que guarda o crédito de cada atacante e dispara um **sinal de abate** em memória, o `Humanoid` só espelha a vida para a tela, e os avisos de inimigo passam a ter **ritmo** (pausar e desacelerar); avisos no chat, o relógio do dia (Brasília), o sorteio e o resgate do mar ficam decididos aqui também.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Core (estado de combate) |
| **Layer** | Core |
| **Knowledge Risk** | MEDIUM — o comportamento do `Humanoid` (morte em vida 0, script padrão de regeneração, replicação da vida num personagem do cliente) e o `TextChatService` mudam com o tempo; nenhuma API nova é usada |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, ADR-0001 a ADR-0006, `docs/registry/architecture.yaml`, `docs/architecture/architecture-review-2026-12-08.md` |
| **Post-Cutoff APIs Used** | Nenhuma. Usa `Humanoid` (`MaxHealth`, `Health`, `BreakJointsOnDeath`, `SetStateEnabled`, `WalkSpeed`), `Players.CharacterAutoLoads`, `Player:LoadCharacter`, atributos de Instance, `Random`, `os.time`, `TextChannel:DisplaySystemMessage` (cliente) |
| **Verification Required** | (1) Com o script padrão `Health` substituído e `Health` do `Humanoid` só escrito pelo servidor, a vida não regenera sozinha nem diverge na tela; (2) o estado `Dead` do `Humanoid` desligado impede a morte automática no cliente dono do personagem; (3) `DisplaySystemMessage` mostra o aviso no chat do cliente; (4) desligar `Swimming` no `Humanoid` do jogador impede nadar no mar; (5) o botão de reset desligado e `FallenPartsDestroyHeight` abaixo do `killY` evitam morte fora do `Health` |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 (acerto, aviso e esquiva), ADR-0002 (dados salvos), ADR-0003 (remotes, `Result`), ADR-0004 (`MovementGuard`), ADR-0005 (orçamento, laço único), ADR-0006 (pastas e testes) — todos Accepted |
| **Enables** | Manifesto de controle e épicos de Combate, Habilidades, Inimigos, Chefes, Economia, Missões e Treino |
| **Blocks** | Épicos de Combate, Habilidades Q/E/R, Inimigos e IA, Chefes, Economia (recompensa por abate), Missões (contagem) e Treino (XP de maestria). Não começam antes deste ADR ser Accepted |
| **Ordering Note** | Altera o ADR-0001 só na seção 3 (aviso do inimigo ganha ritmo); o resto do ADR-0001 fica igual |

## Context

### Problem Statement
Os GDDs de Combate, Personagem, Habilidades, Inimigos e Chefes pedem vida, regeneração, morte, atordoamento, escudo, postura, crédito de 10% e um "evento de abate" que três sistemas escutam. Os ADRs 0001–0006 decidem como o golpe acerta, mas não **onde a vida mora nem quem pode mudá-la**. No Roblox isso importa: o personagem do jogador é movido pelo próprio cliente (ADR-0004), o `Humanoid` mata sozinho em vida 0 e o personagem padrão traz um script que regenera vida; se cada sistema mexer na vida do seu jeito, crédito, recompensa e "PERFEITO!" ficam inconsistentes. A revisão também mostrou que o Congelar do Guardião do Tempo pausa um aviso que o ADR-0001 desenha a partir de uma hora fixa.

### Constraints
- Servidor decide tudo; cliente só mostra (ADR-0003).
- Personagem do jogador é do cliente; o servidor só corrige posição (ADR-0004).
- Um único `Heartbeat` de jogo; nada de laço ou `task.delay` por entidade (ADR-0005).
- Módulos com estado recebem dependências em `new(deps)` e têm testes (ADR-0006).
- Primeiro jogo, desenvolvedor solo: poucas peças novas.

### Requirements
- Vida de jogadores, inimigos e chefe com uma única fonte da verdade no servidor.
- Uma ordem fixa para aplicar dano (invencível, escudo, crítico, postura, vida, reação, morte).
- Crédito de 10% por atacante e um evento de abate com a lista de quem tem crédito.
- Atordoado e Morto valendo no servidor e mostrados no cliente.
- Congelar e Lento pausando ou desacelerando avisos sem quebrar a esquiva com ping.
- Avisos no chat, limites diários no horário de Brasília, sorteio testável.

## Decision

### 1. Onde a vida mora
- **`Health` (servidor)** guarda `hp` e `maxHp` de toda entidade de combate (jogador, inimigo, chefe), indexada por um `EntityId` (o `UserId` do jogador ou um número do inimigo). É o único módulo que muda vida.
- **Espelho para a tela:** a cada mudança, o servidor escreve os atributos `Hp` e `MaxHp` no modelo (personagem, inimigo, chefe). HUD, barras de inimigo e barra do chefe leem esses atributos.
- **`Humanoid` não decide nada:**
  - Jogador: `Players.CharacterAutoLoads = false` (o servidor chama `LoadCharacter` no renascer); o script padrão `Health` do personagem é substituído por um script vazio com o mesmo nome em `StarterCharacterScripts` (sem regeneração do Roblox); `Humanoid.BreakJointsOnDeath = false` e `RequiresNeck = false`; o estado `Dead` do `Humanoid` é desligado no cliente dono (`SetStateEnabled`), por um LocalScript em `StarterCharacterScripts` que roda a cada nascimento, antes de qualquer dano. O botão de reset do menu é desligado (`StarterGui:SetCore("ResetButtonCallback", false)`). O servidor copia `hp`/`maxHp` para `Humanoid.MaxHealth`/`Health` (nessa ordem, porque `Health` é limitado pelo `MaxHealth`) só para a barra padrão e o nome, com o espelho nunca abaixo de 1 enquanto o renascer está pendente; nunca lê de volta.
  - **Pasta nova no Rojo** (complementa o ADR-0006): `src/character/` → `StarterPlayer.StarterCharacterScripts`, só com o `Health` vazio e o LocalScript dos estados. São as únicas exceções à regra "dois scripts de entrada".
  - Inimigos e chefe: o mesmo, sem `LoadCharacter`; o estado `Dead` é desligado **no servidor** (dono da física deles, ADR-0005); o `Humanoid` serve para andar.
  - **Saídas de fora:** se o personagem some (`CharacterRemoving`, falta `Humanoid` ou raiz), o servidor trata como morte do jogador (seção 5). `Workspace.FallenPartsDestroyHeight` fica abaixo do `killY` do ADR-0004, para o `MovementGuard` pegar a queda antes da engine apagar o personagem.
- **Vida máxima do jogador** vem da fórmula 1 do Combate (`baseHp + hpPerLevel × (level − 1)`), recalculada quando o nível muda; subir de nível enche a vida (Nível, regra 2).
- **Regeneração** (Combate, regra 13): no laço do `Heartbeat`, `Health` cura jogadores sem dano há `regenDelay`, numa só passada para todos.

### 2. Estados de combate (`CombatState`, servidor)
Para cada jogador: `state` (`Free`, `Attacking`, `Preparing`, `Dodging`, `Stunned`, `Menu`, `Dead`), `stunEndsAt`, `lastDamageTakenAt`, `lastDamageDealtAt`, e efeitos com fim: `iframesUntil` (da esquiva aceita, ADR-0001), `shieldUntil` + `shieldReduction`, `counterUntil`, `spawnProtectUntil`. Para inimigos: `Normal`, `Telegraphing`, `Stunned`, `Frozen`, `Slowed`, `Returning`, `Dead`, mais `frozenUntil`, `slowUntil`, `freezeImmuneUntil`, `storedDamage`.
- **"Em combate"** (HUD regra 6, Roleta regra 3) = `agora − max(lastDamageTakenAt, lastDamageDealtAt) < 5 s`, calculado por `CombatState:inCombat(player)`.
- **No cliente:** o servidor escreve no personagem os atributos `CombatState` e `StunEndsAt` (hora do servidor). O cliente dono aplica o efeito: atordoado anda a 30% (`Humanoid.WalkSpeed`), bloqueia M1/Q/E/R/esquiva até `StunEndsAt`.
- **Atordoado vale no servidor pelo estado, não pela velocidade:** o `RemoteGate` (regra de estado) recusa ataques e esquiva de quem está `Stunned` ou `Dead` com `Result("Denied")`. O `MovementGuard` continua usando o `walkSpeed` normal no limite: quem ignora o atordoamento só anda mais rápido no PvE, e isso não vale uma segunda regra de movimento.
- `isAlive` do ADR-0003 passa a ser `CombatState:isAlive(player)`.

### 3. Aplicar dano: uma função só
`Damage.apply(hit: DamageHit): DamageOutcome` é o único caminho para tirar vida. Ordem fixa:
1. Alvo morto, voltando ao acampamento (`Returning`) ou em proteção de nascimento (`spawnProtectUntil`, 1 s) → nada.
2. Alvo jogador: invencível pela esquiva (decidido antes pelo ADR-0001) → nada; contra-ataque ativo → anula este golpe, devolve o contra-golpe (Combate regra 12).
3. Crítico (só golpes de jogador): `isCrit = rng() < critChance` (seção 7).
4. Escudo: `amount × (1 − shieldReduction)` se `shieldUntil` ativo.
5. Congelado: soma em `storedDamage` e para aqui (Habilidades regra 9); aplica tudo de uma vez ao descongelar, com reação `pesado`.
6. Postura do chefe (Combate fórmula 3).
7. Tira a vida (`Health`), arredonda, nunca abaixo de 0.
8. Crédito: soma `amount` em `credit[target][attacker]` (seção 4).
9. Reação: atordoamento/empurrão (Combate regra 5; não acumula, vale o mais longo).
10. Vida 0 → morte (seção 5).
- Os números (dano, reação) vêm do Catálogo e dos dados de inimigo; o chamador só diz quem, em quem, com qual golpe e quando.
- `Fx` e `Result` saem **depois** do `Damage.apply`, com o resultado final (crítico, quantia, morte).

### 4. Crédito e evento de abate
- `CreditLedger` guarda, por inimigo vivo, o dano de cada jogador. Zera quando o inimigo renasce ou volta ao acampamento curado. Jogador que sai do servidor perde o crédito daquele inimigo (Combate, Edge Cases), mas o dano dele continua na postura.
- Ao morrer, `creditUserIds` = jogadores ainda no servidor com dano ≥ `creditThreshold` (10%) da vida máxima **no momento da morte**; `killerUserId` = autor do último golpe processado.
- **Sinal em memória** (módulo `Signal`, nosso, sem `BindableEvent`), criado no `Main.server` e passado por `new(deps)`:
  - `CombatEvents.Killed(KillInfo)` — Economia (recompensa), Missões (Derrotar, Coletar, Elite, Chefe), Treino (XP de maestria e Prova do Despertar), Chefes (renascer).
  - `CombatEvents.PerfectDodge(player)` e `CombatEvents.CounterHit(player)` — Missões (Técnica), Efeitos.
  - `CombatEvents.PlayerDied(player)` — Missões e HUD.
- Quem escuta **não** pode esperar (yield) dentro do sinal; se precisar gravar, chama `PlayerData` (síncrono, ADR-0002), que agenda a gravação.
- Anti-AFK (Combate, Edge Cases): XP de poder por abate só se `agora − lastDamageDealtAt ≤ 10 s`; quem confere é o Treino, com `CombatState`.

### 5. Morte, renascer e resgate do mar
- **Jogador:** vida 0 → `Dead`, `CombatEvents.PlayerDied`, HUD de morte; o laço agenda o renascer para `agora + respawnTime` (5 s) numa fila única (como a do ADR-0001). No renascer: `LoadCharacter` (numa tarefa própria com `pcall`, porque espera e falha se o jogador saiu; nunca dentro do laço) no ponto da área, vida cheia, recargas zeradas, `MovementGuard:reset`.
- **Inimigo:** vida 0 → `Dead`, `Killed`, some em 1 s; renasce pela fila do `EnemyScheduler` (ADR-0005) depois de `enemyRespawn`.
- **Mar (Área 1, regra 11):** o mar é uma **zona de resgate**, não água para nadar. O jogador tem o estado `Swimming` do `Humanoid` desligado; o servidor marca as áreas de mar com peças invisíveis com a tag `SeaZone` (fora do grupo `Map`, sem colisão). Quem fica 2 s dentro de uma `SeaZone` (conferido pelo laço do `MovementGuard`, que já tem a posição) volta ao ponto seguro da orla mais perto com `MovementGuard:reset`, sem dano. Cair do penhasco da Mansão cai no mar e vale o mesmo. Isso cumpre a regra "sem água funda" do ADR-0004.

### 6. Avisos de inimigo com ritmo (altera a seção 3 do ADR-0001)
O aviso deixa de ser "termina numa hora fixa" e passa a ter **progresso e ritmo**:
- Atributos do inimigo: `TelegraphShape`, `TelegraphCFrame`, `TelegraphSize`, `TelegraphProgress` (0–1 no instante `TelegraphAt`), `TelegraphRate` (progresso por segundo; 0 = pausado) e, **por último**, `TelegraphEndsAt` (hora do servidor em que chega a 1 no ritmo atual; `-1` se pausado, porque atributo pode não aceitar infinito).
- O cliente desenha `progress = TelegraphProgress + TelegraphRate × (GetServerTimeNow() − TelegraphAt)` e só relê ao mudar `TelegraphEndsAt` (continua sendo o último atributo escrito).
- **Congelado:** `rate = 0`; ao descongelar, `rate` volta ao normal a partir do progresso guardado. **Lento** (inimigo 40%, chefe 50%): `rate × (1 − slow)`. Cada mudança regrava os atributos e **reagenda** a decisão do golpe: a entrada da fila do ADR-0001 é cancelada e recriada para o novo `T = TelegraphEndsAt`. Uma decisão que já está na espera do defensor (`T` passou) não muda.
- O `T + grace` e a regra da esquiva do ADR-0001 continuam iguais; só o `T` passa a ser recalculado.

### 7. Sorteio, relógio do dia e avisos no chat
- **Sorteio:** um `Random.new()` do servidor, entregue como `rng: () -> number` (em `new(deps)`) para crítico, roleta, garantia, quedas de missão e Fragmento no mapa. Testes passam `function() return Random.new(semente):NextNumber() end` (um `Random` criado uma vez). Nenhum módulo chama `math.random`.
- **Relógio do dia:** `DayClock.dayKey(os.time())` = `floor((os.time() − 3 × 3600) / 86400)` (Brasília, UTC−3, sem horário de verão desde 2019; o deslocamento fica em dados). Limites diários (Mercador) guardam o `dayKey` da última compra; dia novo = zera. Quem está online na virada recebe o novo limite no próximo pedido.
- **Poções:** guardam `remainingSeconds`, que só desconta **enquanto o jogador está no jogo** (o laço desconta; o `PlayerData` grava o valor). Poção não acaba com o jogador fora.
- **Avisos no chat e na fila do HUD:** o servidor manda `Result("Announce", {text, priority, scope})` pelo canal `Result` do ADR-0003 (sem remote novo): `scope = "server"` vai para todos (Insano, Fragmento no mapa, chefe vai renascer), `scope = "near"` para quem está a até o raio do aviso (Lendário 40 studs, Despertar 60). O cliente põe na fila do HUD e no chat com `TextChannel:DisplaySystemMessage`, que só roda no cliente.

### 8. Itens de missão só para um jogador (Coletar)
- A queda é um registro do servidor (`QuestDrops`: dono, posição, validade 60 s), criado a partir do `Killed`. O servidor manda `Result("Drop", {id, position})` só para o dono; só o cliente dele desenha o item.
- Pegar = andar por cima: o cliente manda `Quest.Collect(id)` pelo `RemoteGate`; o servidor confere dono, validade e distância (até 6 studs, posição do servidor) e conta o progresso.

### Architecture Diagram

```
Combate / Habilidades / Inimigos / Chefe (handlers no servidor)
        │ DamageHit { attacker, target, ability, hitTime }
        ▼
┌──────────── Damage.apply (único caminho) ─────────────┐
│ morto/protegido → esquiva/contra → crítico (rng)      │
│ → escudo → congelado (guarda) → postura → Health      │
│ → CreditLedger → reação (CombatState) → morte?        │
└───────┬──────────────────────────┬────────────────────┘
        │ atributos Hp/MaxHp,      │ CombatEvents.Killed(KillInfo)
        │ CombatState, StunEndsAt  │ PerfectDodge / CounterHit / PlayerDied
        ▼                          ▼
   cliente (HUD, barras,     Economia · Missões · Treino · Chefes
   velocidade do atordoado)  (escutam sem esperar; mudam dados via PlayerData)

Aviso inimigo: Telegraph{Progress, At, Rate} → TelegraphEndsAt (último)
   Congelar/Lento → novo ritmo → reagenda a decisão (fila do ADR-0001)
```

### Key Interfaces

```lua
--!strict
export type EntityId = number  -- UserId do jogador ou id do inimigo

-- Servidor: Health
Health.new(deps: { config: CombatConfig, clock: () -> number, mirror: (EntityId, number, number) -> () }): Health
Health:register(id: EntityId, maxHp: number)
Health:get(id: EntityId): (number, number)            -- hp, maxHp
Health:setMax(id: EntityId, maxHp: number, refill: boolean)
Health:subtract(id: EntityId, amount: number): number  -- devolve hp restante; só o Damage chama
Health:heal(id: EntityId, amount: number)
Health:stepRegen(now: number, inCombat: (EntityId) -> boolean)

-- Servidor: CombatState
CombatState:get(id: EntityId): string
CombatState:isAlive(player: Player): boolean
CombatState:inCombat(id: EntityId): boolean
CombatState:applyStun(id: EntityId, seconds: number)   -- vale o mais longo
CombatState:setEffect(id: EntityId, effect: "iframes" | "shield" | "counter" | "spawnProtect" | "frozen" | "slow", untilTime: number, value: number?)

-- Servidor: Damage
export type DamageHit = { attacker: EntityId?, target: EntityId, abilityId: string?, baseAmount: number, reaction: "leve" | "pesado" | "nenhuma", hitTime: number, fromPlayer: boolean }
export type DamageOutcome = { applied: number, isCrit: boolean, blocked: ("dead" | "iframes" | "counter" | "protected" | "frozen")?, killed: boolean }
Damage.new(deps: { health: Health, state: CombatState, credit: CreditLedger, events: CombatEvents, rng: () -> number, config: CombatConfig }): Damage
Damage:apply(hit: DamageHit): DamageOutcome

-- Servidor: crédito e eventos
export type KillInfo = { targetId: EntityId, targetType: string, isBoss: boolean, position: Vector3, creditUserIds: { number }, killerUserId: number? }
CreditLedger:add(target: EntityId, attackerUserId: number, amount: number)
CreditLedger:creditList(target: EntityId, maxHp: number, threshold: number, present: (number) -> boolean): { number }
CreditLedger:reset(target: EntityId)
CombatEvents.Killed: Signal<KillInfo>
CombatEvents.PerfectDodge: Signal<Player>
CombatEvents.CounterHit: Signal<Player>
CombatEvents.PlayerDied: Signal<Player>

-- Servidor: ritmo do aviso (altera ADR-0001 §3)
Telegraph.start(enemy: EnemyHandle, spec: TelegraphSpec, now: number)
Telegraph.setRate(enemy: EnemyHandle, rateFactor: number, now: number)   -- 0 = pausa; reagenda a decisão
Telegraph.progressAt(state: TelegraphState, now: number): number         -- puro, usado no cliente e nos testes

-- Compartilhado
DayClock.dayKey(unixTime: number, offsetHours: number): number
```

`CombatConfig` (dados, `src/shared/Config/Combat`): `baseHp` 100, `hpPerLevel` 8, `regenDelay` 6 s, `regenRate` 0,04, `critChance` 0,05, `critMult` 1,5, `creditThreshold` 0,10, `respawnTime` 5 s, `spawnProtect` 1 s, `stunPlayerHeavy` 0,3 s, `stunWalkFactor` 0,30, `inCombatWindow` 5 s, `afkDamageWindow` 10 s, `seaRescueDelay` 2 s, `dayOffsetHours` −3, `dropLifetime` 60 s, `dropPickupRange` 6 studs. Os valores de jogo continuam definidos nos GDDs; aqui só onde moram.

### Implementation Guidelines
- Toda mudança de vida **must** passar por `Damage.apply` (dano) ou `Health:heal`/`setMax` (cura, nível); nenhum outro código **must ever** escrever `hp`, atributo `Hp` ou `Humanoid.Health`.
- O servidor **must never** ler `Humanoid.Health` para decidir algo; ele é só espelho.
- O personagem do jogador **must** ter regeneração padrão do Roblox desligada e `CharacterAutoLoads = false`; renascer **must** chamar `LoadCharacter` e `MovementGuard:reset`.
- Crédito **must** ser calculado no momento da morte, só com jogadores ainda no servidor.
- Economia, Missões e Treino **must** receber abates só pelo `CombatEvents.Killed`; **must never** detectar morte olhando a vida ou o `Humanoid.Died`.
- Quem escuta um sinal de `CombatEvents` **must never** esperar (yield) no callback.
- Atordoado e Morto **must** ser checados no servidor (estado do `RemoteGate`); o cliente só aplica a velocidade e bloqueia botões.
- Todo aviso de inimigo **must** usar `Telegraph.start/setRate`; mudar o ritmo **must** reagendar a decisão do golpe; `TelegraphEndsAt` **must** continuar sendo o último atributo escrito.
- Todo sorteio **must** usar o `rng` injetado; **must never** usar `math.random`.
- Datas e limites diários **must** usar `DayClock` com o deslocamento em dados.
- Avisos no chat **must** sair por `Result("Announce")`; o servidor **must never** tentar escrever no chat direto.
- `Health`, `CombatState`, `Damage`, `CreditLedger`, `Telegraph.progressAt` e `DayClock` **must** ser testáveis sem Roblox rodando (relógio, `rng` e espelho injetados).

## Alternatives Considered

### Alternative 1: Usar `Humanoid.Health` como a vida de verdade
- **Description**: o dano faz `humanoid:TakeDamage`; morte por `Humanoid.Died`.
- **Pros**: menos código; a barra padrão já funciona.
- **Cons**: o script padrão regenera vida por conta própria; o `Humanoid` do personagem é do cliente e mata localmente; escudo, congelado e crédito precisam de um caminho próprio de qualquer jeito; difícil testar fora do Roblox.
- **Rejection Reason**: a vida seria decidida em dois lugares.

### Alternative 2: Cada sistema avisa os outros direto (sem sinal)
- **Description**: o Combate chama `Economy.onKill`, `Quests.onKill`, `Training.onKill`.
- **Pros**: fácil de seguir no código.
- **Cons**: o Combate passa a depender de todo mundo; cada sistema novo (missões diárias, métricas) mexe no Combate.
- **Rejection Reason**: o sinal mantém o Combate sem saber quem escuta.

### Alternative 3: `BindableEvent` para os eventos
- **Description**: eventos do Roblox em vez de um `Signal` nosso.
- **Pros**: pronto na engine.
- **Cons**: copia tabelas (perde metatabelas), precisa de Roblox rodando nos testes.
- **Rejection Reason**: um `Signal` em Luau puro é pequeno e testável.

### Alternative 4: Pausar o aviso escondendo e recriando o aviso
- **Description**: ao congelar, apagar o aviso e criar outro do mesmo ponto ao voltar.
- **Pros**: não muda os atributos do ADR-0001.
- **Cons**: o cliente pisca; a esquiva perfeita perderia a referência; dois caminhos de código.
- **Rejection Reason**: ritmo no próprio aviso é mais simples e legível.

## Consequences

### Positive
- Uma só fonte de verdade para vida, estado e crédito; recompensa, missões e treino nunca discordam.
- Combate não conhece quem escuta o abate; sistemas novos só se inscrevem no sinal.
- Congelar e Lento funcionam sem quebrar a esquiva com ping.
- Sorteios e datas testáveis com semente e relógio falsos.

### Negative
- Mais módulos para escrever (`Health`, `CombatState`, `Damage`, `CreditLedger`, `Signal`, `DayClock`, `Telegraph`).
- O `Humanoid` precisa de ajustes no personagem (script `Health` vazio, estados desligados), que alguém pode esquecer.
- Atordoado não é conferido no movimento: um trapaceiro anda normal enquanto atordoado (só PvE).

## Risks
- **O `Humanoid` do cliente mostrar morte ou vida diferente.** Mitigação: estado `Dead` desligado, vida espelhada só pelo servidor; teste no Studio (Verification 1–2).
- **Sinal com callback que espera trava o abate.** Mitigação: regra "must never yield"; o `Signal` em modo Studio avisa no Output se um callback demorar mais que um quadro.
- **Muitos reagendamentos com Congelar em grupo.** Mitigação: `freezeImmunity` de 4 s (GDD) e fila única; custo entra na fatia de Combate (ADR-0005).
- **Mar de Terrain com buraco nas `SeaZone`.** O ADR-0004 conta água como chão; onde faltar `SeaZone`, alguém fica boiando. Mitigação: o mar inteiro coberto por `SeaZone` (conferido no Studio) e `Swimming` desligado.
- **Espelhar vida 0 ainda tocar morte padrão.** Mitigação: espelho nunca abaixo de 1 até o renascer; testar no Studio.
- **Horário de verão voltar no Brasil.** Mitigação: deslocamento em dados (`dayOffsetHours`).

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| combate.md | Regras 13–15: vida, regeneração, morte do jogador e do inimigo (TR-combat-004) | `Health`, regeneração no laço, seção 5 |
| combate.md | Regra 16 e Edge Cases: crédito de 10%, jogador que sai perde crédito (TR-combat-005) | `CreditLedger`, `KillInfo` |
| combate.md | Fórmula 5: crítico no servidor com gerador injetável (TR-combat-006) | `rng` injetado (seção 7) |
| combate.md | Fórmula 1: vida máxima por nível | `Health:setMax` ao mudar o nível |
| personagem-e-controles.md | Estados Atordoado, Morto, Menu; renascer em 5 s (TR-char-003) | `CombatState`, atributos, `RemoteGate` recusa |
| habilidades-qer.md | Regra 9: Congelado pausa o aviso; Lento desacelera; dano guardado (TR-abil-003) | Seção 6 e passo 5 do `Damage.apply` |
| habilidades-qer.md | Escudo Giratório reduz 50% (TR-abil-004) | Passo 4 do `Damage.apply` |
| chefes.md | Regra 3: postura; regra 9: chefe fica 50% lento | Passo 6; `Telegraph.setRate` |
| inimigos-e-ia.md | Regra 6: volta curado ao acampamento; regra 10: 1 s invencível ao nascer | `Returning`, `spawnProtect`, `CreditLedger:reset` |
| economia.md | Recompensa por abate com crédito; limite diário à meia-noite de Brasília; poções de 15 min (TR-econ-001) | `Killed`; `DayClock`; `remainingSeconds` |
| missoes-e-npc.md | Contagem de Derrotar/Técnica/Elite/Chefe; Coletar só para o jogador (TR-quest-002) | `Killed`, `PerfectDodge`, `CounterHit`; seção 8 |
| treino-e-despertar.md | XP de maestria por abate com dano nos últimos 10 s; Prova do Despertar | `Killed` + `CombatState.lastDamageDealtAt` |
| roleta-de-fragmentos.md | Regra 16: aviso de Insano ao servidor, Lendário perto (TR-roll-004); sorteio no servidor (TR-roll-001) | `Result("Announce")`; `rng` |
| hud-e-interface.md | Regra 6: "em combate" = dano nos últimos 5 s; regra 12: avisos no chat | `CombatState:inCombat`; `Announce` |
| area-1-e-mundo.md | Regra 11: quem cai no mar volta à orla em 2 s (TR-world-003) | `SeaZone` + `MovementGuard:reset` |

## Performance Implications
- **CPU**: `Damage.apply` é algumas contas e buscas em tabela por acerto (~10/s por jogador); regeneração e resgate do mar entram nos laços que já existem. Tudo dentro da fatia de Combate (1,5 ms) e do `MovementGuard` (0,5 ms) do ADR-0005.
- **Memory**: crédito por inimigo vivo (poucos jogadores × 73 inimigos); desprezível.
- **Load Time**: nenhum.
- **Network**: atributos `Hp`/`MaxHp` só quando mudam; 2 atributos a mais por aviso; `Announce` raro.

## Migration Plan
Nada a migrar no jogo: ainda não há código em `src/`. No ADR-0001, a seção 3 passa a ser lida junto com a seção 6 deste ADR (nota em Related do ADR-0001). No GDD da Área 1, a regra 11 ganha a explicação do `SeaZone`.

## Validation Criteria
- **Testes unitários:** ordem do `Damage.apply` (esquiva anula; escudo reduz 50%; congelado guarda e aplica tudo ao voltar; crítico com `Random.new(1)` dá o mesmo resultado sempre); crédito 9%/91% só dá ao segundo; jogador que saiu não recebe; atordoamento não acumula; `Telegraph.progressAt` pausa e continua de 40%; `DayClock` vira o dia às 03:00 UTC.
- **Studio:** morrer e renascer em 5 s com vida cheia; vida na tela igual à do servidor; atordoado anda a 30% e não ataca; cair no mar volta à orla em 2 s; Congelar um Capanga no meio do aviso pausa o vermelho e ele continua do mesmo ponto.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md) — seção 3 alterada pela seção 6 deste ADR (ritmo do aviso).
- [ADR-0003](adr-0003-remotes-e-validacao.md) — `Result("Announce")`, `Result("Drop")`, `Quest.Collect`; `isAlive` vem de `CombatState`.
- [ADR-0004](adr-0004-autoridade-do-movimento.md) — `MovementGuard:reset` no renascer e no resgate do mar.
- [ADR-0005](adr-0005-orcamento-do-servidor.md), [ADR-0006](adr-0006-organizacao-do-codigo-e-testes.md).
- [Revisão de arquitetura 2026-12-08](architecture-review-2026-12-08.md) — origem das lacunas.
