<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again? -->
<!-- Date: 2026-12-08 -->

# Concept Prototype Report: Despertar Multiverso — luta + roleta

> **Date**: 2026-12-08
> **Prototype Path**: Engine (Roblox Studio)
> **Concept File**: design/gdd/game-concept.md

---

## Hypothesis

"Se o jogador lutar contra inimigos com combo de M1, habilidades e esquiva, usando um poder que acabou de rolar, a luta vai parecer impactante e ele vai querer rolar de novo — saberemos se, em 10 minutos, ele usar a esquiva de propósito e pedir pra rolar outro poder sem ninguém mandar."

---

## Riskiest Assumption Tested

A luta ser gostosa por si só (a roleta é emoção garantida; se bater for sem graça, nada segura o jogador). Resultado: os controles e as habilidades responderam bem e o Renan quis seguir; o **impacto visual** não pôde ser julgado com efeitos provisórios.

---

## Approach

Dois scripts Luau (servidor e cliente) num Baseplate: 4 inimigos que reaparecem e avisam o ataque (ficam vermelhos), combo de 4 golpes, 3 habilidades por poder, esquiva com invencibilidade, roleta de Fragmentos com % visível. Depois virou um arquivo `.rbxlx` pronto e um projeto Rojo (`default.project.json`) com sincronização ao vivo.

**Path chosen:** Engine
**Reason for path:** a sensação de luta só pode ser testada no motor em que o jogo vai sair.

**Shortcuts taken (intentional):**
- Valores fixos no código, blocos neon no lugar de modelos, sem animações de personagem
- Sem salvar progresso, níveis, despertar, menus, celular ou compras
- Sons apenas embutidos do Studio
- Sem lag de rede real (teste local no Studio)

---

## Result

Iterações a partir do feedback do Renan durante o teste:
1. **Espírito Guardião** passou a atacar na direção do **mouse**, a dar o próprio combo e a ter mais alcance (fica flutuando atrás do jogador) — ideia do Renan.
2. **Q/E/R viraram 3 habilidades por poder**, a esquiva foi para o **Shift** e a roleta virou um **botão na tela** com animação de caça-níquel.
   - Espírito: Rajada, Soco Distante, Contra-ataque
   - Broca: Investida, Broca Ascendente, Broca Gigante

Respostas do debrief (palavras do Renan):
- **Hipótese:** "é difícil de responder sem os efeitos e os visuais, mas eu diria que sim."
- **Melhor momento:** "quando testei os comandos e as habilidades e tudo está respondendo corretamente como deve." Mais divertidas: "a rajada de socos do espírito e a broca ascendente".
- **Pior momento:** a Broca Ascendente "me parece meio estranha porque não consigo ver como ela funciona e nem hitbox".
- **Som da roleta:** "está muito alto e é um som meio desagradável" (trocado por um clique baixo; o jogo final precisa de som de roleta próprio e agradável).
- **Surpresa:** "não aconteceu nada inesperado".
- **Veredito:** "Seguir em frente, está tudo muito bom e funcionando, acho que só falta termos um pouquinho dos efeitos e modelos."

---

## Metrics

| Metric | Value |
|--------|-------|
| Path used | Engine (Roblox Studio) |
| Iterations to playable | 1 (rodou na primeira vez; mais 2 rodadas de mudanças de design) |
| Prototype duration | ~1 manhã (escrito durante a noite, testado e ajustado em ~1h) |
| Playtesters | 1 interno (o desenvolvedor), 0 externos |
| Feel assessment | Controles e habilidades respondem sem atraso; impacto visual não avaliado (efeitos provisórios); Broca Ascendente com área de acerto ilegível |
| Hypothesis verdict | PARTIALLY CONFIRMED (confirmada pelo jogador, com a ressalva dos visuais; sinais "esquiva de propósito" e "pedir pra rolar de novo" não foram medidos) |

---

## Recommendation: PROCEED

O Renan escolheu seguir: o núcleo (combo + habilidades + esquiva + roleta) responde bem e ele se divertiu com a Rajada e a Broca Ascendente. A evidência é de um único jogador, o próprio desenvolvedor, sem lag de rede e sem visuais; por isso o próximo marco de validação deve ter efeitos reais e testadores de fora.

---

## If Proceeding

- **Core tuning values discovered:** nenhum ajustado ainda; os valores do protótipo (M1 0,3s, combo de 4, esquiva 1,2s com 0,4s de invencibilidade, aviso do inimigo 0,6s) funcionaram como ponto de partida.
- **Assumptions confirmed:** combate em combo com habilidades em Q/E/R funciona no Roblox; a roleta com % visível encaixa no loop.
- **Assumptions disproved / changed:** os controles mudaram: roleta sai das teclas e vira botão; esquiva vai pro Shift; Q/E/R são 3 habilidades (o conceito previa "3 habilidades", agora com teclas fixas).
- **Emergent mechanics:** o **Espírito como lutador à distância** (dá o combo no lugar do corpo, mira no mouse) diferencia os estilos: Espírito = alcance, Broca = corpo a corpo e movimento.
- **Design rule learned:** toda habilidade precisa mostrar claramente a área que acerta (telegraph/hitbox legível).

**Next steps:**
1. `/design-review design/gdd/game-concept.md`
2. `/gate-check`
3. `/art-bible` (efeitos e modelos foram o que faltou)
4. `/map-systems`
5. `/design-system [mechanic]`

---

## Lessons Learned

- **What assumptions were broken by actually building this?** O controle ideal (Shift esquiva, botão de roleta, mira no mouse) só apareceu jogando.
- **What surprised us that didn't show up in the brainstorm?** O Espírito ser um lutador à distância e não só "um ser do seu lado".
- **What would we test differently next time?** Medir os sinais da hipótese (esquivas deliberadas, pedidos de rolar de novo), ter testadores de fora e simular latência.

---

> *Prototype code location: `prototypes/luta-roleta-concept/`*
> *This code is throwaway. Never refactor into production.*
