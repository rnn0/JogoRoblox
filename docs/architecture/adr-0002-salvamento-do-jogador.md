# ADR-0002: Salvamento dos dados do jogador

## Status
Accepted

> Aceito por Renan em 2026-12-08. O teste de salvamento no Studio e o de troca de servidor no jogo publicado ficam para quando o código existir (ver Validation Criteria).

## Date
2026-12-08

## Last Verified
2026-12-08

## Decision Makers
Renan (decisão), Claude (rascunho), roblox-specialist (validação de engine)

## Summary
O jogo precisa guardar poderes, Fragmentos, moeda e progresso sem nunca perder nem duplicar nada, inclusive quando o jogador troca de servidor ou o servidor cai. Decidido: usar a biblioteca **ProfileStore** (MadStudio, Apache-2.0, versão 1.0.3, copiada para o repositório) para a trava de sessão, o salvamento automático e o salvamento ao sair ou fechar, embrulhada num módulo nosso, `PlayerData`, que é o único lugar que muda os dados e cuida do formato, das migrações, da validação e das gravações importantes.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Roblox (live, 2026-12-08) |
| **Domain** | Core (persistência / DataStore) |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — limites do DataStore mudaram (o antigo intervalo de 6 s por chave saiu; hoje o limite por chave é por volume) e ProfileStore substituiu o ProfileService em 2024 |
| **References Consulted** | `docs/engine-reference/roblox/VERSION.md`, `docs/engine-reference/roblox/current-best-practices.md`, [Data stores: códigos de erro e limites](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [Boas práticas de data stores](https://create.roblox.com/docs/cloud-services/data-stores/best-practices), [ProfileStore: API](https://madstudioroblox.github.io/ProfileStore/api/), [ProfileStore: uso do DataStore](https://madstudioroblox.github.io/ProfileStore/datause), [ProfileStore no GitHub](https://github.com/MadStudioRoblox/ProfileStore) (código lido: `ProfileStore.luau`, `wally.toml` versão 1.0.3) |
| **Post-Cutoff APIs Used** | Nenhuma API nova da engine. ProfileStore usa internamente `DataStoreOptions:SetExperimentalFeatures({v2 = true})` e `MessagingService` |
| **Verification Required** | (1) No Studio com acesso às APIs ligado, o jogo grava em `PlayerData_dev` e nunca em `PlayerData`; (2) com o acesso desligado, ProfileStore cai no modo em memória e o Output mostra o aviso; (3) num servidor publicado, sair e entrar logo em outro servidor carrega os dados em menos de ~15 s, sem duplicar |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None (não depende do ADR-0001, que trata só de combate) |
| **Enables** | ADR-0003 (remotes e validação: usa o estado "Carregado" e as funções de mudança daqui); a futura decisão de Loja/`ProcessReceipt` (Vertical Slice) |
| **Blocks** | Épicos que guardam progresso: Dados do jogador, Roleta de Fragmentos, Economia, Nível e espaços, Treino e Despertar, Missões e NPC. Não começam antes deste ADR ser Accepted |
| **Ordering Note** | Salvamento está na lista de cortes do gate: se atrasar 2+ semanas, cortar Mercador + poções, Fragmentos no mapa, histórias extras de NPC e Liberar, nessa ordem. A pasta exata do código (`src/...`) fica para o ADR-0006; aqui só se exige que fique no lado do servidor |

## Context

### Problem Statement
Perder um Insano faz o jogador largar o jogo, e duplicar poderes quebra a economia. As duas coisas acontecem no Roblox quando dois servidores mexem no mesmo jogador ao mesmo tempo (ele sai de um e entra em outro antes do primeiro gravar), quando o servidor fecha sem gravar, ou quando um carregamento falha e o jogo segue com dados vazios, que depois sobrescrevem o save real. O GDD [dados-do-jogador.md](../../design/gdd/dados-do-jogador.md) definiu as regras e deixou em aberto "biblioteca pronta (ProfileStore) ou código próprio". Todos os sistemas de progresso dependem desta escolha, então ela vem antes do código.

### Constraints
- Primeiro jogo do Renan, ~6 meses, testes no Studio do Windows via Rojo. Trava de sessão é o tipo de código fácil de errar e difícil de testar sozinho.
- Sem servidor externo nem chaves pagas: só serviços do Roblox (DataStore, MessagingService).
- Limites atuais do DataStore: 4 MB por chave; por chave, 4 MB/min de escrita; por servidor, `60 + 40 × jogadores` pedidos de escrita por minuto (`UpdateAsync` gasta leitura e escrita).
- Luau não compila no ambiente de nuvem: o primeiro teste real é sempre no Studio.

### Requirements
- Nunca perder nem duplicar um poder, inclusive ao trocar de servidor (GDD, Overview e regras 4–6).
- Salvar a cada 3 min, logo depois de rolar, despertar, comprar ou concluir missão, ao sair e ao fechar o servidor (regra 7).
- Falha ao carregar nunca deixa jogar com dados vazios (regra 8).
- Studio usa outro armazenamento; sem acesso às APIs, nada é gravado (regra 1 e Edge Cases).
- Migração de formato e modo somente leitura para formato mais novo (regra 10).
- Lógica testável sem DataStore de verdade (padrão de código: injeção de dependência).

## Decision

**ProfileStore para a parte perigosa, `PlayerData` (nosso) para as regras do jogo.**

### 1. ProfileStore (biblioteca)
- Versão **1.0.3**, arquivo único `ProfileStore.luau`, copiado para o repositório com o `LICENSE` (Apache-2.0) ao lado e a versão anotada no topo. Não usamos Wally por enquanto: um arquivo a menos para o Renan configurar. Atualizar é trocar o arquivo e rodar os testes.
- Fica numa pasta só do servidor (`ServerStorage` ou `ServerScriptService`), nunca em `ReplicatedStorage`.
- O que ela faz por nós: trava de sessão (cada gravação é um `UpdateAsync` que confere de quem é a sessão), pedido de liberação ao servidor antigo por `MessagingService`, tomada da sessão depois de 40 s sem resposta (ou na hora se a chave está parada há 630 s, servidor morto), salvamento automático espalhado no tempo, gravação final e liberação em `EndSession` e em `BindToClose`, histórico de versões (`VersionQuery`) e um armazenamento falso (`.Mock`).
- Ajuste de constante: `ProfileStore.SetConstant("AUTO_SAVE_PERIOD", 180)` (GDD: 180 s; o padrão dela é 300 s). As outras ficam no padrão.

### 2. Onde fica cada coisa
| Item | Valor |
|---|---|
| Nome do armazenamento | `PlayerData` no jogo publicado; `PlayerData_dev` no Studio (`RunService:IsStudio()`) |
| Chave | `player_<UserId>` |
| Sem acesso às APIs no Studio | ProfileStore detecta (`DataStoreState ~= "Access"`) e trabalha só em memória; `PlayerData` escreve um aviso no Output: "Salvamento DESLIGADO: dados de teste não serão gravados" |
| Dono da chave (LGPD/GDPR) | `profile:AddUserId(player.UserId)` na criação |
| Trava de sessão | Fica nos metadados da ProfileStore. O campo `session` do GDD **sai** do formato |

### 3. Entrar (carregar)
1. `PlayerAdded` → estado **Carregando** (tela de carregamento; Rede descarta pedidos).
2. `store:StartSessionAsync("player_<UserId>", { Cancel = cancelar })`, onde `cancelar()` devolve `true` se o jogador saiu ou se passaram `loadTimeout` (**60 s**, maior que os ~45 s que a ProfileStore leva para tomar uma sessão presa).
3. Resultado `nil` → estado **Falhou**: `player:Kick("Não conseguimos carregar seus dados. Tente entrar de novo.")`. Nada é gravado (regra 8).
4. Perfil voltou mas o jogador já saiu → `profile:EndSession()` e para.
5. `profile:AddUserId`, depois **migrações** (cada migração deixa o formato final; campos removidos também saem do modelo, porque o `Reconcile` entra em tabelas internas e recolocaria um campo que ainda estivesse no modelo) (`schemaVersion` antigo → aplica 1→2, 2→3... em ordem), depois `profile:Reconcile()` (só adiciona campos que faltam, a partir do modelo), depois **validação** (regra 11: ids desconhecidos ficam guardados mas fora da exibição; números negativos viram 0).
6. `schemaVersion` **mais novo** que o do servidor → estado **Somente leitura**: não roda migração, `Reconcile` nem validação que grava; `PlayerData` recusa toda mudança. Este servidor continua com a trava e a ProfileStore continua gravando a tabela **intacta** (salvamento automático e saída), então nenhum campo desconhecido se perde e nenhum outro servidor mexe no jogador ao mesmo tempo.
7. `profile.OnLastSave(reason)` com `reason == "External"` (outro servidor tomou a sessão) → se o jogador ainda está no servidor, `Kick("Seus dados foram abertos em outro servidor.")`; esta cópia não grava mais nada. Não usar `OnSessionEnd` para isso: ele também dispara no fechamento do servidor e no nosso próprio `EndSession`.
8. Estado **Carregado**; manda a cópia de exibição pelo `State` (Rede, regra 3).

### 4. Salvar
- **Automático:** a ProfileStore, a cada 180 s por jogador, já espalhado.
- **Importante** (rolar, despertar, comprar, concluir missão): `PlayerData.requestImportantSave(player)`. Se a última gravação foi há mais de `minWriteGap` (7 s), chama `profile:Save()` na hora; senão marca "pendente" e grava quando os 7 s completarem. Vários pedidos no intervalo viram uma gravação só.
- **Ao sair:** `profile:EndSession()` (grava e libera a trava).
- **Servidor fechando:** a própria ProfileStore liga `BindToClose`, grava todos em paralelo e espera terminar. Nosso código **não** grava de novo no `BindToClose`.
- **Falha de gravação:** a ProfileStore tenta de novo na próxima vez; `ProfileStore.OnError` vai para o log. Os dados continuam em memória.

### 5. Mudanças atômicas
Toda mudança é uma função de `PlayerData` que altera `profile.Data` **sem esperar nada no meio** (sem `task.wait`, sem chamada que bloqueia). Assim a mudança inteira entra na mesma gravação. Exemplo: `PlayerData.applyRoll(player, fragmentType, powerEntry, newPityCount)` gasta o Fragmento, adiciona o poder e atualiza a garantia juntos, e só depois pede gravação importante.

### 6. Compras com Robux (Vertical Slice, guia)
No `ProcessReceipt`: se o `PurchaseId` já está em `receipts`, devolve `PurchaseGranted`. Senão aplica o produto e grava o id na mesma mudança, chama `PlayerData.saveNowAsync(player, purchaseId)` e só devolve `PurchaseGranted` se ela devolver `true`; em qualquer falha devolve `NotProcessedYet` (o Roblox reenvia). `saveNowAsync` chama `profile:Save()` e espera `OnAfterSave(lastSavedData)` até `receiptSaveTimeout` (15 s). Devolve `true` só se `profile:IsActive()` e `lastSavedData.receipts` contém o `purchaseId`. `OnAfterSave` sozinho não prova nada: ele também dispara depois de um salvamento automático que começou antes da compra, e uma gravação que falhou não dispara nada (sem o limite de 15 s, a espera travaria). `receipts` guarda os últimos 100 ids. A decisão completa da Loja fica para um ADR próprio.

### Architecture Diagram

```
Sistemas (Roleta, Economia, Missões, Nível, Treino, Loja)
        │ chamam funções: applyRoll, addCurrency, completeQuest...
        ▼
┌──────────────── PlayerData (nosso, servidor) ────────────────┐
│ estados: Carregando → Carregado / Somente leitura / Falhou   │
│ modelo + migrações + validação + regras de mudança           │
│ requestImportantSave (minWriteGap 7 s) / saveNowAsync        │
│ Changed → Rede manda cópia de exibição pelo State            │
└────────────────────────┬─────────────────────────────────────┘
                         │ adaptador injetado (store)
        ┌────────────────┼──────────────────────┐
        ▼                ▼                      ▼
 ProfileStore      ProfileStore.Mock     FakeStore (testes
 "PlayerData" /    (Studio sem API)      unitários, sem
 "PlayerData_dev"                        Roblox)
        │
        ▼
 DataStore (UpdateAsync + trava) ◀── MessagingService ──▶ outro servidor
```

### Key Interfaces

```lua
--!strict
-- PlayerData (ServerStorage). Único módulo que lê e muda dados salvos.

export type LoadState = "Loading" | "Loaded" | "ReadOnly" | "Failed" | "Leaving"

-- Construção com dependências injetadas (testável sem Roblox):
PlayerData.new(deps: {
    store: StoreAdapter,        -- ProfileStore, ProfileStore.Mock ou FakeStore
    catalog: CatalogReader,     -- valida powerId / rarityId
    clock: () -> number,        -- os.clock em jogo; relógio falso nos testes
    config: PlayerDataConfig,   -- autosaveInterval, minWriteGap, loadTimeout...
}): PlayerData

-- Ciclo de vida
PlayerData:loadAsync(player: Player): LoadState
PlayerData:release(player: Player)                 -- EndSession
PlayerData:getState(player: Player): LoadState
PlayerData:getView(player: Player): DataView?      -- cópia congelada para leitura

-- Gravação
PlayerData:requestImportantSave(player: Player)
PlayerData:saveNowAsync(player: Player, purchaseId: string): boolean   -- ProcessReceipt; confere receipts em LastSavedData, limite 15 s

-- Mudanças (cada uma síncrona e atômica; retornam false se estado ≠ Loaded)
PlayerData:applyRoll(player, fragmentType: string, power: PowerEntry, newPity: number): boolean
PlayerData:addCurrency(player, amount: number, reason: string): boolean
PlayerData:spendCurrency(player, amount: number, reason: string): boolean
PlayerData:addFragments(player, fragmentType: string, amount: number): boolean
PlayerData:setEquipped(player, uids: {string}): boolean
PlayerData:addMasteryXp(player, powerId: string, xp: number): boolean
PlayerData:awaken(player, powerId: string): boolean
PlayerData:releasePower(player, uid: string, value: number): boolean
PlayerData:updateQuest(player, questId: string, progress: QuestProgress): boolean
PlayerData:grantReceipt(player, purchaseId: string, apply: (DataMut) -> ()): boolean

PlayerData.Changed: Signal<(Player, DataView)>

-- Adaptador que a ProfileStore (e o FakeStore) precisam cumprir
export type StoreAdapter = {
    StartSessionAsync: (self, key: string, params: { Cancel: () -> boolean }) -> ProfileLike?,
}
export type ProfileLike = {
    Data: any,
    Reconcile: (self) -> (),
    AddUserId: (self, userId: number) -> (),
    Save: (self) -> (),
    EndSession: (self) -> (),
    IsActive: (self) -> boolean,
    OnSessionEnd: Signal<()>,
    OnLastSave: Signal<("Manual" | "External" | "Shutdown")>,
    OnAfterSave: Signal<(any)>,
}
```

Os nomes das funções de mudança seguem o GDD (`addPower` + `spendFragment` viram `applyRoll`, porque precisam ser uma operação só).

### Implementation Guidelines
- Todo acesso a dados salvos **must** passar por `PlayerData`; nenhum outro módulo **must ever** importar ProfileStore nem `DataStoreService`.
- Funções de mudança **must never** esperar (yield) entre ler e escrever `profile.Data`.
- Gasto e prêmio da mesma ação **must** acontecer na mesma função de mudança.
- O código **must never** chamar `SetAsync` em dados de jogador, nem usar `params.Steal` da ProfileStore fora de ferramenta de suporte.
- `profile.Data` **must** conter só strings, números, booleanos e tabelas (listas sem buracos ou mapas com chave string); nada de Instance, Vector3, CFrame ou função. Datas em `os.time()`.
- Um jogador que não está **Loaded** **must** ter todos os pedidos de progresso recusados (Rede, regra 7).
- No Studio, o nome do armazenamento **must** ser `PlayerData_dev`; a escolha **must** acontecer num único lugar (`PlayerDataConfig`).
- Configuração **must** passar num teste: `assumeDead (630) > autosaveInterval + autosaveSpread` e `loadTimeout ≥ firstLoadRepeat + ceil(sessionSteal / loadRepeatPeriod) × loadRepeatPeriod + 10` (5 + 40 + 10 = 55 ≤ 60). Quem passa `Cancel` desliga o limite interno de 120 s da ProfileStore, então o `loadTimeout` é obrigatório.
- O código **must never** gravar de novo no `BindToClose` (a ProfileStore já faz).
- O cliente **must** receber só a cópia de exibição; nunca a tabela salva.

## Alternatives Considered

### Alternative 1: Código próprio com `UpdateAsync` e trava (o que o GDD descreve)
- **Description**: escrever do zero a trava com `serverId` + `lockedAt`, tentativas com espera crescente, salvamento automático e `BindToClose`.
- **Pros**: controle total; sem código de terceiros; segue o GDD ao pé da letra.
- **Cons**: é exatamente o código que mais gera bugs de duplicação no Roblox; centenas de linhas a mais para testar no primeiro jogo; sem `MessagingService`, quem troca de servidor espera a trava expirar (o GDD aceitava kick e até 5 min de espera depois de um crash).
- **Rejection Reason**: risco e tempo altos num item que está na lista de cortes. A ProfileStore resolve o mesmo problema, já testada por muitos jogos.

### Alternative 2: ProfileService (a biblioteca antiga do mesmo autor)
- **Description**: usar o antecessor da ProfileStore.
- **Pros**: muitos tutoriais antigos usam.
- **Cons**: o próprio autor a substituiu pela ProfileStore em 2024; troca de servidor mais lenta (sem pedido de liberação por mensagem).
- **Rejection Reason**: substituída; não faz sentido começar um jogo novo com ela.

### Alternative 3: Outras bibliotecas (DataStore2, módulos de terceiros)
- **Description**: bibliotecas com cache e backups.
- **Pros**: algumas têm recursos extras.
- **Cons**: DataStore2 não tem trava de sessão (o risco principal); outras são menos usadas e menos documentadas em português.
- **Rejection Reason**: não resolvem a duplicação, ou trazem mais risco que benefício.

## Consequences

### Positive
- Trava de sessão, troca de servidor e fechamento corretos sem escrever esse código.
- Depois de um crash, o jogador espera até ~45 s na tela de carregamento em vez de levar kick e esperar até 5 min.
- `PlayerData` com dependências injetadas deixa as regras do jogo (atômico, migração, validação) testáveis sem Roblox.
- Histórico de versões pronto para a futura ferramenta de suporte (`VersionQuery`).

### Negative
- Código de terceiros no projeto: atualizar é manual e precisa ler o changelog.
- A ProfileStore não tem "esperar sem gravar e expulsar" como o GDD pedia (regra 5): ela pede a liberação e toma a sessão depois de 40 s. Os dados do servidor antigo que ainda não foram gravados se perdem, mas nunca duplicam (as gravações dele passam a ser recusadas).
- A fórmula 1 do GDD (esperas entre tentativas) e a fórmula 2 (margem da trava) deixam de ser nossas: viram as constantes da ProfileStore e um teste de configuração.

## Risks
- **ProfileStore parar de ser mantida.** Mitigação: arquivo único, Apache-2.0, fica no nosso repositório; dá para manter sozinho ou trocar, porque só `PlayerData` a conhece.
- **`MessagingService` atrasado ou fora do ar.** Mitigação: a ProfileStore toma a sessão depois de 40 s mesmo sem resposta; nunca grava em sessão alheia.
- **Alguém mudar `profile.Data` com uma espera no meio** (ex.: chamar a loja no meio da rolagem). Mitigação: regra "must never yield", revisão de código e teste do `applyRoll`.
- **Gravar no armazenamento real pelo Studio.** Mitigação: nome escolhido num só lugar, teste unitário do nome, e o Output mostra qual armazenamento está em uso.
- **Formato mais novo num servidor velho** durante atualização. Mitigação: modo Somente leitura; e publicar atualizações com "Migrar para a versão mais nova" no Creator Hub para fechar servidores velhos.
- **DataStore lento ou com muitos erros.** `ProfileStore.OnCriticalToggle` liga um aviso discreto no HUD ("salvamento lento") e vai para o log.
- **Studio com API ligada faz uma gravação de teste.** Ao iniciar, a ProfileStore grava uma vez no armazenamento `____PS` para descobrir se tem acesso. É inofensivo, mas é uma gravação real.
- **Fila do DataStore cheia num servidor lotado.** Orçamento: por jogador, 1 gravação a cada 180 s + no pior caso 1 a cada 7 s ≈ 9 por minuto, contra `60 + 40 × jogadores` por minuto de leitura e de escrita do limite por servidor (página de limites lida em 2026-12-06; o `UpdateAsync` gasta das duas); folga de ~4×. Conferir de novo antes de lançar, porque o Roblox muda esses números.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| dados-do-jogador.md | Regra 1: uma chave `player_<UserId>`, `PlayerData`, Studio em `PlayerData_dev` | Seção 2 |
| dados-do-jogador.md | Regra 2: só o servidor lê e grava | `PlayerData` no servidor; cliente recebe cópia |
| dados-do-jogador.md | Regra 4: sempre `UpdateAsync`, nunca `SetAsync` | A ProfileStore só usa `UpdateAsync` nas sessões; `SetAsync` proibido |
| dados-do-jogador.md | Regras 5–6: trava de sessão; gravação confere a trava | Trava da ProfileStore (muda o comportamento da regra 5, ver GDD) |
| dados-do-jogador.md | Regra 7: 180 s, gravação importante com 7 s, saída, `BindToClose` | `AUTO_SAVE_PERIOD` 180, `requestImportantSave`, `EndSession`, `BindToClose` da biblioteca |
| dados-do-jogador.md | Regra 8: falha ao carregar não deixa jogar | `StartSessionAsync` devolve `nil` → kick sem gravar |
| dados-do-jogador.md | Regras 9–11: jogador novo, migração, somente leitura, validação | Modelo + `Reconcile`, migrações em ordem, estado ReadOnly, validação sem apagar |
| dados-do-jogador.md | Edge Case: Studio sem API não grava | `ProfileStore` cai em memória + aviso |
| dados-do-jogador.md | Edge Case: gasto e prêmio na mesma gravação | Mudanças atômicas (`applyRoll`) |
| dados-do-jogador.md | Formula 3: save ~5–30 KB, limite 4 MB | Sem mudança; uma chave basta |
| roleta-de-fragmentos.md | Regra 4: Fragmento gasto e poder novo na mesma gravação | `applyRoll` |
| rede-e-validacao.md | Regra 7: pedidos só com dados "Carregado" | `getState` |

## Performance Implications
- **CPU**: desprezível; uma cópia de tabela por mudança para a exibição.
- **Memory**: ~5–30 KB por jogador em memória.
- **Load Time**: 1 `UpdateAsync` ao entrar (normalmente < 1 s). Depois de crash do servidor antigo, até ~45 s.
- **Network**: DataStore ~9 pedidos/min/jogador no pior caso; `MessagingService` só em conflito de sessão.

## Migration Plan
Não há código de salvamento ainda (os protótipos não salvam). O formato v1 nunca foi publicado, então tirar `session` do formato não exige migração.

## Validation Criteria
- **Testes unitários** (FakeStore, relógio falso), adaptando os critérios do GDD: jogador novo recebe o modelo; dados voltam iguais depois de sair e entrar; `StartSessionAsync` devolvendo `nil` faz kick sem gravar; `applyRoll` muda Fragmento, poder e garantia juntos; gravação importante 3 s depois da última espera até completar 7 s; `schemaVersion` mais novo recusa mudanças; `currency` negativo vira 0; teste de configuração das margens.
- **Studio (curto, com API ligada):** jogar, rolar um poder, parar, jogar de novo → o poder está lá. Conferir no Output que o armazenamento é `PlayerData_dev`. Desligar a API → aviso no Output e nada gravado.
- **Jogo publicado (Vertical Slice):** rolar, sair e entrar em outro servidor em menos de 10 s → poder lá, sem duplicar.

## Related
- [ADR-0001](adr-0001-acerto-e-esquiva-com-latencia.md) — sem dependência; mesmo princípio de servidor autoritativo.
- [design/gdd/dados-do-jogador.md](../../design/gdd/dados-do-jogador.md) — atualizado junto com este ADR (regra 5, formato, fórmulas 1–2).
- [design/gdd/roleta-de-fragmentos.md](../../design/gdd/roleta-de-fragmentos.md), [design/gdd/rede-e-validacao.md](../../design/gdd/rede-e-validacao.md).
