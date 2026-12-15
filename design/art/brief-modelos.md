# Brief de modelos 3D (proposta para aprovação)

> **Status**: Trilha A aprovada pelo Renan (2026-12-15); etapa 1 feita em código, falta a captura de tela no Studio
> **Base**: `design/art/art-bible.md` (seções 1 a 4), `design/gdd/catalogo-de-poderes.md`, `habilidades-qer.md`, `inimigos-e-ia.md`
> **Regra de nomes (Pilar 4)**: arquétipo com nome próprio. Nenhum nome, traje, pose, máscara ou visual de personagem oficial de anime, nem em prompt de IA.

## 1. O que precisa de modelo

O avatar do jogador continua sendo o avatar Roblox (decisão do GDD de Personagem). Entram em modelo:

| # | Modelo | Estilo / uso | Prioridade |
|---|---|---|---|
| 1 | **Espírito base** (corpo flutuante) | Espírito Guardião, os dois poderes | MVP |
| 2 | Variante **Punho** (`espirito_punho`) | ombros e punhos grandes, sem adereço | MVP |
| 3 | Variante **Tempo** (`espirito_tempo`) | mesmo corpo + anel de ponteiros/engrenagens nas costas | MVP |
| 4 | **Lâminas Suspensas** (6 a 8 peças pequenas) | Q do Guardião do Tempo | MVP |
| 5 | **Broca Espiral** (cone em espiral, placas, núcleo Neon) | `broca_espiral`, segurada no punho | MVP |
| 6 | **Broca Gigante** (a mesma forma, maior que o personagem) | R da Broca, momento clipável | MVP |
| 7 | **Núcleo Espiral** (disco/espiral menor) + Punho Foguete + Escudo Giratório | `broca_nucleo` | MVP |
| 8 | **Capanga, Arremessador, Brutamontes** | inimigos da Área 1 | MVP |
| 9 | Brutamontes Elite (mesmo modelo 1,3x + contorno dourado) e chefe da Área 1 | missões e chefe | depois |
| 10 | Formas **despertas** (Espírito com armadura, Broca com mais placas) | Despertar | depois |

Hoje tudo isso é bloco de teste. Raridade NÃO muda o modelo, só a cor da aura (art bible, Princípio 3).

## 2. Silhueta e cor (do art bible)

- **Espírito**: gota/curva. Torso largo, ombros largos, cauda afinando no lugar das pernas, flutua acima e atrás do ombro. Translúcido, turquesa `#22E3D0`. Rosto só com olhos, sem boca nem máscara que lembre alguém.
- **Broca**: triângulo e espiral. Cone com placas angulares sobrepostas, verde-esmeralda `#2BE36B`, núcleo Neon.
- **Perigo**: vermelho `#FF2A2A` só no aviso de ataque e no dano. Inimigos NÃO são vermelhos; usam cinza-azulado e marrom dessaturados, e o aviso vermelho é o que se destaca.
- **Insano**: Prisma Negro (`#100C18`, borda branca) só na aura, nunca no corpo do poder.
- **Despertar**: mesma silhueta, mais massa (escala 1,2x e mais camadas).
- **Teste obrigatório**: silhueta preta a 64 px identifica o estilo (Espírito x Broca x inimigo).

## 3. Escala e orçamento (pontos de partida, confirmar no celular)

Avatar R15 = cerca de 5 studs de altura.

| Modelo | Altura / tamanho | Triângulos (alvo) | Peças Neon visíveis |
|---|---|---|---|
| Espírito | cerca de 6 studs (maior que o avatar), flutua atrás/acima | até 3.000 (estimativa) | 2 (olhos); Tempo 4 (olhos + ponteiros) |
| Broca Espiral na mão | 4,7 studs de comprimento | até 1.500 | 1 |
| Broca Gigante | 14 studs (a mesma broca a 3x) | até 1.500 | 1 |
| Lâmina Suspensa | 1,5 stud cada | até 150 cada | 0 (brilho por material) |
| Capanga / Arremessador | 5,5 studs | até 1.500 | 0 |
| Brutamontes | 8 studs | até 2.500 | 0 |

Regras: 1 material e 1 textura de no máximo 512x512 por modelo; sem transparência em malha (só no Espírito, via Transparency da peça); máximo de 12 peças Neon visíveis ao mesmo tempo no celular; no máximo 4 Espíritos/Brocas de outros jogadores com detalhe total perto da câmera (os demais usam versão simples). Limite duro do Roblox por MeshPart é bem acima disso; os valores aqui são orçamento de desempenho.

## 4. Como produzir sem chave paga (duas trilhas)

**Trilha A, modelos em código (recomendada para começar).** Módulo `src/shared/Models/` que monta cada modelo com `Part`, `WedgePart` e `MeshPart` primitivos (cone, esfera, cunhas) e `Motor6D`, tudo em Luau, com cores e tamanhos lidos de `Config/Models.luau` (data-driven). Vantagens: custo zero, sem upload, versionado no Git, funciona com `rojo serve`, as animações do Espírito (flutuar, socar, entrar/sair) são feitas por código com tweens, e é fácil testar e ajustar o orçamento. Limite: visual geométrico/estilizado, sem detalhe orgânico.

**Trilha B, malhas geradas na Meshy (para o Espírito e os inimigos, se a Trilha A ficar simples demais).** A skill Meshy entra pelo navegador, sem chave de API. O plano gratuito tem créditos limitados (confirmo o saldo ao entrar). Fluxo: eu escrevo o prompt (só arquétipo, sem referência a personagem), gero imagem para você aprovar, gero a malha em low-poly (alvo da tabela), exporto GLB/FBX. **Você** importa pelo Asset Manager do Studio (Roblox exige upload pela sua conta) e me passa os IDs; eles entram em `Config/Models.luau`. O teste `multichip/` anterior mostrou que dá para gerar malha por script, mas organicidade de verdade só vem da Meshy.

**Entrada no código via Rojo**: Trilha A são arquivos `.luau` em `src/shared/Models/` (sincronizam sozinhos). Trilha B são `rbxassetid://` num arquivo de config (ou `.rbxm` exportado, que o Rojo também sincroniza). Em ambos, o servidor cria o modelo do poder e o cliente só o exibe, conforme o ADR de rede.

## 5. Plano em etapas (cada etapa vira PR pequeno; não toco em combate/roleta)

1. **Etapa 1**: `Config/Models.luau` + fábrica de modelos em código para Espírito, Broca Espiral, Broca Gigante e Lâminas, com captura de tela no Studio. Evidência em `production/qa/evidence/`.
2. **Etapa 2**: Capanga, Arremessador e Brutamontes em código, e teste de silhueta a 64 px.
3. **Etapa 3**: decidir com você se a Trilha B vale para o Espírito e inimigos; se sim, gero na Meshy e você faz o upload.
4. **Etapa 4**: formas despertas e Núcleo Espiral.

## 6. Decisões que preciso de você

1. Começar pela **Trilha A** (código) e decidir a Meshy depois de ver o resultado?
2. O rosto do Espírito: só **olhos brilhantes** (sem boca)? 
3. Inimigos: tom **cinza-azulado/marrom** dessaturado, sem vermelho. OK?
