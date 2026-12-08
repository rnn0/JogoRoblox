# Architecture Review Report

Date: 2026-12-08
Mode: full
Workflow: standard
Engine: Roblox (live, referência fixada em 2026-12-08)
GDDs Reviewed: 16 (sistemas MVP do systems-index) + systems-index
ADRs Reviewed: 6 (ADR-0001 a ADR-0006, todos Accepted)

Freshness check: RECEIPT: NONE (primeira revisão de arquitetura do projeto).
Observação: a skill não pôde rodar os comandos de shell embutidos nela nesta sessão
(pasta não confiável); os scripts `adr-dep-graph.sh` e `adr-status.sh` foram rodados
à mão. Decisão do Renan (2026-12-08, card): salvar e fechar as lacunas (ADR-0007 e revisão do ADR-0001).

Reviewed-Content-Hash: docs/architecture/adr-0001-acerto-e-esquiva-com-latencia.md 4619c271a8fd5494a03aca084c32a4966678cf2b
Reviewed-Content-Hash: docs/architecture/adr-0002-salvamento-do-jogador.md b91c9a0280baaf037889b1bb73c9c3e5bbb7fd64
Reviewed-Content-Hash: docs/architecture/adr-0003-remotes-e-validacao.md fbfdd2ee9519fa378a6299d19df8289ea89d6650
Reviewed-Content-Hash: docs/architecture/adr-0004-autoridade-do-movimento.md e340089c619142ecdb3dc8a2450d4dd7e806c8f2
Reviewed-Content-Hash: docs/architecture/adr-0005-orcamento-do-servidor.md caea81bf5150c1e9bb6c1dc3072cefce35d567b5
Reviewed-Content-Hash: docs/architecture/adr-0006-organizacao-do-codigo-e-testes.md 2b3e6052b7f0a9608af2fc3487deb861dc9f8a4a
Reviewed-Content-Hash: design/gdd/area-1-e-mundo.md 351baebfc4ee7f0ac28126fcd7fab2d2b8306ae2
Reviewed-Content-Hash: design/gdd/catalogo-de-poderes.md 4ac3b8d73c27b7dea61f1cf9c9a239457b4b0b18
Reviewed-Content-Hash: design/gdd/chefes.md 30334cc85a395b23fcb483cf0f08557aa51663ab
Reviewed-Content-Hash: design/gdd/combate.md b2d02a62ea6df1c6901173051f3d3ccda601f7e4
Reviewed-Content-Hash: design/gdd/dados-do-jogador.md ec11e1e41beb288cac3b32a38d525ba5d37661d7
Reviewed-Content-Hash: design/gdd/economia.md 7ef2adc2fab246a6c9154081bf5ddba0d1179864
Reviewed-Content-Hash: design/gdd/efeitos-e-sons.md 5e5c1c7a581ea825067fc2f6a5066e2d9fd0a3d5
Reviewed-Content-Hash: design/gdd/game-concept.md 4d23322ea74840b21338688ead0590ba487447ed
Reviewed-Content-Hash: design/gdd/gdd-cross-review-2026-12-08.md ccdec4b3652a5cf9d89026d2e5e2386408177610
Reviewed-Content-Hash: design/gdd/habilidades-qer.md bad9b0adb3c950cecfcea129af8d1f0a3e87e056
Reviewed-Content-Hash: design/gdd/hud-e-interface.md 629e6732ba5085544c13ab0a6309c1bc2e093249
Reviewed-Content-Hash: design/gdd/inimigos-e-ia.md 4c7b1805b089ad6b94a2a4115a7e209107aa6166
Reviewed-Content-Hash: design/gdd/missoes-e-npc.md 900f298dd35caac89554f0d6e529f51bad904f0c
Reviewed-Content-Hash: design/gdd/nivel-e-espacos.md a6a5ae66b121f5577be0c36d7d4f559712ec65ba
Reviewed-Content-Hash: design/gdd/personagem-e-controles.md 125444dafc997f8d69374222de9935b27564ebb5
Reviewed-Content-Hash: design/gdd/rede-e-validacao.md a7f953f92e5d145215fc89273fea92a634817f5c
Reviewed-Content-Hash: design/gdd/roleta-de-fragmentos.md f9a9634ab440e1e288c39142f132165134ea20f0
Reviewed-Content-Hash: design/gdd/systems-index.md 33866c1613f44d3439bcc7c1c92d1dce14c8f6b3
Reviewed-Content-Hash: design/gdd/treino-e-despertar.md a0a138a66bffae6ca5a95b5b83cae13bd12b921e
Reviewed-Content-Hash: docs/architecture/tr-registry.yaml a40e1ef3b40d52c26afe0e3cc3a43db15ca3d14c
Reviewed-Content-Hash: docs/engine-reference/roblox/VERSION.md acdce364b58544a3500e5f2c0e7ed2f78e22d0b5
Reviewed-Content-Hash: docs/engine-reference/roblox/current-best-practices.md 69fd97ed3bccb67e7bd90acf4a5194ee65d968df
Reviewed-Content-Hash: project.yaml 4fd0784f224fe8a578e19e053753ba4260257699
Reviewed-Content-Hash: .claude/docs/technical-preferences.md 405658044f5eea733789e232808d963416897112
Reviewed-Content-Hash: .claude/skills/architecture-review/SKILL.md 8c1dd9d6f27f396e3b769b939de27d780d7c486a
Reviewed-Content-Hash: .claude/skills/architecture-review/references/1-load.md 9a65759ebdbb2cb1f9744775bfed18cb25e76347
Reviewed-Content-Hash: .claude/skills/architecture-review/references/2-extract-requirements.md d08ea0b0e9ab9760b0d8bfe0cd9115f0bc40f8e2
Reviewed-Content-Hash: .claude/skills/architecture-review/references/3-traceability.md bb7b6b65c5e5e5b8869fa692413aa831615dede7
Reviewed-Content-Hash: .claude/skills/architecture-review/references/4-conflicts.md 0d30f8173b23248a32523a365b606dd1ce9642ab
Reviewed-Content-Hash: .claude/skills/architecture-review/references/5-engine.md 9a0de3ccca214e473e9433450462e0c6e57f9de2
Reviewed-Content-Hash: .claude/skills/architecture-review/references/6-document-coverage.md dcce78482ec2ce60048989b6f9d1f797dd0a9a0e
Reviewed-Content-Hash: .claude/skills/architecture-review/references/7-report.md a43e17378df952791974dab5f10d7a98c16156fe
Reviewed-Content-Hash: .claude/skills/architecture-review/references/8-write.md bf6d8946fc7b9e19eda7f65503a5c8f593a0d2b1
Reviewed-Content-Hash: .claude/skills/architecture-review/references/9-handoff.md ade419da14b200ae3bc8d00ed3f2c04707a6275b
Reviewed-Content-Hash: .claude/skills/architecture-review/references/lens-engine.md d7770f2737d185cf51a338aaf550fa01b773fb07

---

## Traceability Summary

Total requirements: 54
✅ Covered (ADR Accepted): 38
⚠️ Partial: 11
❌ Gaps: 5 (2 deles são do Vertical Slice)

O registro `docs/architecture/tr-registry.yaml` estava vazio (`requirements: []`); esta revisão registrou os 54 IDs abaixo.

## Traceability Matrix

| Requirement ID | GDD | Requirement | ADR Coverage | Status |
|---|---|---|---|---|
| TR-catalog-001 | catalogo-de-poderes | Catálogo em dados, carregado pelo servidor; cliente recebe cópia só para exibir | ADR-0006 (Config/Catalog em shared), ADR-0003 (`V.idIn`) | ⚠️ falta como o catálogo é carregado e validado ao ligar |
| TR-catalog-002 | catalogo-de-poderes | Ids nunca mudam nem são apagados; save guarda só ids | ADR-0002 (validação guarda ids desconhecidos) | ✅ |
| TR-data-001 | dados-do-jogador | Trava de sessão, nada se perde nem duplica | ADR-0002 | ✅ |
| TR-data-002 | dados-do-jogador | Gasto e prêmio na mesma gravação | ADR-0002 (`applyRoll`) | ✅ |
| TR-data-003 | dados-do-jogador | Versão do formato, migrações, somente leitura | ADR-0002 | ✅ |
| TR-data-004 | dados-do-jogador | Só o servidor muda dados; cliente recebe cópia | ADR-0002, ADR-0003 | ✅ |
| TR-data-005 | dados-do-jogador | Testes com armazenamento falso | ADR-0006 | ✅ |
| TR-data-006 | dados-do-jogador | Compras com Robux idempotentes (VS) | ADR-0002 §6 (guia) | ⚠️ ADR da Loja fica para o VS |
| TR-net-001 | rede-e-validacao | Frequência → formato → estado → regra | ADR-0003 | ✅ |
| TR-net-002 | rede-e-validacao | Sem RemoteFunction; State/Result/Fx | ADR-0003 | ✅ |
| TR-net-003 | rede-e-validacao | Suspeita e kick; erro honesto não pune | ADR-0003 | ✅ |
| TR-net-004 | rede-e-validacao | Recargas no relógio do servidor | ADR-0003 | ✅ |
| TR-net-005 | rede-e-validacao | Checagem de movimento horizontal e vertical | ADR-0004 | ✅ |
| TR-net-006 | rede-e-validacao | Compensação de atraso | ADR-0001 | ✅ |
| TR-char-001 | personagem-e-controles | Esquiva justa com ping | ADR-0001 | ✅ |
| TR-char-002 | personagem-e-controles | Esquiva/avanço no cliente com folga do servidor | ADR-0004 | ✅ |
| TR-char-003 | personagem-e-controles | Estados do jogador (Atordoado 30%, Morto, Menu, Preparando) valem no servidor | ADR-0003 (`isAlive`), ADR-0004 (Knockback) | ⚠️ ninguém decide onde esse estado mora nem como o atordoado é aplicado num personagem do cliente |
| TR-world-001 | area-1-e-mundo | 16 jogadores, inimigos ativos limitados | ADR-0005 | ✅ |
| TR-world-002 | area-1-e-mundo | Mapa no Studio, separado do código | ADR-0006 | ✅ |
| TR-world-003 | area-1-e-mundo | Quem cai no mar volta à orla em 2 s | ADR-0004 (sem água funda; `killY`) | ⚠️ ver GDD Revision Flags |
| TR-world-004 | area-1-e-mundo | Streaming desligado no MVP, ligado no VS | ADR-0001 (regra do `StreamingTargetRadius`) | ✅ |
| TR-combat-001 | combate | Acerto no servidor a partir da origem aceita | ADR-0001 | ✅ |
| TR-combat-002 | combate | Aviso inimigo e decisão no fim do aviso | ADR-0001 | ✅ |
| TR-combat-003 | combate | Linha de visão | ADR-0001 | ✅ |
| TR-combat-004 | combate | Vida, regeneração e morte de jogadores e inimigos no servidor | — | ❌ GAP |
| TR-combat-005 | combate | Crédito do abate (10%) e evento de abate para Economia/Missões/Treino | — | ❌ GAP |
| TR-combat-006 | combate | Crítico sorteado no servidor por acerto | ADR-0003 (servidor decide) | ⚠️ fonte de aleatoriedade não decidida |
| TR-abil-001 | habilidades-qer | Projéteis simulados no servidor | ADR-0001, ADR-0005 | ✅ |
| TR-abil-002 | habilidades-qer | Avanços acertam no caminho e dão folga | ADR-0004 | ✅ |
| TR-abil-003 | habilidades-qer | Congelado/Lento pausam ou desaceleram o aviso do inimigo | ADR-0001 (aviso com `TelegraphEndsAt` fixo) | ⚠️ conflita com o modelo de aviso (ver abaixo) |
| TR-abil-004 | habilidades-qer | Escudo reduz dano; contra-ataque usa o tempo da esquiva | ADR-0001 (contra-ataque) | ⚠️ escudo depende do TR-combat-004 |
| TR-enemy-001 | inimigos-e-ia | Inimigos com física do servidor | ADR-0001, ADR-0005 | ✅ |
| TR-enemy-002 | inimigos-e-ia | Dormir, pensar a cada 0,2 s, máx. 60 acordados | ADR-0005 | ✅ |
| TR-enemy-003 | inimigos-e-ia | Busca de caminho limitada | ADR-0005 | ✅ |
| TR-roll-001 | roleta-de-fragmentos | Sorteio, garantia e poção só no servidor | ADR-0003 (servidor decide) | ⚠️ fonte de aleatoriedade e semente nos testes |
| TR-roll-002 | roleta-de-fragmentos | Chances mostradas = dado do servidor | ADR-0006 (Config compartilhada), ADR-0003 | ✅ |
| TR-roll-003 | roleta-de-fragmentos | Fragmento gasto + poder novo na mesma gravação | ADR-0002 | ✅ |
| TR-roll-004 | roleta-de-fragmentos | Avisos no chat para o servidor inteiro / quem está perto | — | ❌ GAP |
| TR-roll-005 | roleta-de-fragmentos | Itens aleatórios pagos conforme a política do jogador (VS) | — | ❌ GAP (Vertical Slice, ADR da Loja) |
| TR-boss-001 | chefes | Chefe do servidor, vida escala com jogadores | ADR-0001, ADR-0005 | ✅ |
| TR-boss-002 | chefes | Rugido empurra jogadores 6 studs | ADR-0004 | ✅ |
| TR-level-001 | nivel-e-espacos | Nível, XP e espaços mudados só pelo servidor | ADR-0002 | ✅ |
| TR-train-001 | treino-e-despertar | Maestria por powerId; Despertar no servidor | ADR-0002 | ✅ |
| TR-quest-001 | missoes-e-npc | Progresso contado no servidor; distância conferida | ADR-0003, ADR-0004 | ✅ |
| TR-quest-002 | missoes-e-npc | Itens de Coletar só para um jogador | — | ⚠️ sem decisão sobre objetos do mundo por jogador |
| TR-econ-001 | economia | Limites diários à meia-noite de Brasília; poções de 15 min | ADR-0002 (datas em `os.time()`) | ❌ GAP (fuso e fonte de tempo) |
| TR-econ-002 | economia | Fragmento no mapa: primeiro a completar leva | ADR-0003 | ✅ |
| TR-econ-003 | economia | Tabelas em dados lidos pelo servidor | ADR-0006 | ✅ |
| TR-fx-001 | efeitos-e-sons | Fx não confiável, compacto, por distância | ADR-0003, ADR-0005 | ✅ |
| TR-fx-002 | efeitos-e-sons | Pool de efeitos e corte por prioridade no cliente | ADR-0006 (só a pasta `Fx/`) | ⚠️ |
| TR-fx-003 | efeitos-e-sons | Som de impacto só com confirmação | ADR-0003 | ✅ |
| TR-hud-001 | hud-e-interface | UI só no cliente; ações são pedidos | ADR-0003 | ✅ |
| TR-hud-002 | hud-e-interface | Organização do cliente (State, desfazer previsão, fila de avisos) | ADR-0006 (só pastas) | ⚠️ |
| TR-hud-003 | hud-e-interface | Opções de acessibilidade salvas | ADR-0002 | ✅ |

Contagem: ✅ 38 · ⚠️ 11 · ❌ 5 = 54.

## Coverage Gaps (no ADR exists)

- ❌ TR-combat-004 / TR-combat-005 — Combate: onde a vida mora (atributo próprio ou `Humanoid.Health`), regeneração, morte e renascimento, crédito do abate e o evento de abate que Economia, Missões e Treino escutam. Domínio: Core. Risco de engine: MEDIUM (personagem do jogador é do cliente; `Humanoid.Health` replica do servidor, mas o estado Atordoado e a velocidade precisam de um caminho decidido). Sugestão: `/architecture-decision vida-dano-e-abate` (ADR-0007). Também fecha TR-char-003, TR-abil-004 e TR-combat-006.
- ❌ TR-roll-004 — Avisos no chat (Insano para o servidor, Lendário perto, Despertar, chefe renascendo). Domínio: UI/Rede. Risco: LOW. Nota de engine (*unverified*, não está na referência): `TextChannel:DisplaySystemMessage` roda só no cliente, então o servidor precisa de um canal para pedir o aviso. Pode entrar como seção pequena no ADR-0007 ou no ADR-0003 revisado.
- ❌ TR-econ-001 — Relógio do dia (Brasília, UTC−3 sem horário de verão) para limites diários e tempo das poções entre sessões. Risco: LOW. Pode entrar no ADR-0007 ou numa regra do manifesto de controle.
- ❌ TR-roll-005 — `PolicyService` para itens aleatórios pagos. Vertical Slice: vai no ADR da Loja. Não bloqueia o MVP.

## Cross-ADR Conflicts

Nenhum conflito que impeça implementar. Pontos pequenos:

1. **Caminhos antigos no texto do ADR-0001 e do ADR-0002** (`ReplicatedStorage/Config/LagComp`; `PlayerData` em "ServerStorage"). O ADR-0006 já diz explicitamente que os novos caminhos valem. Ação: o manifesto de controle deve usar os caminhos do ADR-0006.
2. **Relógio do `PlayerData`**: o ADR-0001 diz "`os.clock` só para medir desempenho"; o ADR-0002 injeta `os.clock` como relógio do `PlayerData` (para o `minWriteGap`). A regra do ADR-0001 fala de tempo de combate, então não há quebra real; deixar isso claro no manifesto.
3. **Testes no CI**: o ADR-0006 deixa os testes de unidade fora do GitHub até o Vertical Slice, enquanto o padrão do projeto pede testes como trava no CI. É uma exceção aceita e registrada no ADR; reavaliar no Vertical Slice.

## ADR Dependency Order

Saída de `adr-dep-graph.sh`: 6 ADRs, 13 ligações, sem ciclo, sem seção de dependência vazia.

1. ADR-0001 Acerto e esquiva com latência (Foundation, sem dependências)
2. ADR-0002 Salvamento do jogador (depende de 0001)
3. ADR-0003 Remotes e validação (depende de 0001, 0002)
4. ADR-0004 Autoridade do movimento (depende de 0001, 0003)
5. ADR-0005 Orçamento do servidor (depende de 0001, 0003, 0004)
6. ADR-0006 Organização do código e testes (depende de 0001–0005)

Todos Accepted; nenhuma dependência pendente.

## GDD Revision Flags

| GDD | Suposição | Realidade (ADR) | Ação |
|---|---|---|---|
| habilidades-qer.md (regra 9) e inimigos-e-ia.md | Congelado pausa o aviso do inimigo e continua do mesmo ponto; Lento e o chefe desaceleram o aviso | ADR-0001: o aviso é desenhado a partir de `TelegraphEndsAt` (hora fixa do servidor) e a decisão do golpe fica agendada para `T + grace` | Revisar o **ADR-0001** (não o GDD): ao congelar ou desacelerar, o servidor regrava `TelegraphEndsAt` (e marca pausa), e reagenda a decisão do golpe |
| area-1-e-mundo.md (regra 11) | Existe mar; quem cai volta à orla em 2 s | ADR-0004: "sem água funda no MVP"; nadar subindo seria lido como voo | Esclarecer no GDD que o mar é uma zona de resgate (o servidor teleporta com `MovementGuard:reset`) e não dá para nadar; ou uma regra no ADR-0004 |

## Engine Compatibility Issues

Engine: Roblox (live, 2026-12-08). ADRs com seção Engine Compatibility: 6 / 6.
Nenhum usa API depois do corte de conhecimento; todos citam a mesma data.

- Deprecated API check: **NOT ASSESSED em parte** — `docs/engine-reference/roblox/` só tem `VERSION.md` e `current-best-practices.md`; não há `deprecated-apis.md` nem `breaking-changes.md`. Pela leitura, o ADR-0004 já evita `BodyVelocity` (antigo) e o ADR-0002 usa ProfileStore em vez do ProfileService.
- Verificações pendentes já registradas nos ADRs: `PivotTo` do servidor num personagem do cliente (ADR-0004), unidades do `Stats` (ADR-0005), erro do `GetServerTimeNow` e `interpAllowance` (ADR-0001), teste de salvamento entre servidores (ADR-0002).

### Engine Specialist Findings

- ADR-0005: 60 inimigos com `Humanoid` e animação no servidor é o maior risco de CPU; o ADR já tem saída (desligar estados, animar no cliente se o teste de carga pedir). Mantido. (referência: current-best-practices.md / ADR-0005)
- ADR-0001 + ADR-0005: `SetNetworkOwner(nil)` ao acordar, depois de desancorar, está correto e consistente entre os dois. Mantido.
- ADR-0004: depende do `PivotTo` no servidor chegar ao dono do personagem; está listado como verificação. Mantido. (*unverified* na referência)
- Avisos no chat: ver TR-roll-004 (*unverified*).

## Architecture Document Coverage

**NOT ASSESSED — não existe `docs/architecture/architecture.md`.** No modo `standard`
esse documento é esperado (`/create-architecture`). Os ADRs cobrem a base técnica,
mas não há um mapa único das camadas, do fluxo de dados entre os 16 sistemas e das
fronteiras entre eles.

---

## Verdict: CONCERNS

Base sólida: os 6 ADRs são consistentes entre si, todos aceitos, sem ciclo e sem API
duvidosa. Preocupações: 2 lacunas no Core (vida/dano/abate), o modelo de aviso do
ADR-0001 não prevê Congelar/Lento, 3 lacunas pequenas, e o documento de arquitetura
não existe.

### Required ADRs (ordem sugerida)

1. **ADR-0007 Vida, dano, estados do jogador e evento de abate** (Core) — fecha TR-combat-004/005/006, TR-char-003, TR-abil-004; pode incluir avisos no chat (TR-roll-004) e relógio do dia (TR-econ-001).
2. **Revisão do ADR-0001**: Congelado/Lento no aviso do inimigo (TR-abil-003).
3. (Opcional antes das histórias) `/create-architecture` para o mapa geral.
4. (Vertical Slice) ADR da Loja e monetização (TR-data-006, TR-roll-005).

### Pre-gate checklist (Phase 9)

- ❌ `tests/unit/` e `tests/integration/` — `/test-setup`
- ❌ `.github/workflows/tests.yml` — `/test-setup` (ADR-0006 já define o CI)
- ❌ `design/accessibility-requirements.md` — `/ux-design`
- ❌ `design/ux/interaction-patterns.md` — `/ux-design`
