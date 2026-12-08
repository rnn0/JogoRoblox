## Cross-GDD Review Report
Date: 2026-12-08
GDDs Reviewed: 16 of 16 present
Not read: none
Focus: full (consistency + design theory + scenarios)
Review mode: lean (single session, no specialist agents; see note at the end)
Systems Covered: Catálogo de poderes, Dados do jogador, Rede e validação, Personagem e controles, Área 1 e mundo, Combate, Habilidades Q/E/R, Inimigos e IA, Roleta de Fragmentos, Economia, Nível e espaços, Treino e Despertar, Chefes, Missões e NPC, Efeitos e sons, HUD e interface
Baseline: `design/gdd/game-concept.md` (pilares e anti-pilares), `design/art/art-bible.md`. O registro `design/registry/entities.yaml` está vazio, então os valores foram cruzados GDD contra GDD.

---

### Consistency Issues

#### Blocking (must resolve before architecture begins)

Todos os itens abaixo foram encontrados e **corrigidos nesta revisão** (correções factuais, sem mudar design). Ficam listados para o histórico.

🔴 C-01 Chances da roleta com poção (roleta-de-fragmentos.md fórmulas 1 e 2) — **resolvido**
A fórmula 1 normalizava os pesos (Comum ≈ 52,6% com poção) e a fórmula 2 dava o resto à Comum (50,5%). A % mostrada é exigência do Roblox; as duas agora dão o mesmo número.

🔴 C-02 Maestria por cópia × por powerId (roleta-de-fragmentos.md regras 13–14 × treino-e-despertar.md regra 1, dados-do-jogador.md) — **resolvido**
A Roleta falava em "Broca Comum treinada e Broca Lendária nova" e em liberar poder "com Despertar". A maestria e o Despertar são do powerId.

🔴 C-03 Trocar poder em combate (hud-e-interface.md regra 7 × nivel-e-espacos.md regra 6) — **resolvido**
O HUD proibia "trocar poder" em combate; Nível manda trocar com 1/2/3 no meio da luta. Agora só mudar o que está equipado é proibido em combate.

🔴 C-04 Roleta em combate (personagem-e-controles.md × hud-e-interface.md, area-1-e-mundo.md, roleta-de-fragmentos.md) — **resolvido**
Personagem deixava abrir a roleta no meio do combo; HUD e Área 1 proíbem. Alinhado ao HUD, e o servidor da Roleta confere "fora de combate".

🔴 C-05 Postura do chefe (combate.md Tuning Knobs × chefes.md) — **resolvido**
20% / 5% por s em Combate contra 15% / 1% por s em Chefes. Combate agora aponta para Chefes.

🔴 C-06 XP de maestria de missão × regra anti-AFK (treino-e-despertar.md regra 2 × missoes-e-npc.md regra 5) — **resolvido**
Treino exigia dano nos últimos 10 s para qualquer XP; Missões dá XP na entrega, na praça. A regra anti-AFK agora vale para XP de abate.

🔴 C-07 Fragmento do onboarding em dobro (missoes-e-npc.md regra 7 × dados-do-jogador.md regra 9, economia.md regra 6) — **resolvido**
O registro novo já começa com 1 Fragmento e a missão de boas-vindas "dava" outro. Agora o Mestre só apresenta o que o jogador já tem.

🔴 C-08 Praça segura (area-1-e-mundo.md regra 3 e teste × inimigos-e-ia.md leashRange 80) — **resolvido**
Os 90 studs eram medidos do centro de uma praça de 110 × 110; inimigos entrariam na praça. Agora a medida é da borda.

🔴 C-09 Canais de rede faltando (rede-e-validacao.md × economia.md, treino-e-despertar.md, roleta-de-fragmentos.md, missoes-e-npc.md, nivel-e-espacos.md) — **resolvido**
Não havia remote para comprar no Mercador, despertar, liberar, usar poção, desistir de missão nem trocar o poder ativo. Adicionados com limitador.

🔴 C-10 Fila de entrada Shift + Q (personagem-e-controles.md Edge Cases e teste × regra 4) — **resolvido**
O caso de borda e o teste descreviam o Q saindo depois da esquiva, o que a regra 4 não permite (fila 0,15 s; esquiva 0,22 s). Alinhados à regra 4.

#### Warnings (should resolve, but won't block)

⚠️ W-01 Referências velhas — **resolvido.** Catálogo, Treino, Área 1 e outros diziam que GDDs irmãos "ainda não existiam" e mantinham perguntas já respondidas (awakenMult, poder repetido, mundo da Área 1, custo do Despertar, valor de Liberar, levelCap).
⚠️ W-02 Valores divergentes pequenos — **resolvido.** baseDamage mínimo 5 × Escudo Giratório 4; faixas de hits e recarga não cobriam o Tempo Parado; vida no nível 50 × levelCap 20; chefe "~80 s" × fórmula "~115 s"; "Combate fórmula 6"; Rajada com 6 × 8 acertos; confirmação de Liberar em Épico × Lendário; `awakened` sim/não × número; MultiChips/h sem o +50% das missões (4.560 → 4.740).
⚠️ W-03 Distância de fala com NPC — **resolvido (esclarecido).** Aviso "F" a 8 studs (cliente) e aceite a 12 (servidor) agora estão explicados como folga de atraso.
⚠️ W-04 Coluna Depends On do índice — **resolvido.** Atualizada para as dependências que cada GDD declara; dois pares que formariam ciclo (Combate ↔ Nível/Treino, Chefes ↔ Treino) ficam explicados em Circular Dependencies.

---

### Game Design Issues

#### Blocking

Nenhum.

#### Warnings

⚠️ D-01 Poção de XP sem limite vira a escolha óbvia (economia.md regra 7; nivel-e-espacos.md fórmula 3; treino-e-despertar.md fórmula 3)
800 MultiChips por 15 min: manter uma sempre ativa custa ~3.200/h de ~4.740/h ganhos e dobra o XP de nível e de maestria. Todas as metas de tempo (2º espaço em ~2,8 h, Despertar em 3–6 h) caem pela metade para quem faz isso. **Decisão enviada ao Renan** (recomendado: limite de 2 por dia, igual à Poção de sorte).

⚠️ D-02 Kit parcial no começo (treino-e-despertar.md regra 4 × catalogo-de-poderes.md fórmula 3 × combate.md fórmula 4)
Se E e R abrem com a maestria (cartão de decisão ainda aberto), um poder novo luta com ~29/s em vez de ~40/s: o Capanga leva ~4 s em vez de 3 s. Não quebra nada, mas o orçamento de dano e o alvo de 3 s precisam dizer se valem para o kit completo ou para o começo. Resolver junto com o cartão.

⚠️ D-03 Estilo de longe × de perto (habilidades-qer.md)
Espírito bate a 7 studs, Broca a 4, com dano total quase igual (39,8 × 40,0/s). Longe é mais seguro pelo mesmo dano: risco de estratégia dominante. A Broca tem avanço, lançamento e escudo como compensação; medir no playtest (tempo de vida e escolha de poder por estilo).

⚠️ D-04 Broca sem Fragmento de mundo no MVP (area-1-e-mundo.md × economia.md)
Só existe o mundo do Espírito, então quem quer um poder da Broca só tem o Fragmento de Poder (50%). Aceitável no MVP; registrar para a Área 2.

⚠️ D-05 MultiChips sem saída de longo prazo (economia.md)
Depois de despertar os 4 poderes, só a loja com limite por dia gasta MultiChips. Ok no MVP (sem troca, sem inflação de mercado); rever no Vertical Slice com a loja rotativa.

⚠️ D-06 Área 1 fica fácil no fim (inimigos-e-ia.md × nivel-e-espacos.md)
Inimigos não escalam dentro da Área 1; nos níveis 15–20 o jogador tem 212–252 de vida e até 1,875× de dano. Aceitável com levelCap 20 e a Área 2 no Alpha.

**Checagens sem problema:**
- 3a Progressão: o loop principal é "lutar → Fragmentos → rolar → treinar → despertar". Nível (espaços) e maestria (habilidades, Despertar) andam juntos com o mesmo XP; não competem.
- 3b Atenção: na luta o jogador cuida de M1, Q/E/R, esquiva e (depois do nível 10) a troca 1/2/3. Missão e roleta ficam fora da luta (roleta bloqueada em combate). Dentro do limite de 3–4 sistemas ativos.
- 3f Pilares: todo GDD cita um pilar. Anti-pilares respeitados: sem pay-to-win (tudo se ganha jogando; poção de sorte fraca), sem nome oficial de anime (arquétipos e nomes próprios), no máximo 2 estilos, sem AFK farm (crédito de 10%, dano nos últimos 10 s, Fragmento do mapa exige luta).
- Pilar 2 conferido nos números: Comum desperto 1,50 > Insano sem despertar 1,25.
- 3g Fantasia: todos os sistemas reforçam "meu poder, treinado por mim". Player Fantasy não está escrito em nenhum GDD (opcional no nível standard).

---

### Cross-System Scenario Issues

Scenarios walked: 5
1. Primeira sessão: entrar → boas-vindas → rolar → 1ª missão do Duda
2. Rolar um Insano e cair a conexão
3. Abate de Capanga que sobe nível, abre o E e fecha uma missão
4. Prova do Despertar em grupo contra O Colosso
5. Fragmento no mapa aparece durante uma luta

#### Blockers
Nenhum restante. Dois foram achados e corrigidos (C-06 no cenário 3, C-07 no cenário 1).

#### Warnings
⚠️ Cenário 4 — Chefes, Combate, Treino, Missões, Economia: o abate do Colosso pode pagar ao mesmo tempo a recompensa do chefe (500 MultiChips, 300 XP, Fragmento a cada 20 min), a missão 4 do Aldo e a Prova. É intencional (marco da história), mas some ~1 Fragmento extra na hora em que isso acontece; a Economia já conta o ritmo mais alto das primeiras horas.

#### Info
ℹ️ Cenário 2 — Roleta, Dados, Rede: o resultado é gravado antes de ir ao cliente; com falha de gravação o cliente vê "salvando..." (Roleta, Edge Cases). Coerente.
ℹ️ Cenário 3 — Nível, Treino, HUD: subir de nível e abrir o E no mesmo abate geram dois avisos de prioridade 4; a fila do HUD mostra um de cada vez. Coerente.
ℹ️ Cenário 5 — Economia, HUD, Combate: pegar o Fragmento leva 1,5 s e levar dano interrompe; em luta, o aviso grande entra na fila com prioridade 2. Coerente.

---

### GDDs Flagged for Revision

Nenhum fica marcado: as inconsistências foram corrigidas nesta revisão (logs em `design/gdd/reviews/`). As decisões D-01 e D-02 são do Renan e mudam números em economia.md, treino-e-despertar.md e catalogo-de-poderes.md quando forem tomadas.

| GDD | Reason | Type | Priority |
|-----|--------|------|----------|
| economia.md | Poção de XP sem limite (D-01), espera decisão | Design Theory | Warning |
| treino-e-despertar.md, catalogo-de-poderes.md | Kit parcial e orçamento de dano (D-02), espera decisão | Design Theory | Warning |

---

### Verdict: CONCERNS

Nenhum bloqueio restante; ficam os avisos D-01 a D-06, dois deles com decisão do Renan pendente.

*Nota sobre o modo:* revisão em modo lean, numa sessão só. As fases 2 e 3 do skill (consistência e teoria de design) foram feitas aqui mesmo, sem agentes especialistas; nenhuma fase deixou de rodar.
