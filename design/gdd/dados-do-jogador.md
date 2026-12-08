# Dados do jogador e salvamento

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08 (ADR-0002)
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 1 (O poder é seu): o poder que o jogador conquistou nunca pode sumir
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este sistema guarda tudo que o jogador conquistou (poderes, raridades, treino, nível, Fragmentos, moeda e progresso de missões) no DataStore do Roblox, carrega quando ele entra e salva enquanto ele joga e quando sai. O jogador só percebe quando dá errado, e um Insano perdido faz o jogador largar o jogo, então a prioridade número um é nunca perder nem duplicar dados. Todos os sistemas que mexem em progresso leem e escrevem por aqui.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `Catálogo de poderes` (para validar ids)

## Overview

Cada jogador tem **um registro** no DataStore do Roblox, com tudo que ele possui. O servidor carrega esse registro quando o jogador entra, mantém uma cópia em memória enquanto ele joga, e grava de volta periodicamente, logo depois de eventos importantes (como tirar um poder na roleta) e quando o jogador sai ou o servidor fecha. Um **trava de sessão** impede que dois servidores mexam no mesmo jogador ao mesmo tempo (a causa clássica de itens duplicados ou perdidos no Roblox). Se o carregamento falhar, o jogador **não** joga com dados vazios, porque isso apagaria o progresso real no próximo salvamento. O jogador nunca vê este sistema; ele só sente que "o jogo sempre lembra de mim".

*Escolhas de enquadramento (modo guided): visão técnica com o efeito no jogador; sem ADR ainda (o formato de código vira ADR na fase Technical Setup); Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

**O que é salvo (versão 1 do formato)**

| Campo | Conteúdo | Dono das regras |
|---|---|---|
| `schemaVersion` | Número da versão do formato (começa em 1) | Este sistema |
| `ownedPowers` | Lista de poderes: `uid` único, `powerId`, `rarityId`, `obtainedAt`, `fromPaid` | Catálogo (ids) |
| `mastery` | Mapa por `powerId`: `{level, xp, awakened}`; `awakened` é um número (0 ou 1 no MVP, 2 no Alpha). Maestria e Despertar valem para todas as cópias do poder | Treino e Despertar |
| `equipped` | Até 3 `uid` nos espaços de poder | Nível e espaços de poder |
| `level`, `levelXp` | Nível do personagem | Nível e espaços de poder |
| `currency` | MultiChips (moeda do jogo) | Economia |
| `fragments` | Contagem por tipo, ganhos e comprados separados: `poder`, `poder_pago`, `mundo_espirito`, `mundo_espirito_pago`, `mundo_broca`, `mundo_broca_pago` | Economia / Roleta |
| `pityCount` | Rolagens desde o último Lendário ou Insano | Roleta de Fragmentos |
| `potions` | Poções guardadas e poções ativas com hora de fim | Economia |
| `quests` | `active` (id, progresso), `completed`, `rewardCounter`, `contractReadyAt`, `trials` (Provas por `powerId`) | Missões e NPC |
| `dailyWeekly` | Progresso e data de renovação (Vertical Slice) | Missões diárias e semanais |
| `receipts` | Ids de compras já entregues (Vertical Slice) | Loja e monetização |
| `flags` | Tutorial feito, primeira entrada, Fragmento grátis recebido | Tutorial |
| `stats` | Tempo de jogo, poderes rolados, chefes vencidos (para métricas) | Métricas |
| `settings` | Volumes por grupo, tremor, clarões, números de aliados | HUD e interface, Efeitos e sons |

**Regras**

1. **Um registro por jogador**, com a chave `player_<UserId>`, num DataStore chamado `PlayerData`. No Studio usa-se outro nome (`PlayerData_dev`), para testes nunca estragarem saves reais.
2. **Só o servidor lê e grava.** O cliente recebe uma cópia do que precisa mostrar.
3. **Salva-se só ids e números**, nunca nomes ou textos (o Catálogo dá os nomes).
4. **Toda gravação usa `UpdateAsync`**, que lê o valor atual antes de gravar. Nunca `SetAsync` em dados existentes (recomendação oficial: [boas práticas de data stores](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)).
5. **Trava de sessão ao entrar** (ProfileStore, [ADR-0002](../../docs/architecture/adr-0002-salvamento-do-jogador.md)): o servidor pega a trava da chave. Se outro servidor ainda tem a trava, este pede que ele grave e solte; o jogador espera na tela de carregamento. Se o outro não responder em ~45 s (servidor caiu), este assume a trava. Se nada der certo em `loadTimeout` (60 s), vale a regra 8. A trava fica nos metadados da ProfileStore, fora do formato salvo.
6. **Toda gravação confere a trava:** se outro servidor assumiu, a gravação é cancelada, o caso vai para o log e o jogador, se ainda estiver neste servidor, recebe "Seus dados foram abertos em outro servidor." e é desconectado.
7. **Quando salvar:**
   - **Automático** a cada `autosaveInterval` (180 s), com um atraso aleatório inicial por jogador para os servidores não salvarem todos juntos.
   - **Importante:** logo depois de rolar um poder, despertar, comprar ou concluir missão, com um intervalo mínimo de `minWriteGap` (7 s) entre gravações da mesma chave; se cair dentro do intervalo, a gravação fica marcada e acontece assim que o intervalo acabar.
   - **Ao sair:** grava e libera a trava (`EndSession` da ProfileStore).
   - **Servidor fechando:** em `BindToClose`, grava todos os jogadores em paralelo e libera as travas.
8. **Falha ao carregar = não joga.** Se o carregamento falhar depois das tentativas, o jogador recebe "Não conseguimos carregar seus dados. Tente entrar de novo." e é desconectado. Nada é gravado para esse jogador.
9. **Jogador novo** (chave não existe): cria o registro padrão: nível 1, 0 MultiChips, `fragments.poder = 1` (o Fragmento grátis do onboarding), nenhum poder, versão atual do formato.
10. **Migração de formato:** se `schemaVersion` é antigo, o servidor aplica as migrações em ordem (1→2, 2→3...) ao carregar. Se `schemaVersion` é **mais novo** que o do servidor (servidor antigo durante uma atualização), o jogador joga, mas este servidor **não grava** os dados dele, para não apagar campos que não conhece.
11. **Validação ao carregar:** ids de poder e raridade são checados no Catálogo (casos de erro definidos no GDD do Catálogo). Números negativos viram 0. Listas acima do limite são cortadas só para exibição, nunca apagadas do save.
12. **Limite de inventário:** `powerStorageCap` (30 poderes no MVP; o Pass de armazenamento do Vertical Slice aumenta). Ao chegar no limite, a roleta avisa antes de rolar (regra da Roleta).
13. **Histórico:** o DataStore guarda versões antigas da chave; em caso de bug grave, um save pode ser restaurado para uma versão anterior pela ferramenta de suporte (Alpha).

### States and Transitions

Estado dos dados de cada jogador no servidor:

| Estado | Pode jogar | Pode gravar | Vai para |
|---|---|---|---|
| Carregando | Não (tela de carregamento) | Não | Carregado, ou Falhou |
| Carregado | Sim | Sim | Salvando, Saindo |
| Salvando | Sim | (gravação em curso; outra fica na fila) | Carregado |
| Somente leitura (formato mais novo) | Sim | Não | Saindo |
| Falhou | Não | Nunca | Jogador desconectado |
| Saindo | Não | Só a gravação final | Liberado (trava solta, memória limpa) |

### Interactions with Other Systems

| Sistema | O que entra | O que sai | Dono |
|---|---|---|---|
| Catálogo de poderes | Lista de ids válidos | Nada | Catálogo |
| Roleta de Fragmentos | Pedido "gastar Fragmento, adicionar poder" | Confirmação e pedido de gravação importante | Roleta pede; Dados aplica |
| Nível e espaços | Mudança de nível, XP e espaços equipados | — | Nível |
| Treino e Despertar | XP e nível de despertar de cada poder | Pedido de gravação importante ao despertar | Treino |
| Economia | Ganhos e gastos de moeda, Fragmentos e poções | — | Economia |
| Missões | Progresso e conclusão | Pedido de gravação importante ao concluir | Missões |
| Loja (VS) | Id da compra entregue | Confirmação para o `ProcessReceipt` só depois de gravar | Loja |
| Rede e validação | Todas as mudanças passam pelo servidor | — | Rede |
| HUD | Cópia somente leitura do que precisa mostrar | — | HUD |

Todos os sistemas mudam os dados por funções deste sistema (ex.: `addPower`, `spendFragment`), nunca mexendo na tabela direto. Isso deixa cada mudança testável e registrada.

## Formulas

> *ADR-0002:* as fórmulas 1 e 2 agora são as constantes da ProfileStore. A fórmula 1 ficou só como referência; a 2 virou o teste de configuração abaixo.

**1. Espera entre tentativas (carregar, gravar, pegar a trava) — substituída pela ProfileStore**

The retry_delay formula is defined as:

`retry_delay(n) = min(retryBase × 2^(n−1), retryMax) + jitter`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n | int | 1–retryCount | calculated | Número da tentativa |
| retryBase | float | 1 s | data file | Espera da 1ª tentativa |
| retryMax | float | 8 s | data file | Espera máxima |
| jitter | float | 0–0,5 s | calculated (aleatório) | Evita que vários servidores tentem juntos |
| retryCount | int | 5 | data file | Tentativas antes de desistir |

**Output Range:** 1 a 8,5 s por espera. Total máximo antes de desistir: 1+2+4+8+8 = 23 s (+ até 2,5 s de jitter).
**Example:** tentativa 3 = min(1 × 4, 8) + 0,3 = 4,3 s.

**2. Margem da trava de sessão — substituída (ADR-0002)**

Com a ProfileStore, a regra vira: `assumeDead (630 s) > autosaveInterval + espalhamento` e `loadTimeout ≥ 5 + 40 + 10 s`. O texto abaixo é o original, mantido como referência.

The lock_margin formula is defined as:

`lock_margin = lockExpiry − (autosaveInterval + autosaveJitterMax)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| lockExpiry | float | 300 s | data file | Tempo depois do qual uma trava sem renovação é considerada abandonada (servidor caiu) |
| autosaveInterval | float | 180 s | data file | Intervalo do salvamento automático (cada salvamento renova a trava) |
| autosaveJitterMax | float | 30 s | data file | Maior atraso aleatório do salvamento automático |

**Regra:** `lock_margin` precisa ser **maior que 0**; senão, a trava de um servidor vivo poderia expirar antes da próxima renovação e outro servidor assumiria (duplicação). A recomendação oficial é salvar em intervalo menor que a expiração da trava.
**Output Range:** com os valores atuais, 300 − 210 = 90 s de margem.
**Example:** se alguém subir `autosaveInterval` para 300 s, a margem vira −30 s e o teste de configuração falha.

**3. Tamanho do registro**

The save_size formula is defined as:

`save_size ≈ baseSize + powerEntrySize × ownedPowerCount + questEntrySize × questCount`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseSize | int | ~2 KB | calculated | Campos fixos |
| powerEntrySize | int | ~120 bytes | calculated | Um poder salvo (uid, ids, data) |
| ownedPowerCount | int | 0–powerStorageCap | calculated | Poderes do jogador |
| questEntrySize | int | ~40 bytes | calculated | Uma missão concluída |
| questCount | int | 0–500 | calculated | Missões concluídas guardadas |

**Output Range:** com 30 poderes e 500 missões ≈ 2 KB + 3,6 KB + 20 KB ≈ 26 KB. Mesmo com 1.000 poderes fica em ~140 KB, muito abaixo do limite de **4 MB** por chave do Roblox. Não precisa dividir em várias chaves.
**Example:** jogador do MVP com 12 poderes e 40 missões ≈ 2 + 1,4 + 1,6 = 5 KB.

## Edge Cases

- **If o servidor cai sem salvar** (crash): o jogador perde no máximo o que fez desde a última gravação (até 180 s, ou até 7 s depois de um evento importante). Ao entrar de novo, espera até ~45 s na tela de carregamento e o servidor novo assume a trava (ADR-0002).
- **If o jogador sai e entra logo em outro servidor**: o servidor novo pede a trava ao antigo, que grava e solta; normalmente leva poucos segundos.
- **If uma gravação falha em todas as tentativas**: os dados continuam em memória, marcados como "não salvos"; a próxima gravação automática tenta de novo. Se a falha for na saída, tudo vai para o log com o UserId.
- **If o jogador rola um Insano e o servidor cai em menos de 7 s**: a gravação importante acontece **imediatamente** se a última gravação foi há mais de `minWriteGap`; no pior caso perde-se esse único resultado. O Fragmento gasto também volta, porque gasto e prêmio estão na mesma gravação (nunca gravar um sem o outro).
- **If o DataStore do Roblox está fora do ar** (incidente da plataforma): ninguém consegue carregar e todos veem a mensagem da regra 8. Nenhum save é tocado.
- **If o Studio não tem acesso às APIs ligado**: o carregamento falha, e no Studio o jogo usa um registro em memória marcado como "teste" que nunca é gravado, com aviso no Output.
- **If o jogador tem mais poderes que `powerStorageCap`** (o Pass expirou ou o limite caiu): nada é apagado; ele só não pode rolar mais até liberar espaço.
- **If dois eventos importantes acontecem juntos** (rolar e concluir missão no mesmo segundo): ambos alteram a memória na ordem em que chegam e saem numa só gravação.
- **If uma compra de Robux é entregue e o servidor cai antes de gravar** (VS): o `ProcessReceipt` só confirma ao Roblox depois da gravação com o id da compra em `receipts`; sem confirmação, o Roblox reenvia, e o id em `receipts` impede entregar duas vezes.
- **If `schemaVersion` está faltando** (registro corrompido): trata-se como versão 1 e o caso vai para o log.

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Catálogo de poderes | Forte | Ids válidos de poder e raridade para validar o save ([catalogo-de-poderes.md](catalogo-de-poderes.md)) |

**Dependem deste sistema:** Rede e validação, Roleta de Fragmentos, Nível e espaços de poder, Treino e Despertar, Missões e NPC, Economia, HUD e interface (MVP); Missões diárias e semanais, Loja e monetização, Loja de Fragmentos rotativa, Tutorial (Vertical Slice); Métricas, Servidores privados, Troca entre jogadores, Ranking (depois). Cada um muda dados só pelas funções deste sistema.

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| autosaveInterval | 180 s | 60–240 s | Mais progresso perdido num crash; pode quebrar a margem da trava | Gasta o orçamento de pedidos do DataStore |
| minWriteGap | 7 s | 6–15 s | Mais risco no pior caso do Insano | Passa do limite de escrita por chave |
| loadTimeout | 60 s | 55–120 s | Jogador espera muito numa falha | Desiste antes de a ProfileStore assumir uma trava presa |
| powerStorageCap | 30 | 20–100 | Inventário enorme, roleta perde peso | Jogador frustrado sem espaço |

*Interação:* `loadTimeout` depende das constantes da ProfileStore (fórmula 2, ADR-0002). As esperas e a expiração da trava são da biblioteca.

## Visual/Audio Requirements

Não se aplica. Só as mensagens de erro (regras 6 e 8) e a tela de carregamento, desenhadas no HUD.

## Game Feel

Não se aplica.

## UI Requirements

Tela de carregamento enquanto o estado é "Carregando"; as duas mensagens de erro das regras 6 e 8, em português, com tom calmo e sem culpar o jogador. Detalhes no GDD de HUD e interface.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Validação de ids (regra 11) | [catalogo-de-poderes.md](catalogo-de-poderes.md) Edge Cases | O que fazer com `powerId` ou `rarityId` desconhecido |
| Fragmento grátis (regra 9) | `design/gdd/game-concept.md` Flow State Design | Onboarding dá 1 Fragmento |
| Compras (`receipts`) | Loja e monetização (GDD ainda não existe) | `ProcessReceipt` confirma só depois de gravar |

## Acceptance Criteria

*Testes automáticos (lógica, com DataStore falso injetado):*

- **GIVEN** um jogador sem registro, **WHEN** ele entra, **THEN** é criado um registro com nível 1, 0 MultiChips, `fragments.poder = 1`, nenhum poder e `schemaVersion = 1`.
- **GIVEN** um registro salvo com 3 poderes, **WHEN** o jogador sai e entra de novo, **THEN** os 3 poderes voltam com os mesmos `uid`, `powerId` e `rarityId`, e o mapa `mastery` volta igual.
- **GIVEN** um armazenamento falso cujo `StartSessionAsync` devolve `nil`, **WHEN** o jogador entra, **THEN** ele é desconectado com a mensagem da regra 8 e nenhuma gravação acontece.
- **GIVEN** um armazenamento falso que demora mais que `loadTimeout`, **WHEN** o jogador entra, **THEN** o `Cancel` devolve `true` e vale a regra 8.
- **GIVEN** um perfil cuja sessão foi assumida por outro servidor (`OnLastSave("External")`), **WHEN** isso acontece com o jogador no servidor, **THEN** ele é desconectado com a mensagem da regra 6 e nenhuma mudança é aceita depois.
- **GIVEN** uma gravação há 3 s, **WHEN** o jogador rola um poder, **THEN** a gravação acontece 4 s depois (completando 7 s), com o Fragmento gasto e o poder novo juntos.
- **GIVEN** um registro de `schemaVersion = 2` num servidor que só conhece a 1, **WHEN** o jogador joga e sai, **THEN** nenhuma gravação é feita.
- **GIVEN** a configuração com `loadTimeout` 40, **WHEN** o teste de configuração roda, **THEN** ele falha (fórmula 2).
- **GIVEN** um registro com `currency = −50`, **WHEN** carrega, **THEN** `currency` vira 0.

*Integração / playtest (Studio com API ligada, DataStore `PlayerData_dev`):*

- **GIVEN** 2 jogadores num servidor, **WHEN** o servidor é fechado, **THEN** os dois registros são gravados e as travas ficam vazias.
- **GIVEN** um jogador que acabou de rolar um poder, **WHEN** ele sai e entra em outro servidor em menos de 10 s, **THEN** o poder está lá e não está duplicado.
- **GIVEN** um registro com 30 poderes e 500 missões, **WHEN** é gravado, **THEN** o tamanho é menor que 100 KB.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| ~~Usar uma biblioteca pronta de salvamento (como ProfileStore) ou código próprio~~ | Resolvido: ProfileStore + módulo `PlayerData` ([ADR-0002](../../docs/architecture/adr-0002-salvamento-do-jogador.md)) | — |
| Ferramenta de suporte para restaurar save de um jogador | Alpha (Métricas/suporte) | Antes do lançamento público |
| ~~O que acontece com um poder repetido~~ | Resolvido: cada cópia é um item e ocupa espaço; pode ser liberada ([roleta-de-fragmentos.md](roleta-de-fragmentos.md), regras 13–14) | — |
| Valor final de `powerStorageCap` e do Pass | Economia / Loja | GDD de Economia |
