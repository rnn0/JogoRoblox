# Review log: rede-e-validacao.md

## Review — 2026-12-08 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean)
Blocking items: 1 | Recommended: 2
Summary: Boa base anti-trapaça (intenções, checagem em ordem, suspeita que perdoa erro honesto). O buraco era a lista de canais incompleta. Primeira leitura com 1 item(ns) bloqueante(s), todos inconsistências factuais entre GDDs.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Core Rules (Canais): Faltavam remotes para ações que outros GDDs pedem: comprar no Mercador, Despertar no Mestre, Liberar poder, usar poção, desistir de missão, trocar o poder ativo. Adicionados (`Npc`, `Loadout`, `Quest.Abandon`) com limitador (corrigido nesta revisão)
- [RECOMMENDED] Core Rules (regra 8): NPC a 12 studs no servidor contra aviso "F" a 8 no cliente: explicado como folga de atraso (corrigido nesta revisão)
- [RECOMMENDED] Combate: Compensação de latência fica para o ADR-0001 (fase técnica)

## Review — 2026-12-08 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean)
Blocking items: 0 | Recommended: 1
Summary: Rechecagem na mesma sessão depois das correções factuais acima (sem mudança de design). Os itens abertos são recomendações ou decisões do Renan, não bloqueiam.
Prior verdict resolved: Yes
Findings:
- [RECOMMENDED] Combate: Compensação de latência fica para o ADR-0001 (fase técnica)
Reviewed-Content-Hash: design/gdd/rede-e-validacao.md afdbeb05fd51d3acd37a708f1da900b9248ad93f
Reviewed-Content-Hash: design/registry/entities.yaml dfeacb02917f751cb1dfd88cf490c7ec3d8d2d0f
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md 4dcc8b81162613c757144532f1b72708ab3ba27f
Reviewed-Content-Hash: design/gdd/game-concept.md 4d23322ea74840b21338688ead0590ba487447ed
Reviewed-Content-Hash: design/gdd/catalogo-de-poderes.md 4ac3b8d73c27b7dea61f1cf9c9a239457b4b0b18
Reviewed-Content-Hash: design/gdd/dados-do-jogador.md d60b0b3120577fb53f6b8803c2a08e006bab933a
Reviewed-Content-Hash: design/gdd/personagem-e-controles.md 125444dafc997f8d69374222de9935b27564ebb5
Reviewed-Content-Hash: design/gdd/economia.md 79cb0ee3a99f04cb425e41221e896c3e88a3e6e2
Reviewed-Content-Hash: design/gdd/treino-e-despertar.md c609ae333610ee98f433d1608801dd9f9bb7720d
Reviewed-Content-Hash: design/gdd/nivel-e-espacos.md a6a5ae66b121f5577be0c36d7d4f559712ec65ba
