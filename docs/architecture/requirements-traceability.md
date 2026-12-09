# Architecture Traceability Index
Last Updated: 2026-12-08
Engine: Roblox (live, 2026-12-08)

## Coverage Summary
- Total requirements: 54
- Covered: 49 (91%)
- Partial: 4 (TR-catalog-001, TR-data-006, TR-fx-002, TR-hud-002)
- Gaps: 1 (TR-roll-005, Vertical Slice)

> Atualizado em 2026-12-08 depois do ADR-0007 (Accepted): 11 requisitos passaram para ✅.

## Full Matrix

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
| TR-char-003 | personagem-e-controles | Estados do jogador (Atordoado 30%, Morto, Menu, Preparando) valem no servidor | ADR-0003 (`isAlive`), ADR-0004 (Knockback), ADR-0007 | ✅ |
| TR-world-001 | area-1-e-mundo | 16 jogadores, inimigos ativos limitados | ADR-0005 | ✅ |
| TR-world-002 | area-1-e-mundo | Mapa no Studio, separado do código | ADR-0006 | ✅ |
| TR-world-003 | area-1-e-mundo | Quem cai no mar volta à orla em 2 s | ADR-0004 (sem água funda; `killY`), ADR-0007 | ✅ |
| TR-world-004 | area-1-e-mundo | Streaming desligado no MVP, ligado no VS | ADR-0001 (regra do `StreamingTargetRadius`) | ✅ |
| TR-combat-001 | combate | Acerto no servidor a partir da origem aceita | ADR-0001 | ✅ |
| TR-combat-002 | combate | Aviso inimigo e decisão no fim do aviso | ADR-0001 | ✅ |
| TR-combat-003 | combate | Linha de visão | ADR-0001 | ✅ |
| TR-combat-004 | combate | Vida, regeneração e morte de jogadores e inimigos no servidor | ADR-0007 | ✅ |
| TR-combat-005 | combate | Crédito do abate (10%) e evento de abate para Economia/Missões/Treino | ADR-0007 | ✅ |
| TR-combat-006 | combate | Crítico sorteado no servidor por acerto | ADR-0003 (servidor decide), ADR-0007 | ✅ |
| TR-abil-001 | habilidades-qer | Projéteis simulados no servidor | ADR-0001, ADR-0005 | ✅ |
| TR-abil-002 | habilidades-qer | Avanços acertam no caminho e dão folga | ADR-0004 | ✅ |
| TR-abil-003 | habilidades-qer | Congelado/Lento pausam ou desaceleram o aviso do inimigo | ADR-0001 (aviso com `TelegraphEndsAt` fixo), ADR-0007 | ✅ |
| TR-abil-004 | habilidades-qer | Escudo reduz dano; contra-ataque usa o tempo da esquiva | ADR-0001 (contra-ataque), ADR-0007 | ✅ |
| TR-enemy-001 | inimigos-e-ia | Inimigos com física do servidor | ADR-0001, ADR-0005 | ✅ |
| TR-enemy-002 | inimigos-e-ia | Dormir, pensar a cada 0,2 s, máx. 60 acordados | ADR-0005 | ✅ |
| TR-enemy-003 | inimigos-e-ia | Busca de caminho limitada | ADR-0005 | ✅ |
| TR-roll-001 | roleta-de-fragmentos | Sorteio, garantia e poção só no servidor | ADR-0003 (servidor decide), ADR-0007 | ✅ |
| TR-roll-002 | roleta-de-fragmentos | Chances mostradas = dado do servidor | ADR-0006 (Config compartilhada), ADR-0003 | ✅ |
| TR-roll-003 | roleta-de-fragmentos | Fragmento gasto + poder novo na mesma gravação | ADR-0002 | ✅ |
| TR-roll-004 | roleta-de-fragmentos | Avisos no chat para o servidor inteiro / quem está perto | ADR-0007 | ✅ |
| TR-roll-005 | roleta-de-fragmentos | Itens aleatórios pagos conforme a política do jogador (VS) | — | ❌ GAP (Vertical Slice, ADR da Loja) |
| TR-boss-001 | chefes | Chefe do servidor, vida escala com jogadores | ADR-0001, ADR-0005 | ✅ |
| TR-boss-002 | chefes | Rugido empurra jogadores 6 studs | ADR-0004 | ✅ |
| TR-level-001 | nivel-e-espacos | Nível, XP e espaços mudados só pelo servidor | ADR-0002 | ✅ |
| TR-train-001 | treino-e-despertar | Maestria por powerId; Despertar no servidor | ADR-0002 | ✅ |
| TR-quest-001 | missoes-e-npc | Progresso contado no servidor; distância conferida | ADR-0003, ADR-0004 | ✅ |
| TR-quest-002 | missoes-e-npc | Itens de Coletar só para um jogador | ADR-0007 | ✅ |
| TR-econ-001 | economia | Limites diários à meia-noite de Brasília; poções de 15 min | ADR-0002 (datas em `os.time()`), ADR-0007 | ✅ |
| TR-econ-002 | economia | Fragmento no mapa: primeiro a completar leva | ADR-0003 | ✅ |
| TR-econ-003 | economia | Tabelas em dados lidos pelo servidor | ADR-0006 | ✅ |
| TR-fx-001 | efeitos-e-sons | Fx não confiável, compacto, por distância | ADR-0003, ADR-0005 | ✅ |
| TR-fx-002 | efeitos-e-sons | Pool de efeitos e corte por prioridade no cliente | ADR-0006 (só a pasta `Fx/`) | ⚠️ |
| TR-fx-003 | efeitos-e-sons | Som de impacto só com confirmação | ADR-0003 | ✅ |
| TR-hud-001 | hud-e-interface | UI só no cliente; ações são pedidos | ADR-0003 | ✅ |
| TR-hud-002 | hud-e-interface | Organização do cliente (State, desfazer previsão, fila de avisos) | ADR-0006 (só pastas) | ⚠️ |
| TR-hud-003 | hud-e-interface | Opções de acessibilidade salvas | ADR-0002 | ✅ |

Contagem (depois do ADR-0007): ✅ 49 · ⚠️ 4 · ❌ 1 = 54. Na revisão original eram ✅ 38 · ⚠️ 11 · ❌ 5.


## Known Gaps

> Depois do ADR-0007 só resta TR-roll-005 (Vertical Slice, ADR da Loja). A lista abaixo é a da revisão original.

- ❌ TR-combat-004 / TR-combat-005 — Combate: onde a vida mora (atributo próprio ou `Humanoid.Health`), regeneração, morte e renascimento, crédito do abate e o evento de abate que Economia, Missões e Treino escutam. Domínio: Core. Risco de engine: MEDIUM (personagem do jogador é do cliente; `Humanoid.Health` replica do servidor, mas o estado Atordoado e a velocidade precisam de um caminho decidido). Sugestão: `/architecture-decision vida-dano-e-abate` (ADR-0007). Também fecha TR-char-003, TR-abil-004 e TR-combat-006.
- ❌ TR-roll-004 — Avisos no chat (Insano para o servidor, Lendário perto, Despertar, chefe renascendo). Domínio: UI/Rede. Risco: LOW. Nota de engine (*unverified*, não está na referência): `TextChannel:DisplaySystemMessage` roda só no cliente, então o servidor precisa de um canal para pedir o aviso. Pode entrar como seção pequena no ADR-0007 ou no ADR-0003 revisado.
- ❌ TR-econ-001 — Relógio do dia (Brasília, UTC−3 sem horário de verão) para limites diários e tempo das poções entre sessões. Risco: LOW. Pode entrar no ADR-0007 ou numa regra do manifesto de controle.
- ❌ TR-roll-005 — `PolicyService` para itens aleatórios pagos. Vertical Slice: vai no ADR da Loja. Não bloqueia o MVP.


## Superseded Requirements
Nenhum.
