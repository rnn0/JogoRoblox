# Accessibility Requirements

> **Status**: Committed
> **Author**: Renan + Claude (ux-designer)
> **Last Updated**: 2026-12-09
> **Accessibility Tier Target**: Comprehensive
> **Platform(s)**: PC (Roblox, lançamento); celular Android/iOS pelo app do Roblox (Vertical Slice)
> **External Standards Targeted**:
> - WCAG 2.1 Level AA (contraste e tamanho de texto da interface)
> - AbleGamers / Game Accessibility Guidelines (referência de recursos)
> - Xbox Accessibility Guidelines (XAG): No — o jogo não sai no Xbox pelo nosso lado
> - PlayStation Accessibility: No
> - Apple / Google Accessibility Guidelines: N/A — o Roblox controla o app; o que podemos usar está na seção de APIs
> **Accessibility Consultant**: None engaged
> **Linked Documents**: `design/gdd/systems-index.md`, `design/ux/interaction-patterns.md`, `design/gdd/hud-e-interface.md`, `design/gdd/efeitos-e-sons.md`
> **Template**: Accessibility Requirements

> **Why this document exists**: compromissos de acessibilidade do jogo inteiro, a tabela por sistema, o plano de teste e o histórico de auditorias. As especificações de tela consultam este documento. Se um recurso do jogo conflita com um compromisso daqui, muda o recurso, não o compromisso, a não ser que o Renan aprove uma revisão.
>
> **When to update**: depois de cada `/gate-check`, de cada auditoria, e quando um sistema novo entra no `systems-index.md`.

---

## Accessibility Tier Definition

### Tier Definitions

| Tier | Core Commitment | Typical Effort |
|------|----------------|----------------|
| **Basic** | Texto legível, nada só por cor, volumes separados, sem risco de clarão | Baixo |
| **Standard** | Basic + trocar todas as teclas, legendas com quem fala, tamanho de texto ajustável, modo daltônico, nenhum tempo de reação que não possa ser estendido ou trocado | Médio |
| **Comprehensive** | Standard + leitura dos menus em voz, áudio mono, ajudas de dificuldade, mover elementos do HUD, modo com pouco movimento, sinal visual para todo som importante | Alto |
| **Exemplary** | Comprehensive + legendas totalmente personalizáveis, alto contraste, ajudas cognitivas, alternativas táteis, auditoria externa | Muito alto |

### This Project's Commitment

**Target Tier**: **Comprehensive** (decisão do Renan, 2026-12-09, no cartão)

**Rationale**: é um jogo de luta rápida, então as maiores barreiras são de movimento (reflexo, várias teclas ao mesmo tempo) e de visão (aviso vermelho, cor de raridade, efeitos na tela). O público do Roblox é jovem, grande e diverso, e quase metade joga no celular, onde a tela é pequena: ler a luta e o texto importa. O Renan escolheu o nível Completo para que mais gente consiga jogar desde o lançamento. O custo é alto para um time de uma pessoa, então os recursos estão divididos em **lançamento do MVP** e **Vertical Slice**, e as limitações do próprio Roblox estão escritas abaixo (o Roblox não deixa o jogo falar com o leitor de tela do sistema, por exemplo).

**Pilar em tensão**: "Luta que exige mão". As ajudas de dificuldade não podem tirar o desafio de quem não as usa, e não podem ser compradas. Ver Cognitive Accessibility e Open Questions.

**Features explicitly in scope (beyond tier baseline)**:
- Raridade com 3 sinais (cor, moldura, estrelas) em todo lugar, já no design (HUD, regra 14).
- Câmera lenta e clarões sempre só visuais e só locais, com opção de reduzir (Efeitos, regras 10 e 18).

**Features explicitly out of scope**:
- Leitor de tela do sistema (NVDA, VoiceOver, TalkBack): o Roblox não expõe a interface do jogo para ele. Substituto: narração própria dos menus (ver Platform).
- Alternativas táteis (vibração) e alto contraste completo: nível Exemplary.
- Ajudas que mudam a luta para todos (ex.: deixar o chefe mais lento no servidor): a luta é compartilhada; a ajuda é sempre por jogador.

---

## Visual Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|---------------------|
| Texto mínimo — menus | Standard | Todas as telas | Not Started | 14 px na referência 1080p, nunca abaixo de 12 px depois da escala (HUD, fórmula 1). Respeitar `GuiService.PreferredTextSize` do Roblox (não usar `TextScaled` em texto que precisa crescer) |
| Texto mínimo — HUD | Standard | HUD de luta | Not Started | Recarga 18 px, avisos grandes 48 px, vida com número |
| Tamanho da interface | Standard | Toda a UI | Not Started | Opção 0,9 / 1,0 / 1,15 além do `uiScale` automático (0,7–1,5) |
| Contraste do texto | Standard | Todo texto | Not Started | 4,5:1 mínimo; texto `#F2F0EA` sobre painel `#1F2533` passa. Conferir cada cor de estilo usada como texto |
| Fundo mais opaco | Standard | Painéis | Not Started | Multiplicar a transparência dos painéis por `GuiService.PreferredTransparency` |
| Modo daltônico | Standard | Raridade, avisos, áreas | Not Started | 3 paletas (protanopia, deuteranopia, tritanopia) para cores de raridade e de estilo; o aviso de perigo já tem hachura e borda, e ganha uma cor alternativa de alto contraste |
| Auditoria "só cor" | Basic | Tudo | In Progress | Tabela abaixo |
| Aviso de clarão | Basic | Entrada do jogo | Not Started | Aviso curto na 1ª entrada; nada pisca mais de 3 vezes por segundo |
| Clarões reduzidos | Basic | Insano, Despertar, impactos | Not Started | Já no GDD de Efeitos (opção "reduzidos": sem flash branco, sem dessaturação) |
| Pouco movimento | Comprehensive | Tremor, câmera lenta, animações de UI | Not Started | Ligar sozinho quando `GuiService.ReducedMotionEnabled` for verdadeiro; tremor 0, sem zoom, transições de tela viram fade |
| Legendas de fala | Basic | Falas de NPC e do Barão no rugido | Not Started | Todas as falas já são texto (balões). Qualquer voz futura tem legenda com nome de quem fala |
| Legendas de som | Comprehensive | Sons críticos (tabela abaixo) | Not Started | Formato `[RUGIDO]`, separado da fala |

### Color-as-Only-Indicator Audit

| Location | Color Signal | What It Communicates | Non-Color Backup | Status |
|----------|-------------|---------------------|-----------------|--------|
| Cartão de poder | Cor da raridade | Raridade | Moldura + estrelas (1–5) | Designed |
| Aviso de inimigo | Vermelho | Perigo e área | Hachura diagonal, enchimento como cronômetro, som | Designed |
| Área do jogador vs aliado | Cor do estilo | De quem é o golpe | Aliado com 50% de opacidade e contorno tracejado | Designed |
| Vida baixa | Vermelho no pedaço perdido | Golpe forte / perigo | Número de vida, borda com rachaduras abaixo de 25% | Designed |
| Dano recebido | Número vermelho | Você levou dano | Barra de vida desce; som | Designed |
| Crítico | Contorno na cor do estilo | Golpe crítico | Número 40% maior | Designed |
| Ícones dos NPCs | — | Missão nova / pronta / espera | Formas diferentes (!, ?, relógio) | Designed |
| Fúria do chefe | Cor da barra | Chefe mais forte | **Falta**: acrescentar ícone na barra do chefe | Gap |
| Anel seguro do Golpe Supremo | Branco brilhante | Onde ficar | Céu escurece, anel é a única área sem hachura | Designed |

---

## Motor Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|---------------------|
| Trocar todas as teclas | Standard | Q, E, R, Shift, F, Tab, M, 1/2/3, clique | Not Started | Tabela de teclas própria (`ContextActionService`), salva no save; aviso em conflito. Esc fica fixo (sair sempre funciona) |
| Mouse ou teclado para atacar | Standard | M1 | Not Started | M1 também numa tecla, para quem não usa mouse |
| Segurar vira tocar | Standard | Pegar Fragmento (1,5 s), combo M1 | Not Started | Opção: um toque para pegar; segurar o M1 repete o combo (sem clicar rápido) |
| Clique rápido | Standard | Combo M1 | Not Started | Com a opção acima, nada pede mais de 3 cliques por segundo |
| Janela de tempo | Standard | Esquiva perfeita, contra-ataque | Not Started | **Conflito com pilar**: ver Open Questions. Proposta: ajuda "Janela maior" ×1,5 só para quem liga, sem afetar outros jogadores |
| Mira | Standard | Habilidades na direção do mouse | Not Started | Opção "mirar no inimigo mais perto" para habilidades de direção |
| Mover elementos do HUD | Comprehensive | Missão, minimapa, barra de habilidades | Not Started | 3 posições prontas por elemento (sem arrastar livre), respeitando o retângulo central livre (HUD, regra 1) |
| Celular | Comprehensive | Botões de luta na tela | Not Started | Vertical Slice: botões grandes (mínimo 44 px), posição ajustável |

---

## Cognitive Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|---------------------|
| Ajudas de dificuldade | Comprehensive | Combate PvE | Not Started | Por jogador, nunca à venda: "Janela maior" (esquiva), "Aviso mais longo" (espera do defensor +0,1 s), "Menos dano recebido" (−25%). Quem usa ganha as mesmas recompensas. **Desligadas na Prova do Despertar** (decisão do Renan, 2026-12-09) |
| Pausar | Basic | — | N/A | Jogo online não pausa (HUD, regra 6). Compensação: a praça é segura e o jogador pode voltar para ela pelo Mapa |
| Rever tutoriais | Standard | Dicas do Duda, da Roleta | Not Started | Tela "Ajuda" no Esc com todas as dicas já vistas |
| Objetivo claro | Standard | Missões | Designed | Painel da missão sempre visível + seta até a zona (HUD) |
| Sinal visual de som importante | Standard | Ver tabela de sons | In Progress | Tabela abaixo |
| Tempo de leitura | Standard | Avisos grandes | Not Started | Avisos grandes duram 1,75–4 s mas **não têm ação**; tudo fica registrado no chat. Nenhum aviso com botão some sozinho |
| Carga por sistema | Comprehensive | Combate | Not Started | Luta de chefe pede acompanhar até 5 coisas (vida, aviso, anel, recargas, aliados): revisar no playtest do Chefe |
| Ir para lugares | Standard | Mapa | Designed | "Voltar para a praça" no Mapa |

---

## Auditory Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|---------------------|
| Legenda de toda fala | Basic | NPCs, Barão | Designed | Falas são texto |
| Legenda de sons críticos | Comprehensive | Tabela abaixo | Not Started | Texto curto entre colchetes, perto do centro alto, sem cobrir o retângulo central |
| Áudio mono | Comprehensive | Todo o som | Not Started | **A verificar**: o Roblox não oferece mono para o jogador; implementar desligando a posição 3D dos sons (sons no grupo do jogador, volume pela distância da fórmula 3 de Efeitos). Se não der, vira limitação |
| Volumes separados | Basic | 7 grupos de som | Designed | Perigo, Seus golpes, Chefe, Aliados, Interface, Música, Ambiente (Efeitos, regra 12) |
| Direção de ameaça fora da tela | Comprehensive | Ataques de inimigos fora da câmera | Not Started | Seta vermelha na borda da tela apontando para o aviso que vai te acertar |
| Frequência | Standard | Som de aviso | Not Started | O som de aviso precisa ter parte grave (abaixo de 4 kHz) |

### Gameplay-Critical SFX Audit

| Sound Effect | What It Communicates | Visual Backup | Caption Required | Status |
|-------------|---------------------|--------------|-----------------|--------|
| Som de aviso de inimigo | Um ataque vai sair | Aviso vermelho + seta na borda se fora da tela | No (o visual já basta) | Designed / seta Not Started |
| Rugido do chefe (Fase 2) | Fase nova, empurrão | Barão fala em balão, câmera treme | Yes `[RUGIDO]` | Not Started |
| Golpe Supremo carregando | Ataque gigante | Céu escurece, anel branco | Yes `[GOLPE SUPREMO]` | Not Started |
| Chamado do Fragmento no mapa | Fragmento apareceu | Feixe no céu + aviso grande | No | Designed |
| Som cristalino da esquiva perfeita | Esquiva perfeita | "PERFEITO!" + câmera lenta | No | Designed |
| Impacto negado | Seu golpe não valeu | Sem número de dano | No | Designed |
| Música do chefe muda | Fase 2 | Barra do chefe passa do marcador de 50% | No | Designed |

---

## Platform Accessibility API Integration

| Platform | API / Standard | Features Planned | Status | Notes |
|----------|---------------|-----------------|--------|-------|
| Roblox (todas) | `GuiService.ReducedMotionEnabled` | Liga o modo com pouco movimento | Not Started | Configuração do jogador no menu do Roblox |
| Roblox (todas) | `GuiService.PreferredTextSize` | Texto maior | Not Started | Não funciona com `TextScaled`; usar `AutomaticSize` e `TextWrapped` |
| Roblox (todas) | `GuiService.PreferredTransparency` | Painéis mais opacos | Not Started | Multiplicar `BackgroundTransparency` |
| Roblox (todas) | `AudioTextToSpeech` | Narração dos menus (substituto do leitor de tela) | Not Started | **A verificar**: suporte a português e uso no cliente. Lê o botão em foco e o resultado da Roleta |
| Leitor de tela do sistema | — | — | N/A | O Roblox não expõe a UI do jogo ao leitor de tela do sistema |

---

## Per-Feature Accessibility Matrix

| Sistema | Visual | Motor | Cognitivo | Auditivo | Fase |
|---|---|---|---|---|---|
| Combate | Aviso com hachura, modo daltônico, seta de ameaça | Trocar teclas, segurar M1, janela maior | Ajudas por jogador | Legenda de sons críticos | MVP |
| Habilidades Q/E/R | Área na forma real, cor de estilo daltônica | Mirar no mais perto | — | — | MVP |
| Roleta | Raridade com 3 sinais, clarões reduzidos | Um botão | Chances à mostra + Detalhes | Narração do resultado | MVP |
| Chefes | Anel seguro, ícone de fúria | — | Carga revisada no playtest | `[RUGIDO]`, `[GOLPE SUPREMO]` | MVP |
| Missões e NPC | Ícones com forma | — | Painel + seta, Ajuda | Falas em texto | MVP |
| HUD | Escala, texto maior, fundo opaco | Mover elementos (3 posições) | Fila de avisos, chat | — | MVP (mover: Vertical Slice se apertar) |
| Efeitos e sons | Pouco movimento, clarões | — | — | 7 volumes, mono | MVP |
| Controles de celular | — | Botões grandes e móveis | — | — | Vertical Slice |

---

## Accessibility Test Plan

| Teste | Como | Quando |
|---|---|---|
| Só cor | Simulador de daltonismo nas capturas do HUD, Poderes e luta de chefe | Cada história de UI |
| Texto | Capturas em 1280×720 e com `PreferredTextSize` Largest | Cada história de UI |
| Pouco movimento | Ligar no Roblox e conferir tremor 0 e telas com fade | História de Efeitos 002 |
| Trocar teclas | Jogar a 1ª missão do Duda só com teclas trocadas | Antes do Vertical Slice |
| Sem som | 5 playtesters com som desligado acham o anel seguro e esquivam do rugido | Playtest do Chefe |
| Ajudas | Playtester com ajudas ligadas termina a luta do chefe; sem ajudas o tempo não muda | Playtest do Chefe |

## Known Intentional Limitations

| Limitação | Por quê | Compensação |
|---|---|---|
| Sem pausa | Jogo online com outros jogadores | Praça segura, "Voltar para a praça" |
| Sem leitor de tela do sistema | O Roblox não expõe a UI | Narração própria com `AudioTextToSpeech` (a verificar) |
| Esquiva perfeita continua exigindo tempo | Pilar "Luta que exige mão" | Janela maior opcional; esquiva normal funciona sem perfeição |
| Ajudas desligadas na Prova do Despertar | Decisão do Renan: o Despertar é a prova de mão do pilar "Luta que exige mão" | Ajudas valem no resto do jogo, inclusive no chefe fora da Prova |
| Áudio mono pode não existir | Sem API de mono no Roblox | Se não der, sons críticos já têm sinal visual |

## Audit History

| Data | Quem | Resultado |
|---|---|---|
| 2026-12-09 | Claude (auditoria inicial no papel) | 1 lacuna "só cor" (fúria do chefe) |

## Open Questions

| Pergunta | Dono | Quando |
|---|---|---|
| `AudioTextToSpeech` fala português e roda no cliente? | Claude (testar no Studio) | Pré-produção |
| Dá para fazer áudio mono no Roblox? | Claude (testar no Studio) | Pré-produção |
| Suporte a controle (gamepad) no PC | Renan | Pré-produção |
