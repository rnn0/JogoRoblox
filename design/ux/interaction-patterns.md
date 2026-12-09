# Interaction Pattern Library

> **Status**: In Design
> **Author**: Renan + Claude (ux-designer)
> **Last Updated**: 2026-12-09
> **Version**: 1.0
> **Engine**: Roblox (live), Luau `--!strict`
> **UI Framework**: `ScreenGui` / `Frame` / `TextButton` nativos do Roblox, com um `UIScale` na raiz (HUD, regra 18); código em `src/client/Hud/`
> **Related Documents**:
> - `design/art/art-bible.md` — cores e formas (vermelho só para perigo)
> - `design/accessibility-requirements.md` — nível de acessibilidade prometido
> - `design/gdd/hud-e-interface.md` — mapa da tela, telas, fila de avisos
> - `design/gdd/efeitos-e-sons.md` — números de dano, momentos, opções
>
> **Template**: Interaction Pattern Library

> **Why this document exists**: cada tela diz "usa o padrão Botão de pedido" em vez de explicar de novo como o botão espera o servidor, mostra o motivo da recusa, toca o som e cabe no tamanho mínimo. Quando um comportamento muda, muda aqui e vale para todas as telas. Ainda não existe nenhuma especificação de tela em `design/ux/`: esta primeira versão vem das regras dos GDDs de HUD, Efeitos, Roleta, Combate e Missões.

---

## Overview

O jogo é PvE online, com luta rápida no PC primeiro (teclado e mouse) e celular depois (Vertical Slice). Isso define três coisas que valem para todos os padrões:

1. **Nada pausa.** Toda tela fica por cima do mundo e o personagem continua atacável (HUD, regra 6).
2. **A tela só pede; o servidor decide** (ADR-0003). Todo botão que muda o jogo espera a resposta e mostra o motivo se for negado.
3. **A luta é sagrada.** Nenhuma tela abre sozinha em combate, o retângulo central fica livre, e o aviso vermelho de perigo nunca é escondido.

### How to Use This Library

- Numa especificação de tela, cite o padrão pelo nome em negrito (ex.: **Botão de pedido**) e só descreva o que for diferente.
- Precisa de um comportamento novo? Acrescente o padrão aqui antes de usar.
- Os números (tempos, tamanhos) ficam em `src/shared/Config/Ui.luau`; aqui ficam os valores de projeto.

---

## Pattern Catalog

### Pattern Catalog Index

| Padrão | Categoria | Uma linha |
|---|---|---|
| Botão de pedido | Input | Botão que pede ao servidor, espera, e mostra o motivo se negado |
| Botão destrutivo com confirmação | Input / Modal | Ação sem volta (Liberar Lendário+) pede confirmação |
| Bloqueado em combate | Feedback | Botão cinza com o motivo quando a ação não vale em combate |
| Uma tela por vez | Navigation | Abrir uma tela fecha a outra; Esc fecha a atual |
| Aviso de interação (F) | Input | Texto "F" perto de NPC ou item; some a 15 studs |
| Cartão de raridade | Data Display | Raridade sempre com cor, moldura e estrelas |
| Ícone de habilidade com recarga | Data Display | Tecla, relógio escurecendo, segundos, brilho ao ficar pronta |
| Barra de vida | Data Display | Pedaço perdido fica vermelho 0,5 s; borda pulsa abaixo de 25% |
| Barra de inimigo | Data Display | Só aparece depois do 1º dano; some 5 s depois |
| Aviso grande (fila) | Feedback | Um por vez, por prioridade, tempo pela quantidade de palavras |
| Ganho pequeno | Feedback | "+25" subindo, somado em 0,5 s, sem fila |
| Número de dano | Feedback | Branco; crítico maior; vários acertos em 0,15 s viram um só |
| Aviso de perigo | Feedback | Vermelho com hachura, enche como cronômetro, nunca desligável |
| Área do jogador | Feedback | Contorno sólido e preenchimento 20% na cor do estilo |
| Chances à mostra | Data Display | Resumo das chances + botão Detalhes com a tabela completa |
| Balão de fala do NPC | Overlay | 2–3 balões curtos, Aceitar / Recusar / Entregar |
| Carregando e erro calmo | Loading | Tela de carregamento e mensagens de erro sem pânico |
| Opção de acessibilidade | Input | Escolha com 2–3 valores, aplicada na hora e salva no servidor |

---

## Patterns

### Standard Control Patterns

#### Botão de pedido

**Category**: Input
**Used In**: Roleta (Rolar), Poderes (Equipar, Liberar), Mercador (Comprar), Mestre (Despertar), NPC (Aceitar, Entregar), Mapa (Voltar para a praça), Opções (salvar)
**Description**: todo botão que muda o jogo. Ele manda um pedido pelo remote da ação e espera o `Result`.
**Specification**:
- Estados: normal → **carregando** (texto "…" e clique desligado) → volta ao normal com o resultado, ou mostra o motivo da recusa em uma linha embaixo por 3 s.
- Sem resposta em 5 s: mostra "Tente de novo" e **não** reenvia sozinho (HUD, Edge Cases).
- O clique responde no 1º quadro (som de clique e "afundar" de 0,1 s), mesmo que o resultado demore.
- Alvo mínimo: 44 × 44 px na referência 1080p, depois do `UIScale`.
- Teclado: Enter aciona o botão em foco.
**When to Use**: qualquer ação que muda dados do jogador ou do mundo.
**When NOT to Use**: ações só de tela (abrir aba, mudar filtro) — essas são imediatas.

#### Botão destrutivo com confirmação

**Category**: Input / Modal
**Used In**: Poderes e cartão da Roleta (Liberar)
**Description**: ação que não dá para desfazer.
**Specification**:
- Liberar um poder Lendário ou Insano abre uma caixa com o nome e a raridade do poder e dois botões: **Cancelar** (em foco, à esquerda) e **Liberar** (à direita). Abaixo de Lendário, libera direto (Roleta, regra 14).
- Esc ou clicar fora = Cancelar.
- O botão de confirmar usa contorno, nunca vermelho cheio (vermelho é perigo de luta).
**When to Use**: só quando o jogador perde algo raro.
**When NOT to Use**: ações comuns repetidas (seria chato e as pessoas aprendem a clicar sem ler).

#### Bloqueado em combate

**Category**: Feedback
**Used In**: Rolar, Equipar (tela Poderes), Mercador
**Description**: "em combate" = levou ou deu dano nos últimos 5 s (HUD, regra 6).
**Specification**:
- O botão fica cinza; passar o mouse (ou tocar no celular) mostra "Saia do combate para rolar" (ou equivalente).
- Clicar não manda pedido nenhum (HUD, critério de aceitação).
- Quando o combate acaba, o botão volta sozinho, sem aviso.
- Trocar o poder ativo com 1/2/3 **nunca** é bloqueado.

### Navigation Patterns

#### Uma tela por vez

**Category**: Navigation
**Used In**: Poderes (Tab), Mapa (M), Opções (Esc), Roleta, Mercador, Mestre, NPC
**Specification**:
- Abrir uma tela fecha a que está aberta (ex.: Roleta aberta + Tab → Poderes).
- Esc fecha a tela atual; sem tela aberta, Esc abre Opções.
- A mesma tecla que abriu fecha.
- Morrer fecha a tela; afastar-se mais de 15 studs do NPC fecha a tela dele.
- Em combate a tela abre **semitransparente** (o mundo aparece atrás) e nunca abre sozinha.
- Abrir/fechar: 0,15–0,25 s com "pulo" leve; o clique funciona desde o 1º quadro.

#### Aviso de interação (F)

**Category**: Input
**Used In**: NPCs, Fragmento no mapa, itens de Coletar
**Specification**:
- Um selo "F" com o nome da ação ("Falar", "Pegar") sobre o alvo mais perto dentro do raio de interação.
- Só um selo por vez. No celular vira um botão tocável no mesmo lugar.
- Pegar o Fragmento do mapa mostra uma barra de 1,5 s (Economia).

### Game-Specific UI Patterns

#### Cartão de raridade

**Category**: Data Display
**Used In**: Poderes, cartão de resultado da Roleta, Mestre
**Specification**:
- **Três sinais, sempre**: cor da raridade, forma da moldura (Comum liso → Insano entalhado e invertido) e estrelas (1 a 5). Nunca só cor (HUD, regra 14).
- Mostra: nome do poder, estilo (ícone), raridade, maestria, selo "Desperto".
- Nome longo: corta com "…" e mostra inteiro ao passar o mouse.
- Insano ("Prisma Negro"): moldura escura com brilho de prisma, sem depender de cor para ser reconhecido.

#### Ícone de habilidade com recarga

**Category**: Data Display
**Used In**: barra de habilidades (Q, E, R, Shift, espaços 1/2/3)
**Specification**:
- Tecla no canto; recarga como relógio escurecendo + segundos (1 casa abaixo de 1 s), texto 18 px.
- Brilho curto quando fica pronta.
- Esquiva pisca quando a esquiva perfeita devolve a recarga.
- Ativo destacado na cor do estilo.

#### Barra de vida

**Category**: Data Display
**Used In**: HUD (jogador), barra do chefe
**Specification**:
- Barra branca sobre painel escuro, com número.
- O pedaço perdido fica vermelho por 0,5 s e some (mostra o tamanho do golpe).
- Abaixo de 25%: a borda da tela pulsa com rachaduras (sinal além da cor).
- Barra do chefe: nome, vida, postura, marcador de 50%; "ATORDOADO" ao quebrar a postura.

#### Barra de inimigo

**Category**: Data Display
**Used In**: inimigos comuns, Elite, chefe
**Specification**: pequena sobre a cabeça, aparece só depois do primeiro dano e some 5 s depois do último. Elite e chefe mostram nome. O aviso "Ajude mais para ganhar recompensa" aparece pequeno acima dela, nunca no centro.

#### Número de dano

**Category**: Feedback
**Used In**: todo acerto
**Specification**: branco `#F2F0EA`; crítico 40% maior com contorno na cor do estilo; dano recebido em vermelho; vários acertos no mesmo alvo em 0,15 s viram um número somado. Números de aliados escondidos por padrão (opção para mostrar).

#### Aviso de perigo

**Category**: Feedback
**Used In**: ataques de inimigos e do chefe
**Specification**: vermelho `#FF2A2A` com hachura diagonal, enche de fora para dentro como cronômetro, mesmo som de aviso para todos. Chefe: borda mais grossa. **Nenhuma opção desliga ou esconde** (Efeitos, regra 18). É o único uso de vermelho fora do dano recebido.

#### Área do jogador

**Category**: Feedback
**Used In**: M1 e Q/E/R
**Specification**: contorno sólido, preenchimento 20%, na cor do estilo, na forma real do acerto (círculo, cone, retângulo). Aliados: 50% de opacidade e contorno tracejado.

#### Chances à mostra

**Category**: Data Display
**Used In**: Roleta
**Specification**: resumo das 5 chances sempre visível; botão **Detalhes** abre a tabela completa, a garantia (pity 50) e o contador atual. Os números vêm da configuração do servidor, nunca escritos na tela à mão. Meta de playtest: 4 de 5 pessoas acham as chances em menos de 30 s.

#### Balão de fala do NPC

**Category**: Overlay
**Used In**: NPCs de missão, Mestre, Mercador
**Specification**: 2–3 balões curtos por missão, um por clique; botões **Aceitar / Recusar** ou **Entregar** usam o **Botão de pedido**. Ícones sobre o NPC: "!" missão nova, "?" pronta para entregar, relógio = espera do contrato.

### Feedback and Loading Patterns

#### Aviso grande (fila)

**Category**: Feedback
**Used In**: Fragmento no mapa, Insano, nível novo, Prova liberada, espaço novo, missão concluída
**Specification**:
- Centro alto, 48 px, um por vez.
- Prioridade: (1) seu Insano/Lendário, (2) Fragmento no mapa, (3) Insano de outro, (4) nível / Prova / espaço, (5) missão concluída.
- Tempo = 1,5 s + 0,25 s por palavra, máximo 4 s. Prioridade 5 esperando mais de 15 s é descartada (o chat já registrou).

#### Ganho pequeno

**Category**: Feedback
**Used In**: MultiChips, XP
**Specification**: "+25" subindo perto da barra de XP, sem fila; ganhos em 0,5 s somam num número só.

#### Carregando e erro calmo

**Category**: Loading / Error
**Used In**: entrada no jogo, falha ao carregar dados
**Specification**: tela de carregamento com o nome do jogo e uma dica; erros com texto calmo e o que fazer ("Seus dados estão salvos. Tentando de novo…"), nunca código técnico (Dados do jogador).

#### Opção de acessibilidade

**Category**: Input
**Used In**: Opções
**Specification**: cada opção é um seletor de 2–3 valores (ex.: tremor 100% / 50% / desligado), aplicada na hora e salva no servidor pelo **Botão de pedido** (TR-hud-003). Mostra uma linha curta do que muda.

---

## Animation Standards

- Telas e botões: 0,15–0,25 s, com "pulo" leve. Nenhuma animação atrasa a ação: o clique vale no 1º quadro.
- Com a opção "clarões e câmera lenta reduzidos": sem flash branco, sem dessaturação; o resto da animação toca.
- Nada pisca mais de 3 vezes por segundo.

## Sound Standards

- Todo botão: clique curto no grupo Interface.
- Pedido negado: som grave e curto, diferente do clique.
- Aviso grande: som próprio por prioridade (o Insano tem meio segundo de silêncio antes do estouro).
- Sons de Interface não abafam o som de aviso de perigo.

---

## Gaps & Patterns Needed

- Padrões de toque para o celular (botões de luta na tela, arrastar cartões): Vertical Slice.
- Foco por teclado/controle entre botões das telas: depende do nível de acessibilidade escolhido.
- Loja com Robux (botão branco com ícone de Robux): Vertical Slice.
- Nenhuma especificação de tela existe ainda; quando existir, conferir se cada uma usa só os padrões daqui.

## Open Questions

| Pergunta | Dono | Quando |
|---|---|---|
| Fonte do jogo (a Seção 7 do art bible ainda vai ser escrita) | Renan / arte | Antes da 1ª história de UI |
| Suporte a controle (gamepad) no PC | Renan | Pré-produção |
| Mapa de jornada do jogador (`design/player-journey.md`) ainda não existe | Claude | Antes das especificações de tela |
