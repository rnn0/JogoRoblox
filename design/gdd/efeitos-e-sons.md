# Efeitos e sons de combate

> **Status**: Designed (pending review)
> **Author**: Renan + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: Pilar 3 (Luta que exige mão), regra "momento clipável"
> **Creative Director Review (CD-GDD-ALIGN)**: SKIPPED 2026-12-08 — lean mode

## Summary

Este sistema junta num só lugar como o jogo **mostra e toca** a luta: áreas de acerto, avisos, impacto, números de dano, câmera (tremor, pausa de impacto, câmera lenta), os momentos clipáveis e a mixagem de som. Os outros GDDs dizem *o que* acontece; este diz *como aparece*, com prioridades e limites para o jogo continuar legível e leve com 16 jogadores lutando juntos.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `Combate`, `Habilidades Q/E/R`, `Rede e validação`

## Overview

Tudo que é efeito roda **no cliente**. O cliente do jogador que bateu mostra o próprio golpe no mesmo frame (previsão, Rede e validação, regra 11); os outros jogadores recebem o efeito pelo remote `Fx` (não confiável). O aviso de inimigo é a exceção: chega por atributos do inimigo (confiável) e o enchimento segue o relógio do servidor ([ADR-0001](../../docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md)). Cada efeito tem uma **prioridade**: o aviso vermelho de perigo nunca é cortado; os efeitos de outros jogadores longe são os primeiros a sumir quando a tela fica cheia. A câmera só treme, pausa ou fica lenta para quem está envolvido no golpe, e o jogador pode reduzir tremor e clarões nas opções. O som segue a mesma ordem: aviso de perigo > seus golpes > chefe > golpes dos outros > ambiente.

*Escolhas de enquadramento (modo guided): visão do jogador + números; sem ADR; Player Fantasy não escrito (opcional no nível standard). Lentes aplicadas: audio-director (mixagem e prioridades), sound-designer (lista de eventos), art-director e technical-artist (orçamento visual).*

## Detailed Design

### Core Rules

**Prioridades** (do mais importante para o menos)

| Prioridade | O quê | Pode ser cortado? |
|---|---|---|
| P0 — Perigo | Aviso inimigo (vermelho com hachura), dano no jogador | **Nunca** |
| P1 — Seu golpe | Sua área de acerto, seu impacto, seus números, sua esquiva | Nunca |
| P2 — Chefe e eventos | Ataques do chefe, Fragmento no mapa, Insano no servidor, Despertar de alguém perto | Só detalhes (partículas extras) |
| P3 — Aliados | Golpes e áreas de outros jogadores | Sim, primeiro os mais longe |
| P4 — Ambiente | Poeira, folhas, gaivotas | Sim |

1. **Corte por orçamento:** quando o número de efeitos ativos passa do orçamento (fórmula 1), o cliente corta P4, depois P3 do mais longe para o mais perto. P0 e P1 nunca são cortados.
2. **Efeitos de aliados** são mais simples: área com 50% de opacidade e contorno tracejado (art bible, Seção 4), sem tremor de câmera, sem pausa de impacto, números de dano de aliados escondidos por padrão (opção para mostrar).
3. **Distância:** efeitos de outros jogadores a mais de `fxCullDistance` 100 studs não aparecem; entre 60 e 100 studs aparecem na versão simples (sem partículas).

**Áreas e avisos** (Combate e art bible, Princípio 2)

4. Área do jogador: contorno sólido, preenchimento 20%, cor do estilo, primitivo da forma (círculo, cone, retângulo). Aparece no início do golpe e some no impacto.
5. Aviso inimigo: vermelho `#FF2A2A`, hachura diagonal, enche de fora para dentro como cronômetro, **som de aviso único para todos os inimigos** que toca quando começa. Avisos de chefe usam o mesmo visual, com borda mais grossa.

**Impacto** (Combate, Game Feel)

6. **Faísca** na cor do estilo no ponto do acerto (0,15 s). Golpe pesado: onda maior e tremor leve.
7. **Pausa de impacto** (`hitstop` 0,05 s): golpe final do combo e habilidades pesadas, só no atacante e no alvo, só no cliente de quem bateu.
8. **Tremor de câmera** (fórmula 2): só para quem bateu (golpe pesado) ou quem levou dano pesado; nunca soma mais que o teto.
9. **Números de dano:** branco `#F2F0EA` sobre o alvo; crítico 40% maior com contorno da cor do estilo; dano recebido em vermelho. Vários acertos no mesmo alvo em `numberMergeWindow` 0,15 s viram um número só (somado), para a Rajada e a Chuva não poluírem a tela.

**Câmera lenta e momentos clipáveis**

10. **Câmera lenta é só visual e só local:** a luta no servidor nunca desacelera. O cliente deixa animações e partículas mais lentas e dessatura o fundo. Duração máxima `slowmoMax` 0,6 s; não acontece duas vezes em menos de `slowmoCooldown` 3 s para o mesmo jogador (a segunda é ignorada).
11. **Os momentos:**

| Momento | Quem vê | Efeito |
|---|---|---|
| Esquiva perfeita | Só quem esquivou | Câmera lenta 0,4 s, "PERFEITO!", som cristalino |
| Golpe final no chefe | Todos com crédito | Câmera lenta 0,6 s, zoom leve, nome do chefe riscado |
| Golpe Supremo do chefe | Todos na arena | Céu escurece, anel seguro branco, tremor no impacto |
| Insano na roleta | O jogador (tela cheia) + aviso no chat do servidor | Tela preta, Prisma Negro, meio segundo de silêncio, estouro |
| Despertar | Todos a até 60 studs | Transformação de 3 s (Treino e Despertar, regra 9) |
| Fragmento no mapa | Servidor inteiro | Feixe de luz no céu, som de chamado, texto 3 s |
| Tempo Parado | Todos a até 60 studs | Mundo dessatura no raio, som de relógio parando, o tempo "volta" com estalo |
| Broca Gigante | Todos a até 60 studs | Broca maior que o personagem, tremor para o dono |

**Som**

12. **Grupos de som** (SoundGroups): Perigo, Seus golpes, Chefe, Aliados, Interface, Música, Ambiente. Volumes base na Tuning Knobs.
13. **Abafamento:** quando um som de Perigo ou um momento clipável toca, Música e Ambiente caem `duckAmount` −6 dB por 1 s.
14. **Cada golpe tem 2 sons:** saída (na hora, no cliente) e impacto (quando o servidor confirma). Golpe negado pelo servidor não toca impacto.
15. **Limite de vozes:** no máximo `maxVoices` 24 sons ao mesmo tempo; quando passa, corta pela ordem das prioridades (Aliados longe primeiro). O mesmo som não toca mais que 4 vezes em 0,1 s (ex.: vários jogadores com a Rajada no mesmo alvo).
16. **Atenuação:** sons do mundo (Aliados, Chefe, Ambiente) caem com a distância (fórmula 3); seus golpes e Perigo não atenuam.
17. **Música:** praça calma, bairros com batida, chefe com faixa própria que muda no rugido da Fase 2 (Chefes). Troca com fade de 1,5 s.

**Opções de acessibilidade** (no menu, salvas no save)

18. Tremor de câmera: 100% / 50% / desligado. Clarões e câmera lenta: ligados / reduzidos (sem dessaturação, sem flash branco). Números de aliados: escondidos / mostrados. O aviso vermelho e o som de aviso **não** podem ser desligados.

**Técnico**

19. Efeitos são preparados num **pool** (peças reaproveitadas), não criados a cada golpe.
20. Neon só em núcleos de poder, avisos e auras (art bible, Seção 4); no celular, até 12 peças Neon visíveis.
21. O `Fx` manda só o essencial: id do efeito, posição, direção, id do estilo, raridade. O cliente monta o resto.

### States and Transitions

Sem estados próprios além do de cada efeito (aparecendo → ativo → sumindo → volta ao pool) e do modo "orçamento estourado" (corta P4/P3 até voltar abaixo do limite).

### Interactions with Other Systems

| Sistema | Relação |
|---|---|
| Combate | Eventos de acerto, crítico, perfeito, dano no jogador, golpe final |
| Habilidades Q/E/R | Forma e cor das áreas; efeito próprio de cada habilidade |
| Rede e validação | `Fx` (não confiável); confirmação para o som de impacto |
| Chefes | Ataques, rugido, Golpe Supremo, música |
| Roleta, Treino e Despertar, Economia | Momentos clipáveis deles |
| Área 1 e mundo | Música e ambiente por zona |
| HUD | Números de dano, "PERFEITO!", textos grandes |
| Dados do jogador | Opções de acessibilidade salvas |

## Formulas

**1. Orçamento de efeitos**

The fx_budget formula is defined as:

`ativos = P0 + P1 + P2 + P3 + P4 ≤ fxBudget(plataforma)`; quando passa, cortar P4, depois P3 por distância, até caber.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| fxBudget | int | 60 (PC) / 30 (celular) | data file | Efeitos ativos ao mesmo tempo |
| P0–P4 | int | 0–… | calculated | Efeitos ativos por prioridade |

**Output Range:** um jogador lutando com 3 inimigos usa ~8–12 (P0+P1). Com 6 aliados perto, ~30–40 no PC: cabe. No celular, P3 é cortado acima de 30.
**Example:** luta de chefe com 8 jogadores no celular: P0 4 + P1 8 + P2 6 = 18; sobram 12 para aliados (os 12 mais perto).

**2. Tremor de câmera**

The camera_shake formula is defined as:

`shake = min(shakeCap, Σ intensidade_i × e^(−t_i / shakeDecay)) × opçãoTremor`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| intensidade_i | float | 0,2 (pesado) / 0,4 (dano pesado) / 0,6 (Golpe Supremo) | data file | Força de cada tremor, em studs |
| t_i | float | 0–… s | calculated | Tempo desde o tremor |
| shakeDecay | float | 0,12 s | data file | Quão rápido some |
| shakeCap | float | 0,8 | data file | Teto somado |
| opçãoTremor | float | 1 / 0,5 / 0 | Opções | Acessibilidade |

**Output Range:** 0 a 0,8 stud de deslocamento. Cada tremor some a ~5% em 0,36 s.
**Example:** Broca Gigante (5 pesados seguidos) chegaria a 1,0, mas para no teto 0,8.

**3. Atenuação do som**

The sound_volume formula is defined as:

`volume = baseVolume × clamp(1 − (d − dMin) / (dMax − dMin), 0, 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| d | float | 0–… studs | calculated | Distância até a fonte |
| dMin / dMax | float | 10 / 90 | data file | Volume cheio até 10; silêncio a partir de 90 |
| baseVolume | float | 0–1 | grupo de som | Volume do grupo |

**Output Range:** 1 a 10 studs, 0 a 90 ou mais. **Example:** golpe de aliado a 50 studs = 50% do volume do grupo Aliados.

## Edge Cases

- **If o pacote `Fx` se perde**: o efeito do aliado não aparece; nada de jogo muda (só visual).
- **If o servidor nega um golpe já mostrado**: a área e a animação já tocaram; o impacto, o número e o som de impacto não aparecem (Rede e validação).
- **If a esquiva perfeita acontece durante a câmera lenta do golpe final**: a segunda câmera lenta é ignorada (regra 10), mas o "PERFEITO!" aparece.
- **If dois Insanos saem no mesmo minuto**: os avisos do servidor entram em fila, um a cada 3 s.
- **If o jogador desligou clarões**: o Insano mostra o Prisma Negro sem flash branco; a transformação do Despertar fica sem onda clara, só com o zoom e o texto.
- **If 16 jogadores usam o Tempo Parado juntos**: cada um dessatura só o próprio raio; com o orçamento estourado, os de aliados longe aparecem só como contorno.
- **If o celular cai abaixo de 30 fps por 3 s**: o orçamento cai para 20 até subir de volta (modo econômico automático).

## Dependencies

**Este sistema depende de:**

| Sistema | Tipo | Interface |
|---|---|---|
| Combate | Forte | Eventos de luta ([combate.md](combate.md)) |
| Habilidades Q/E/R | Forte | Formas e efeitos ([habilidades-qer.md](habilidades-qer.md)) |
| Rede e validação | Forte | `Fx` e confirmações ([rede-e-validacao.md](rede-e-validacao.md)) |
| Chefes, Roleta, Treino e Despertar, Economia, Área 1 | Suave | Momentos e trilhas |

**Dependem deste sistema:** HUD e interface (textos e números), Controles de celular (orçamento no celular).

*Campo novo no save (Dados do jogador):* `settings` com `shake`, `flashes`, `allyNumbers`, volumes.

## Tuning Knobs

| Knob | Valor | Faixa segura | Muito alto | Muito baixo |
|---|---|---|---|---|
| fxBudget PC / celular | 60 / 30 | 40–100 / 15–40 | Queda de fps | Aliados sumindo |
| fxCullDistance | 100 | 60–150 | Peso | Luta de grupo parece vazia |
| hitstop | 0,05 s | 0,03–0,08 | Trava | Sem peso |
| shakeCap / shakeDecay | 0,8 / 0,12 | 0,4–1,2 / 0,08–0,2 | Enjoo | Sem impacto |
| slowmoMax / slowmoCooldown | 0,6 / 3 s | 0,3–0,8 / 2–6 | Atrapalha a luta | Momento passa batido |
| numberMergeWindow | 0,15 s | 0,1–0,3 | Números atrasados | Poluição |
| maxVoices | 24 | 16–32 | Barulho | Golpes mudos |
| Volumes (Perigo/Seus/Chefe/Aliados/UI/Música/Amb.) | 1,0/0,9/0,9/0,5/0,7/0,5/0,4 | ±0,2 | — | — |
| duckAmount | −6 dB | −3 a −10 | Música some | Aviso se perde |

## Visual/Audio Requirements

Este documento é a própria especificação. Lista de efeitos e sons para produzir: 4 poderes × (M1, Q, E, R, forma desperta) = 20 efeitos de golpe; 3 inimigos + chefe (avisos e impactos); 8 momentos clipáveis; ~40 sons (saída e impacto por golpe, aviso único, perfeito, crítico, roleta por raridade, Fragmento, Despertar, NPC, interface) e 5 músicas (praça, bairros, chefe fase 1, chefe fase 2, roleta/menu).

📌 **Asset Spec** — rodar `/asset-spec system:efeitos-e-sons` para a lista completa com prompts.

## Game Feel

Regra de ouro (art bible): se beleza e clareza brigarem, ganha a clareza. Seu golpe deve parecer forte (pausa, faísca, som de impacto), o perigo deve ser lido sem pensar (sempre o mesmo vermelho e o mesmo som) e os momentos clipáveis devem ser raros o bastante para valer o clipe.

## UI Requirements

Opções de acessibilidade (tremor, clarões, números de aliados, volumes por grupo). Os textos grandes ("PERFEITO!", "INSANO!", "DESPERTO") seguem a tipografia do HUD.

## Cross-References

| Este documento | Outro documento | Elemento |
|---|---|---|
| Vermelho só para perigo | `design/art/art-bible.md` Seção 4 | P0 |
| Hachura, cronômetro, som único | [combate.md](combate.md) Visual/Audio | Aviso inimigo |
| Previsão no cliente, `Fx` | [rede-e-validacao.md](rede-e-validacao.md) regra 11 | Saída na hora, impacto na confirmação |
| Momentos clipáveis | `design/gdd/game-concept.md` Core Mechanic 8 | Tabela da regra 11 |
| Neon e celular | `design/art/art-bible.md` Seção 4 | 12 peças Neon |

## Acceptance Criteria

*Testes automáticos (lógica):*

- **GIVEN** 70 efeitos pedidos no PC (10 P0/P1, 60 P3 a distâncias variadas), **WHEN** o orçamento é aplicado, **THEN** ficam os 10 P0/P1 e os 50 P3 mais perto.
- **GIVEN** 5 tremores pesados em 0,1 s, **WHEN** se calcula o tremor, **THEN** não passa de 0,8; com a opção em 0, é 0.
- **GIVEN** 6 acertos de 8 no mesmo alvo em 0,12 s, **WHEN** os números aparecem, **THEN** aparece um número só: 48.
- **GIVEN** uma câmera lenta há 1 s, **WHEN** outra é pedida, **THEN** é ignorada; depois de 3 s, toca.
- **GIVEN** um som de aliado a 50 studs com volume de grupo 0,5, **WHEN** toca, **THEN** o volume é 0,25.
- **GIVEN** a opção de clarões reduzidos, **WHEN** sai um Insano, **THEN** não há flash branco e o resto da revelação toca.
- **GIVEN** qualquer configuração de opções, **WHEN** um inimigo começa um ataque, **THEN** o aviso vermelho e o som de aviso aparecem.

*Visual / playtest (evidência em `production/qa/evidence/`):*

- **GIVEN** uma luta de chefe com 8 jogadores, **WHEN** se tira uma captura no meio do Golpe Supremo, **THEN** o anel seguro e o aviso vermelho estão claros na imagem.
- **GIVEN** um celular de entrada, **WHEN** 8 jogadores lutam juntos por 5 min, **THEN** o jogo fica acima de 30 fps em média.
- **GIVEN** 5 playtesters, **WHEN** jogam 10 min, **THEN** ninguém reclama de enjoo e todos dizem quando foi uma esquiva perfeita.

## Open Questions

| Pergunta | Dono | Quando resolver |
|---|---|---|
| Câmera lenta visual funciona no celular | Controles de celular | Vertical Slice |
| Músicas: compor, licenciar ou biblioteca do Roblox | Renan / áudio | Pré-produção |
| Orçamento final no celular (30 é um chute) | Teste no aparelho | Pré-produção |
