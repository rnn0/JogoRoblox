# Inimigos e IA

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão)
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este sistema define os inimigos comuns (não chefes): quem são, quanto aguentam, como escolhem um alvo, como se movem e atacam, e onde e quando nascem. No MVP são 3 tipos na Área 1, cada um com um papel claro (bater de perto, atacar de longe, aguentar muito). Eles existem para ensinar a ler avisos e esquivar, dar XP, moeda e chance de Fragmento, e fazer a luta em grupo ser justa e legível.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Combate`, `Área 1 e mundo`

## Overview

Inimigos vivem em **acampamentos** espalhados pelo mundo. Ficam parados ou andando perto do acampamento até um jogador chegar perto; então perseguem, se posicionam e atacam sempre com o **aviso** do Combate. Para a luta continuar legível com vários inimigos, só alguns podem atacar o mesmo jogador ao mesmo tempo (**fichas de ataque**). Se o jogador fugir para longe do acampamento, o inimigo desiste, volta e recupera a vida. Tudo roda no servidor. Os 3 tipos do MVP são **arquétipos de rua** com nomes próprios (provisórios), que cabem no mundo inspirado da Área 1 qualquer que seja ele; o visual final segue o mundo escolhido.

*Escolhas de enquadramento (modo guided): visão do jogador + regras; sem ADR; Player Fantasy não escrito (opcional no nível standard).*

## Detailed Design

### Core Rules

**Os 3 tipos do MVP** (vida e dano para a Área 1, `areaScale` 1,0)

| Tipo (id) | Papel | Vida | Velocidade | Ataque | Aviso | Dano | Recarga do ataque | Reação a golpes leves |
|---|---|---|---|---|---|---|---|---|
| Capanga (`capanga`) | Bate de perto, vem em grupo | 120 | 14 | Soco em cone 90°, 6 studs | 0,6 s | 12 | 2,2 s | Normal |
| Arremessador (`arremessador`) | Ataca de longe, foge de perto | 80 | 13 | Arremesso em linha, 3 de largura × 25 | 0,9 s | 10 | 3,0 s | Normal |
| Brutamontes (`brutamontes`) | Aguenta muito, ataque lento e forte | 300 | 10 | Pancada no chão, círculo raio 8 em volta | 1,0 s | 18 (pesado) | 3,5 s | Ignora golpes leves (só pesados o atordoam) |

**Comportamento (máquina de estados no servidor)**

1. **Ocioso:** parado ou andando a até 10 studs do ponto do acampamento.
2. **Alerta:** um jogador entra em `aggroRange` (40 studs) e é visível (raio sem parede) → escolhe um alvo (fórmula 1) e avisa os outros do mesmo acampamento (todos entram em Alerta).
3. **Perseguir:** anda até a **distância preferida**: Capanga e Brutamontes até ficar ao alcance do ataque; Arremessador fica entre 15 e 22 studs do alvo (se o jogador chega a menos de 10, ele recua). Usa caminho direto quando vê o alvo e o `PathfindingService` quando há obstáculo.
4. **Atacar:** só se tiver uma **ficha de ataque** do alvo (regra 7) e a recarga pronta. Para, vira para o alvo, mostra o aviso (Combate, regra 7) e o golpe sai no fim. A direção do golpe fica **fixa** no início do aviso (o jogador pode sair da área).
5. **Recuperar:** depois do golpe, fica 0,4 s parado (janela para o jogador revidar), devolve a ficha e volta a Perseguir.
6. **Retornar:** se o alvo fica a mais de `leashRange` (80 studs) do ponto do acampamento, ou se não há jogador vivo em `aggroRange` por 5 s, o inimigo volta ao acampamento, invencível e recuperando toda a vida, e volta a Ocioso.

**Regras de grupo**

7. **Fichas de ataque:** cada jogador tem `attackTokens` (2) fichas. Um inimigo só começa um aviso contra o jogador se pegar uma ficha; os outros ficam rondando a 6–8 studs (Capanga/Brutamontes) ou mirando sem atirar (Arremessador). Assim, nunca mais de 2 golpes ao mesmo tempo contra o mesmo jogador.
8. **Troca de alvo:** reavalia o alvo a cada 2 s (fórmula 1); só troca se outro jogador tiver ameaça 30% maior (evita ficar pulando de alvo).

**Nascimento**

9. **Acampamentos:** cada acampamento tem uma lista de pontos e uma composição (ex.: 3 Capangas + 1 Arremessador). A Área 1 define quantos e onde.
10. **Renascer:** cada inimigo renasce no seu ponto `enemyRespawn` (15 s) depois de morrer, se nenhum jogador estiver a menos de 15 studs do ponto (senão espera). Ao nascer fica 1 s invencível (Combate).
11. **Escala por jogadores:** se houver mais de 2 jogadores em combate perto de um acampamento, ele ganha +1 inimigo por jogador extra, até `campMaxExtra` (3).

**Técnico**

12. Inimigos são do servidor (dono da física = servidor), para jogadores não moverem inimigos com exploit.
13. Um inimigo sem jogador a menos de `simRange` (120 studs) **dorme**: não pensa nem anda. Isso mantém o servidor leve.
14. A IA pensa a cada `thinkInterval` (0,2 s), não a cada frame, por turnos espalhados entre os quadros; no máximo 60 inimigos acordados no servidor, e `PathfindingService` passa por uma fila ([ADR-0005](../../docs/architecture/adr-0005-orcamento-do-servidor.md)).
15. **Recompensa:** cada tipo tem um id de tabela de recompensa (`rewardTable`) que a Economia define (XP, moeda, chance de Fragmento). Quem recebe é decidido pelo crédito do Combate (regra 16).

### States and Transitions

| Estado | Vai para | Quando |
|---|---|---|
| Dormindo | Ocioso | Jogador a menos de 120 studs |
| Ocioso | Alerta | Jogador visível a menos de 40 studs, ou um vizinho do acampamento entrou em Alerta |
| Alerta | Perseguir | Alvo escolhido |
| Perseguir | Atacar | Ao alcance, ficha disponível, recarga pronta |
| Perseguir | Retornar | Alvo além de 80 studs do acampamento, ou 5 s sem jogador |
| Atacar | Recuperar | Golpe saiu |
| Atacar / Perseguir | Atordoado | Combate (golpe leve abaixo de 50% do aviso, ou pesado) |
| Qualquer um | Congelado / Lento | Guardião do Tempo (Habilidades, regra 9) |
| Recuperar | Perseguir | 0,4 s |
| Retornar | Ocioso | Chegou ao acampamento (vida cheia) |
| Qualquer um | Morto | Vida 0 |
| Morto | (renasce) | 15 s e ninguém perto do ponto |

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Combate | Avisos, dano no jogador, atordoamento, morte, crédito |
| Habilidades Q/E/R | Congelado, Lento, lançado para cima |
| Área 1 e mundo | Acampamentos, pontos, composição, `areaScale`, obstáculos |
| Chefes | Usam esta mesma máquina de estados com regras extras |
| Economia | `rewardTable` de cada tipo |
| Missões e NPC | Recebem "matou X do tipo Y" |
| Efeitos e sons | Avisos, morte, renascer |
| Rede e validação | Nenhum pedido de cliente mexe em inimigo diretamente |

## Formulas

**1. Ameaça (escolha de alvo)**

The threat formula is defined as:

`threat(p) = damageDealt10s(p) + proximityWeight × max(0, aggroRange − distance(p))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| damageDealt10s(p) | float | 0–2.000 | calculated | Dano que o jogador p causou neste inimigo nos últimos 10 s |
| proximityWeight | float | 2 | data file | Peso de estar perto |
| distance(p) | float | 0–aggroRange | calculated | Distância até o jogador |
| aggroRange | float | 40 | data file | Alcance de percepção |

**Output Range:** 0 a ~2.080. Jogador fora do alcance e sem dano = 0 (não é alvo).
**Example:** A a 10 studs sem dano: 2 × 30 = 60. B a 30 studs com 50 de dano: 50 + 2 × 10 = 70 → B é o alvo (bateu mais). A só tira o alvo de B se passar de 70 × 1,3 = 91.

**2. Pressão de dano no jogador (regra de projeto)**

The enemy_pressure formula is defined as:

`pressure_dps = Σ (enemyDamage / attackCooldown)` para os `attackTokens` inimigos mais fortes no alvo

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| enemyDamage | int | 10–18 | data file | Dano do ataque |
| attackCooldown | float | 2,2–3,5 s | data file | Recarga do ataque |
| attackTokens | int | 2 | data file | Atacantes simultâneos por jogador |

**Output Range:** 2 Capangas = 2 × 12/2,2 ≈ **10,9/s**; pior caso Capanga + Brutamontes ≈ 10,6/s. Um jogador nível 1 (100 de vida) que **nunca** esquiva cai em ~9 s; um que esquiva metade dos golpes dura ~18 s, e mata um Capanga em ~3 s (Combate, fórmula 4).
**Example:** acampamento de 3 Capangas + 1 Arremessador: só 2 atacam por vez; os outros rondam. Regra do Combate respeitada: nenhum golpe comum passa de 15% da vida esperada (Capanga 12 = 12% no nível 1; Brutamontes 18 = 11,5% no nível 8, começo do Morro do Farol, única zona onde ele aparece).

**3. Vida e dano por área**

The enemy_stats_scaled formula is defined as:

`hp = baseHp(tipo) × areaScale`, `damage = baseDamage(tipo) × areaScale`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| baseHp, baseDamage | int | tabela acima | data file | Valores da Área 1 |
| areaScale | float | 1,0–4,0 | data file (Área e mundo) | Área 1 = 1,0 |

**Output Range:** Área 1 como na tabela; Área 2 (Alpha) com `areaScale` ~1,6.
**Example:** Capanga na Área 2: 120 × 1,6 = 192 de vida, 12 × 1,6 = 19 de dano.

## Edge Cases

- **If o jogador fica num lugar alto que o inimigo não alcança**: depois de 3 s sem caminho, Capanga e Brutamontes vão para Retornar (com vida cheia); o Arremessador continua atacando se tem visão. Isso impede "matar de cima sem risco".
- **If o alvo morre**: o inimigo escolhe outro pela fórmula 1; sem outro, Retornar depois de 5 s.
- **If o jogador sai do jogo durante a luta**: igual ao alvo morto.
- **If um inimigo está Retornando e é atingido**: não leva dano (invencível ao retornar), para ninguém "puxar" inimigos para longe e matar sem reação.
- **If 2 jogadores têm 2 fichas cada e 6 inimigos**: até 4 inimigos atacam (2 em cada); os outros rondam.
- **If o inimigo é congelado no meio do aviso**: o aviso pausa (Habilidades, regra 9) e a ficha continua com ele.
- **If o Brutamontes é lançado pela Broca Ascendente**: ele é lançado (só chefes resistem), mas não perde a pancada se o aviso já passou de 50%.
- **If muitos jogadores lotam um acampamento**: no máximo +3 inimigos extras (regra 11).
- **If um inimigo cai do mapa**: morre sem dar recompensa e renasce no ponto.
- **If o servidor tem muitos inimigos acordados** (>60): os mais longe de qualquer jogador dormem primeiro.

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Combate | Forte | Avisos, dano, atordoamento, crédito ([combate.md](combate.md)) |
| Área 1 e mundo | Forte | Acampamentos, `areaScale` ([area-1-e-mundo.md](area-1-e-mundo.md)) |
| Habilidades Q/E/R | Forte | Estados Congelado e Lento ([habilidades-qer.md](habilidades-qer.md)) |

**Dependem deste sistema:** Chefes, Missões e NPC, Economia.

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| Vida / dano / recarga por tipo | tabela | pressão 8–14/s com 2 atacantes | Morte frequente | Sem ameaça |
| attackTokens | 2 | 1–3 | Luta ilegível com grupo | Inimigos parecem esperar demais |
| aggroRange | 40 | 25–60 | Puxa inimigos sem querer | Inimigos "cegos" |
| leashRange | 80 | 50–120 | Arrasta inimigos pelo mapa | Desistem cedo demais |
| enemyRespawn | 15 s | 8–30 s | Área vazia | Sem pausa entre lutas |
| campMaxExtra | 3 | 0–5 | Servidor pesado | Grupos sem desafio |
| Distância do Arremessador | 15–22 | 12–28 | Impossível de alcançar | Vira um Capanga |

*Interação:* pressão de dano (fórmula 2) depende de vida do jogador (Combate, fórmula 1) e da regra dos 15%.

## Visual/Audio Requirements

*Lente do art-director:* silhuetas bem diferentes à distância (art bible, Princípio 1): Capanga médio e magro; Arremessador com objeto grande na mão; Brutamontes enorme (1,5× a altura do jogador). Sem cor de estilo e sem vermelho no corpo (vermelho só nos avisos). Cada tipo tem um som de aviso igual (padrão do Combate) mas um grito curto próprio ao entrar em Alerta. Ao morrer, se desfazem em partículas cinza (nada de sangue: público do Roblox). Visual final segue o mundo da Área 1.

📌 **Asset Spec** — rodar `/asset-spec system:inimigos-e-ia` depois de decidir o mundo da Área 1.

## Game Feel

- Inimigos **se anunciam**: grito curto ao entrar em Alerta, para o jogador nunca ser pego de surpresa.
- Rondar enquanto espera a ficha deixa o grupo "vivo", sem ataques injustos.
- A pausa de 0,4 s depois de cada golpe é a deixa para revidar; aprender esse ritmo é a habilidade (Pilar 3).

## UI Requirements

Barra de vida pequena sobre o inimigo depois que leva dano; nome do tipo ao mirar. Detalhes no GDD de HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Avisos, regra dos 15%, crédito | [combate.md](combate.md) regras 7, 16 e fórmulas 2, 4 | |
| Congelado / Lento | [habilidades-qer.md](habilidades-qer.md) regra 9 | |
| Valores do protótipo | `prototypes/luta-roleta-concept/CombatServer.server.luau` | Vida 120, dano 12, aviso 0,6, recarga 2,2 (Capanga) |
| Silhuetas e vermelho | `design/art/art-bible.md` seções 1, 3, 4 | |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** A a 10 studs sem dano e B a 30 studs com 50 de dano, **WHEN** o inimigo escolhe alvo, **THEN** escolhe B.
- **GIVEN** alvo B com ameaça 70, **WHEN** A chega a 85, **THEN** não troca; **WHEN** A chega a 92, **THEN** troca.
- **GIVEN** 4 Capangas perseguindo o mesmo jogador, **WHEN** todos estão ao alcance com recarga pronta, **THEN** no máximo 2 mostram aviso ao mesmo tempo.
- **GIVEN** um alvo a 85 studs do acampamento, **WHEN** a IA pensa, **THEN** o inimigo vai para Retornar, fica invencível e chega com vida cheia.
- **GIVEN** um Capanga morto, **WHEN** passam 15 s sem jogador a 15 studs do ponto, **THEN** ele renasce; **GIVEN** um jogador a 10 studs do ponto, **THEN** espera.
- **GIVEN** 5 jogadores em combate perto de um acampamento de 4, **WHEN** os inimigos renascem, **THEN** o acampamento tem 7 (4 + 3, limite).
- **GIVEN** nenhum jogador a 120 studs, **WHEN** passa 1 s, **THEN** o inimigo não executou nenhuma decisão (dormindo).
- **GIVEN** Capanga na Área 2 (`areaScale` 1,6), **WHEN** nasce, **THEN** tem 192 de vida e dá 19 de dano.

*Playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** o jogador em cima de uma caixa alta, **WHEN** Capangas não conseguem subir por 3 s, **THEN** eles voltam ao acampamento e recuperam a vida.
- **GIVEN** 3 playtesters novos, **WHEN** lutam 5 min, **THEN** cada um reconhece os 3 tipos pela silhueta sem ler o nome.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Visual final dos 3 tipos (o mundo já foi decidido: Espírito, [area-1-e-mundo.md](area-1-e-mundo.md)) | Arte | Fase de arte |
| ~~Mini-chefe entra no MVP?~~ | Resolvido: Brutamontes Elite ([chefes.md](chefes.md), regra 11) | — |
| ~~Tabelas de recompensa por tipo~~ | Resolvido ([economia.md](economia.md), regra 1) | — |
| ~~Limite de inimigos acordados por servidor (60 é palpite)~~ | Resolvido: `maxAwakeEnemies` 60 + chefe, pensar espalhado por turnos, fila de caminho ([ADR-0005](../../docs/architecture/adr-0005-orcamento-do-servidor.md)) | — |
