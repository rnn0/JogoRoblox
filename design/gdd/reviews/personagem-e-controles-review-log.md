# Review log: personagem-e-controles.md

## Review — 2026-12-08 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean)
Blocking items: 2 | Recommended: 1
Summary: Controles claros e fiéis ao protótipo. Dois casos de borda contradiziam outras regras; corrigidos. Primeira leitura com 2 item(ns) bloqueante(s), todos inconsistências factuais entre GDDs.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Edge Cases: Abrir a roleta no meio da luta era permitido aqui, mas HUD e Área 1 proíbem rolar em combate; alinhado com o HUD (botão cinza em combate) (corrigido nesta revisão)
- [BLOCKING] Edge Cases / Acceptance Criteria: Shift + Q no mesmo frame: o caso de borda e o teste descreviam o Q saindo depois da esquiva, o que a regra 4 (fila de 0,15 s; esquiva de 0,22 s) não permite; alinhados à regra 4 (corrigido nesta revisão)
- [RECOMMENDED] Tuning Knobs: Se no playtest o Q "engolido" depois da esquiva incomodar, subir `inputBuffer` para ≥ 0,22 s

## Review — 2026-12-08 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean)
Blocking items: 0 | Recommended: 1
Summary: Rechecagem na mesma sessão depois das correções factuais acima (sem mudança de design). Os itens abertos são recomendações ou decisões do Renan, não bloqueiam.
Prior verdict resolved: Yes
Findings:
- [RECOMMENDED] Tuning Knobs: Se no playtest o Q "engolido" depois da esquiva incomodar, subir `inputBuffer` para ≥ 0,22 s
Reviewed-Content-Hash: design/gdd/personagem-e-controles.md 125444dafc997f8d69374222de9935b27564ebb5
Reviewed-Content-Hash: design/registry/entities.yaml dfeacb02917f751cb1dfd88cf490c7ec3d8d2d0f
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md 4dcc8b81162613c757144532f1b72708ab3ba27f
Reviewed-Content-Hash: design/gdd/game-concept.md 4d23322ea74840b21338688ead0590ba487447ed
Reviewed-Content-Hash: design/gdd/rede-e-validacao.md afdbeb05fd51d3acd37a708f1da900b9248ad93f
Reviewed-Content-Hash: design/gdd/catalogo-de-poderes.md 4ac3b8d73c27b7dea61f1cf9c9a239457b4b0b18
Reviewed-Content-Hash: design/gdd/hud-e-interface.md 629e6732ba5085544c13ab0a6309c1bc2e093249
Reviewed-Content-Hash: design/gdd/area-1-e-mundo.md d3d5a0c3bf6f3f073a1df95ac75bf218c408d073
