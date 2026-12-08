# ADR-0003: Remotes e validação de pedidos no servidor

## Status
Accepted

> Aceito por Renan em 2026-12-08. O teste com Network Simulator a 200 ms fica para quando o código existir (ver Validation Criteria).

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
No Roblox, um trapaceiro pode disparar qualquer remote, com qualquer valor e quantas vezes quiser, então todo pedido do cliente precisa passar pelas mesmas checagens antes de mexer em combate, roleta ou progresso. Decidido: `RemoteEvent` e `UnreliableRemoteEvent` comuns do Roblox (sem biblioteca de rede), **um remote por ação**, criados pelo servidor a partir de um esquema compartilhado, e um módulo `RemoteGate` no servidor que passa todo pedido pela fila fixa **frequência → formato → estado → regra do jogo** antes de chamar o código do sistema, com suspeita e kick centralizados.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Networking |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — `UnreliableRemoteEvent` (2023/2024) e o limite de ~500 pedidos/s por cliente são recentes; "Server Authority" (2026) não é usado aqui (fica para o ADR-0004) |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, [UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent) (pacote > 1000 bytes é descartado; sem ordem; ~500 `FireServer`/s por cliente, contado à parte para cada tipo de remote; o `RemoteEvent` confiável não tem limite por segundo documentado, só fila e banda), [Táticas de segurança](https://create.roblox.com/docs/scripting/security/security-tactics), [Blink](https://devforum.roblox.com/t/blink-an-idl-compiler-written-in-luau-for-roblox-buffer-networking-0185/2959671), [Zap](https://github.com/red-blox/zap), [ByteNet](https://devforum.roblox.com/t/bytenet-advanced-networking-library-w-buffer-serialization-strict-luau-absurd-optimization-and-rbxts-support-043/2733365) |
| **Post-Cutoff APIs Used** | Nenhuma. Usa `RemoteEvent`, `UnreliableRemoteEvent`, `workspace:GetServerTimeNow()`, `Player:Kick()` |
| **Verification Required** | (1) Um `Fx` típico fica abaixo de 1000 bytes (o Output do Studio avisa quando passa); (2) com o Network Simulator do Studio em 200 ms, nenhum golpe legítimo gera suspeita (critério do GDD) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 (Accepted: assinaturas de combate, `Ping`, avisos por atributo, relógio `GetServerTimeNow`), ADR-0002 (Accepted: estado do jogador e funções de mudança do `PlayerData`) |
| **Enables** | ADR-0004 (quem manda no movimento: usa a suspeita e o log daqui para a checagem de velocidade) |
| **Blocks** | Épicos que recebem pedido do cliente: Combate, Habilidades Q/E/R, Roleta de Fragmentos, Missões e NPC, Nível e espaços (Loadout), Economia (Mercador, poções), HUD (State/Result). Não começam antes deste ADR ser Accepted |
| **Ordering Note** | A checagem de movimento (GDD Rede, regra 14 e fórmula 3) fica no ADR-0004; aqui só a interface de suspeita que ela vai usar |

## Context

### Problem Statement
O GDD [rede-e-validacao.md](../../design/gdd/rede-e-validacao.md) define o que o servidor confere em cada pedido (frequência, formato, estado, regra) e quais canais existem, mas deixou em aberto "biblioteca pronta de rede ou código próprio" e como as checagens viram código. Sem um caminho único, cada sistema escreveria a própria validação, e basta um esquecer de checar NaN ou frequência para abrir uma trapaça. Esta decisão vem antes dos épicos porque todos eles recebem pedidos.

### Constraints
- Primeiro jogo do Renan, testes no Studio do Windows via Rojo. Nada de ferramenta extra que gere código antes de rodar.
- Tráfego pequeno do cliente para o servidor: intenções de poucos bytes (M1 ~3,3/s no máximo).
- `UnreliableRemoteEvent`: descarta pacote acima de 1000 bytes e não garante ordem.
- O Roblox documenta um corte de ~500 `FireServer`/s por cliente (na página do `UnreliableRemoteEvent`); para o `RemoteEvent` confiável não há número por segundo, só fila e banda. Nossos limites precisam ser bem menores de qualquer jeito.
- Regras de código: valores em dados, injeção de dependência, testável sem Roblox.

### Requirements
- O cliente só manda intenções; nunca resultado (GDD, Overview e regra 10).
- Todo pedido passa pelas regras 5–9 na ordem, sem exceção, inclusive pedidos que só mexem em interface.
- Erro honesto não pune; trapaça acumula suspeita e leva kick (regras 15–16, fórmula 4).
- Nenhum `RemoteFunction` (regra 3).
- A animação sai no mesmo frame do botão (Game Feel); o número de dano espera o servidor.

## Decision

### 1. Remotes comuns, um por ação
- Sem biblioteca de rede. Usamos `RemoteEvent` (confiável) e `UnreliableRemoteEvent` (só `Fx`).
- **Um remote por ação**, agrupados por pasta de área: `ReplicatedStorage/Remotes/Combat/M1`, `Remotes/Combat/Ability`, `Remotes/Roll/Roll`, `Remotes/Quest/Accept`... Os nomes no código continuam `Combat.M1`, `Quest.Accept` como no GDD e no ADR-0001. Um remote por ação dá a cada ação seu próprio limitador e esquema, sem um texto "nome da ação" para validar.
- **O servidor cria os remotes** ao iniciar, lendo o esquema compartilhado `NetSchema` (`ReplicatedStorage/Shared/NetSchema`). Não há remotes soltos em arquivos do Rojo: o esquema é a única lista.
- O cliente pega o remote com `NetClient.get("Combat.M1")`, que espera o remote existir (`WaitForChild` sem limite curto, com aviso no log se demorar) e dá erro claro se o nome não existe no esquema. `ReplicatedStorage` não é afetado pelo streaming, então só a primeira replicação pode atrasar.

### 2. O esquema (`NetSchema`)
Cada ação declara, em dados:

```lua
["Combat.M1"] = {
    args = { V.unitVector, V.position, V.serverTime },   -- aimDir, origin, pressTime
    rate = { bucketSize = 4, refillRate = 5 },
    whenDead = false,      -- Morto: só ações de interface têm true
    readOnlyOk = true,     -- jogador em Somente leitura (ADR-0002) pode lutar
},
["Roll.Roll"] = {
    args = { V.idIn("fragmentTypes") },
    rate = { bucketSize = 2, refillRate = 1 },
    whenDead = true,
    readOnlyOk = false,
},
["Net.Ping"] = {           -- eco do Ping do ADR-0001 (cliente → servidor)
    args = { V.serverTime },
    rate = { bucketSize = 2, refillRate = 1 },
    whenDead = true,
    readOnlyOk = true,
    whenLoading = true,    -- único pedido aceito enquanto os dados carregam
},
```

O handler do `Net.Ping` só aceita o **último** `serverTime` que o servidor mandou para aquele jogador; eco velho ou inventado é descartado, para ninguém fabricar medidas de atraso.

Validadores prontos (`V`, Luau puro, testáveis):

| Validador | Aceita |
|---|---|
| `V.unitVector` | `typeof(v) == "Vector3"`, cada eixo sem NaN (`x ~= x`) nem infinito, tamanho 0,9–1,1; devolve normalizado |
| `V.position` | `Vector3` finito, cada eixo dentro de ±`worldBound` (100.000) |
| `V.serverTime` | número finito; a janela de tempo do ADR-0001 (`LagComp.acceptedTime`) vem depois, na regra do jogo |
| `V.enum({...})` | string dentro da lista (ex.: `"Q" \| "E" \| "R"`) |
| `V.idIn(tabela)` | string de até 64 caracteres que existe na tabela de ids do Catálogo indicada |
| `V.uid` | string de até 40 caracteres, só `[%w_-]` |
| `V.int(min, max)` | número finito, sem NaN, `math.floor(x) == x`, dentro da faixa |

- Número de argumentos: **faltando** = formato inválido; **sobrando** = ignorado sem suspeita (o critério do GDD sobre "dano no argumento").
- Nenhum validador aceita `table`, `Instance`, `buffer` ou `function`. Se um dia uma ação precisar, o validador novo entra aqui com ADR revisado.

### 3. A fila de checagem (`RemoteGate`, servidor)
Para cada pedido, `RemoteGate` faz, nesta ordem, e para no primeiro que falhar:

1. **Frequência** — balde de fichas por jogador e por ação (GDD fórmula 1). Sem ficha: descarta em silêncio. Mais de 3× o `refillRate` em 1 s: +2 suspeita (fórmula 4).
2. **Formato** — validadores do esquema. Falha: descarta, +1 suspeita, log com o motivo.
3. **Estado** — `PlayerData:getState(player)` é `Loaded` (ou `ReadOnly` se `readOnlyOk`, ou `Loading` se `whenLoading`); personagem vivo (ou `whenDead`). Falha: descarta **sem** suspeita.
4. **Regra do jogo** — chama o handler do sistema com os argumentos já limpos. O handler confere o resto (cooldown, alcance, Fragmento disponível, `LagComp.acceptedTime`) e executa. Distância absurda (> 5× o alcance) ou `pressTime` fora da janela do ADR-0001 (formato que só o handler consegue ver) o handler reporta com `Suspicion.add`.

- Cada handler roda protegido (`xpcall` com `debug.traceback`); um erro vai para o log com a linha onde aconteceu e não derruba o servidor nem os outros pedidos. Handlers podem esperar (yield).
- O `RemoteGate` conecta `OnServerEvent` assim que cria cada remote; pedido de ação ainda sem handler é descartado (não acumula na fila da engine).
- Argumentos contados com `select("#", ...)`: um `Instance` que só existe no cliente chega como `nil` no meio da lista e conta como formato inválido.
- Baldes e suspeita de um jogador são apagados no `PlayerRemoving`.
- Handlers **não** recebem o remote nem os argumentos crus; só `(player, ...args validados)`.
- **Recargas** usam `workspace:GetServerTimeNow()` no servidor (mesmo relógio do ADR-0001), não `os.clock`, para o servidor poder mandar `cooldownEndsAt` direto ao cliente.

### 4. Respostas do servidor para o cliente
| Canal | Tipo | Quando | Conteúdo |
|---|---|---|---|
| `State` | `RemoteEvent` | Quando `PlayerData.Changed` dispara; no máximo 1 envio por jogador a cada 0,1 s (junta mudanças) | Só as seções que mudaram (`powers`, `fragments`, `currency`, `level`, `mastery`, `quests`, `potions`, `settings`); a primeira vez, tudo |
| `Result` | `RemoteEvent` | Resultado de uma ação | `(kind, payload)`: `"Roll"`, `"Quest"`, `"Awaken"`, `"Message"`, `"Denied"` |
| `Fx` | `UnreliableRemoteEvent` | Efeitos de golpe | Pacote compacto (id do efeito, posição, direção, poder), **< 1000 bytes**, só para jogadores a até `fxRadius` (150 studs) |
| `Ping` | `RemoteEvent` | A cada 2 s (ADR-0001) | `serverTime`; o cliente devolve no mesmo remote |
| Atributos do inimigo | Atributos | Avisos (ADR-0001) | `Telegraph*` |

- **Negado por estado** (regra 3 da fila ou cooldown/alcance no handler): o servidor manda `Result("Denied", {action, reason, cooldownEndsAt?})` para o cliente desfazer a previsão (GDD Edge Cases). Negado por frequência ou formato: **nenhuma** resposta (não ensina o trapaceiro).
- Pedidos de roleta, missão etc. não esperam resposta direta: o resultado chega por `Result` (sem `RemoteFunction`).

### 5. Suspeita, kick e log
- `Suspicion.add(player, points, reason)` com queda no tempo (fórmula 4). Ao passar `suspicionKickThreshold` (20): `Kick("Conexão instável detectada")` e log com os motivos recentes.
- Acima da metade do limite, o jogador fica **Sob suspeita**: `RemoteGate` registra todos os pedidos dele no log em detalhe.
- No Studio, passar do limite só escreve no log (não expulsa), para não atrapalhar testes.
- `Log` no MVP: `warn` no Output + memória com os últimos 200 eventos por servidor. Painel e envio para fora ficam para o Alpha (Métricas). Sem banimento automático.

### Architecture Diagram

```
CLIENTE                                       SERVIDOR
NetClient.get("Combat.M1"):FireServer(...) ─▶ Remotes/Combat/M1 (criado do NetSchema)
                                               │
                                               ▼ RemoteGate
                                               1 Frequência (balde por jogador/ação) ─ sem ficha → descarta
                                               2 Formato (validadores V)            ─ falha → descarta +1 suspeita
                                               3 Estado (PlayerData:getState, vivo)  ─ falha → Result("Denied")
                                               4 Handler do sistema (pcall)
                                                 ├ regra: cooldown, alcance, LagComp
                                                 └ executa: PlayerData:applyX / dano
State  ◀──────── seções mudadas (≤ 10/s) ─────── PlayerData.Changed
Result ◀──────── resultado / Denied ─────────── handler
Fx     ◀──────── efeito (não confiável) ───────── handler (jogadores a ≤ 150 studs)
                                               Suspicion ── kick + Log
```

### Key Interfaces

```lua
--!strict
-- Compartilhado: ReplicatedStorage/Shared/NetSchema
export type ActionSpec = {
    args: { Validator },
    rate: { bucketSize: number, refillRate: number },
    whenDead: boolean,
    readOnlyOk: boolean,
    whenLoading: boolean?,  -- padrão false
}
export type Validator = (value: unknown) -> (boolean, any)  -- (ok, valor limpo)
NetSchema.actions: { [string]: ActionSpec }
NetSchema.serverToClient: { State: "reliable", Result: "reliable", Fx: "unreliable", Ping: "reliable" }  -- Ping usa o mesmo remote do eco Net.Ping

-- Servidor: RemoteGate
RemoteGate.new(deps: {
    schema: typeof(NetSchema),
    playerData: PlayerDataReader,       -- getState(player)
    isAlive: (Player) -> boolean,
    suspicion: Suspicion,
    clock: () -> number,                -- GetServerTimeNow em jogo; falso nos testes
    log: Log,
}): RemoteGate
RemoteGate:handle(action: string, handler: (player: Player, ...any) -> ())
RemoteGate:process(player: Player, action: string, args: {any}): ProcessOutcome  -- núcleo puro, usado pelos testes
RemoteGate:sendResult(player: Player, kind: string, payload: {[string]: any})
RemoteGate:sendFx(origin: Vector3, fx: FxPacket)
export type ProcessOutcome = "ok" | "rate" | "format" | "state" | "error"

-- Servidor: Suspicion
Suspicion.new(cfg: SuspicionConfig, clock: () -> number, kick: (Player, string) -> ()): Suspicion
Suspicion:add(player: Player, points: number, reason: string)
Suspicion:get(player: Player): number

-- Cliente: NetClient
NetClient.get(action: string): RemoteEvent
NetClient.on(channel: "State" | "Result" | "Fx", fn: (...any) -> ())
```

A tabela de ações do MVP é a da regra 1 do GDD (Combat, Net, Roll, Quest, Loadout, Npc), com os limites da fórmula 1. A configuração (`NetConfig`: `worldBound`, `fxRadius`, `stateMinInterval`, suspeita) fica em dados.

### Implementation Guidelines
- Todo remote **must** estar no `NetSchema`; nenhum script **must ever** criar `RemoteEvent` fora do `RemoteGate`.
- Todo pedido do cliente **must** passar por `RemoteGate` (frequência → formato → estado → handler); nenhum sistema **must ever** conectar `OnServerEvent` direto.
- Handlers **must never** confiar em dano, alvo, resultado, preço ou posição final vindos do cliente; só em intenções validadas.
- Validadores **must** rejeitar NaN, infinito, `table`, `Instance`, `buffer` e strings longas; argumento faltando é inválido; sobrando é ignorado.
- O projeto **must never** usar `RemoteFunction` (nem `InvokeServer` nem `InvokeClient`).
- `State`, `Result` e `Fx` **must** levar só tabelas sem buracos, sem chaves misturadas e sem `Instance` (chegariam alteradas ou `nil`).
- `Fx` **must** ser só visual e **must** ficar abaixo de 1000 bytes; dano, progresso e avisos de inimigo **must never** ir por `Fx`.
- Negado por estado **must** responder `Result("Denied")`; negado por frequência ou formato **must never** responder.
- Recargas no servidor **must** usar `workspace:GetServerTimeNow()`.
- Limites, faixas e pontos de suspeita **must** estar em dados (`NetSchema`, `NetConfig`), nunca espalhados no código.
- `RemoteGate`, validadores, balde de fichas e `Suspicion` **must** receber relógio e dependências por injeção, para teste de unidade.
- Lógica e dados do servidor **must** ficar em `ServerScriptService`/`ServerStorage`; `ReplicatedStorage` só tem o esquema, os remotes, código do cliente e configuração compartilhada que não é segredo (ex.: `LagComp` do ADR-0001, limites do `NetSchema`).

## Alternatives Considered

### Alternative 1: Compilador de rede com arquivo de descrição (Blink, Zap)
- **Description**: descrever as mensagens num arquivo próprio e gerar código Luau com serialização em `buffer` e checagem de tipos.
- **Pros**: menos bytes na rede; validação de tipo gerada; muito usado em jogos grandes.
- **Cons**: mais uma ferramenta para instalar e rodar antes de cada teste; o código gerado é mais difícil de ler para quem está aprendendo; ganho de banda irrelevante para intenções de poucos bytes; ainda precisaríamos de frequência, estado e suspeita.
- **Rejection Reason**: custo de ferramenta maior que o ganho agora. Rever se `Fx` ou `State` virarem gargalo de banda (Vertical Slice).

### Alternative 2: Biblioteca de rede em tempo de execução (ByteNet, Packet, Warp)
- **Description**: módulo pronto com pacotes tipados e serialização.
- **Pros**: sem passo de geração; tipos declarados.
- **Cons**: código de terceiros que muda de versão com frequência; não traz a fila de estado e suspeita que o GDD pede; mais uma API para aprender.
- **Rejection Reason**: o que falta (validação de regra, suspeita) teria de ser escrito de qualquer jeito.

### Alternative 3: Um remote por área com o nome da ação no primeiro argumento (como o GDD escreveu)
- **Description**: `Remotes/Combat` recebe `("M1", ...)`.
- **Pros**: menos objetos.
- **Cons**: mais um texto vindo do cliente para validar; limitador e esquema dependem de um despacho manual; os limites do Roblox não ajudam a separar uma ação da outra.
- **Rejection Reason**: um remote por ação é mais simples de validar e de testar. Os nomes `Combat.M1` continuam iguais.

### Alternative 4: `RemoteFunction` para pedidos com resposta (roleta)
- **Description**: `Roll:InvokeServer()` devolvendo o resultado.
- **Pros**: código do cliente mais direto.
- **Cons**: o GDD proíbe; mistura dois estilos; um erro no servidor deixa o cliente esperando.
- **Rejection Reason**: `Result` cobre o caso sem esse risco.

## Consequences

### Positive
- Uma porta só para todo pedido: esquecer a checagem de NaN ou de frequência num sistema novo deixa de ser possível.
- Cada sistema escreve só a regra do jogo; formato, frequência e estado já chegam resolvidos.
- Tudo testável sem Roblox: `RemoteGate:process` com relógio falso cobre os critérios do GDD.
- Sem ferramenta nova no fluxo do Renan.

### Negative
- Mais bytes por pedido do que com `buffer` (irrelevante no tráfego atual).
- Escrevemos e mantemos `RemoteGate`, validadores e `Suspicion` (~300 linhas estimadas).
- Um remote por ação: ~20 remotes no MVP.

## Risks
- **Um sistema conectar `OnServerEvent` direto e pular a fila.** Mitigação: só o `RemoteGate` cria remotes; revisão de código procura `OnServerEvent` fora de `RemoteGate`.
- **Limite de frequência apertado demais com ping oscilando** (jogador honesto perde golpes). Mitigação: valores em dados com folga de 50% (fórmula 1); teste com Network Simulator em 200 ms.
- **`Fx` passar de 1000 bytes** e sumir. Mitigação: pacote com ids e números, sem textos; o Output do Studio avisa; teste de tamanho no Vertical Slice.
- **`State` grande demais** ao mandar tudo na entrada (~30 KB no pior caso). Mitigação: só a primeira vez; depois só seções mudadas, no máximo 10 por segundo.
- **O esquema mostra os limites ao trapaceiro** (está em `ReplicatedStorage`). Aceito: saber o limite não ajuda a passar dele.
- **Nome `Net`**: a área `Net` do GDD (`Net.Ping`) e o módulo do servidor eram o mesmo nome; o módulo se chama `RemoteGate` para não confundir.
- **Kick de jogador honesto.** Mitigação: estado e alcance leve não somam suspeita; mensagem neutra; nenhum banimento automático.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| rede-e-validacao.md | Regra 1: canais do cliente por área | Um remote por ação em pastas por área (`Combat.M1`...) |
| rede-e-validacao.md | Regra 2: `State`, `Result`, `Fx` não confiável | Seção 4 |
| rede-e-validacao.md | Regra 3: nenhum `RemoteFunction` | Proibido nas Implementation Guidelines |
| rede-e-validacao.md | Regra 4: lógica e dados no servidor | `ServerScriptService`/`ServerStorage`; `ReplicatedStorage` só esquema e remotes |
| rede-e-validacao.md | Regras 5–9: frequência → formato → estado → regra → execução | Fila do `RemoteGate` (seção 3) |
| rede-e-validacao.md | Regras 10–13: acerto no servidor, previsão no cliente | Handlers de combate seguem o ADR-0001; `Result("Denied")` desfaz a previsão |
| rede-e-validacao.md | Regras 15–16, fórmula 4: suspeita, kick, erro honesto não pune | `Suspicion` (seção 5) |
| rede-e-validacao.md | Fórmula 1: balde de fichas por ação | `rate` no esquema |
| rede-e-validacao.md | Fórmula 2: cooldown no relógio do servidor | `GetServerTimeNow` no servidor |
| rede-e-validacao.md | Edge Cases: NaN, pedido antes de carregar, morto, golpe negado, compra | Validadores, estado, `whenDead`, `Denied`; compra só por `ProcessReceipt` (ADR-0002) |
| dados-do-jogador.md | Regra 2: só o servidor muda dados | Handlers chamam `PlayerData`; cliente recebe `State` |

## Performance Implications
- **CPU**: por pedido, algumas comparações e uma busca em tabela; desprezível perto do teste de acerto.
- **Memory**: um balde por jogador por ação (~20 × poucos bytes); log de 200 eventos.
- **Load Time**: criar ~25 remotes ao iniciar o servidor; desprezível.
- **Network**: cliente → servidor bem abaixo de 1 KB/s por jogador; `State` ≤ 10/s só quando algo muda; `Fx` limitado por distância.

## Migration Plan
O protótipo `prototypes/luta-roleta-concept` usa remotes próprios; ele é descartável e não é migrado. O código novo em `src/` nasce com `RemoteGate`.

## Validation Criteria
- **Testes unitários** (`RemoteGate:process` com relógio falso), os critérios automáticos do GDD: 100 M1 em 1 s → no máximo 9 passam; `slot = "X"` → descarte e +1; `aimDir` com NaN ou tamanho 50 → descarte; cooldown 4 s aceito em 13,95 s e negado em 13,90 s sem suspeita; suspeita 19 + 3 → kick com a mensagem; 12 pontos caem a 0 em 120 s; pedido antes de `Loaded` → descarte sem suspeita; argumento extra ignorado.
- **Studio (curto):** Network Simulator em 200 ms, 2 min de M1 e habilidades → nenhuma suspeita no Output e a animação sai na hora.
- **Integração (Vertical Slice):** 2 jogadores pegam o mesmo Fragmento → só um recebe.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md) — assinaturas de combate, `Ping`, avisos por atributo, relógio comum.
- [ADR-0002](adr-0002-salvamento-do-jogador.md) — estado do jogador e funções de mudança.
- ADR-0004 (a escrever) — movimento e checagem de velocidade.
- [design/gdd/rede-e-validacao.md](../../design/gdd/rede-e-validacao.md) — atualizado junto com este ADR.
