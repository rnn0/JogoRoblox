# Story 005: Painel da roleta e revelação

> **Epic**: Roleta de Fragmentos
> **Status**: Ready
> **Layer**: Core
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/roleta-de-fragmentos.md`
**Requirement**: `TR-roll-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0006: Organização do código e testes
**ADR Decision Summary**: O painel lê Fragmentos, garantia e poção do `State` e calcula as chances com o mesmo `OddsTable` do servidor; o resultado chega por `Result` e só aparece no fim da animação.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Animação de caça-níquel do protótipo `prototypes/luta-roleta-concept/` como referência (copiar e revisar, nunca `require`). Som da roleta precisa ser agradável (pedido do Renan).

**Control Manifest Rules (Presentation Layer, para a tela)**:
- Required: números vindos do `OddsTable`; cores de raridade do art bible
- Forbidden: número fixo na interface; mostrar o resultado antes do fim da animação
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/roleta-de-fragmentos.md`, scoped to this story:*

- [ ] **GIVEN** o servidor com o Catálogo e a tabela, **WHEN** o cliente abre Detalhes, **THEN** cada número na tela é igual ao calculado no servidor.
- [ ] **GIVEN** uma rolagem, **WHEN** captura a tela no meio da animação, **THEN** o resultado final ainda não aparece em nenhum lugar da interface.
- [ ] **GIVEN** um Insano forçado no Studio, **WHEN** revela, **THEN** a captura mostra o efeito Prisma Negro de tela cheia e o aviso do servidor.
- [ ] **GIVEN** inventário 30/30, **WHEN** o painel abre, **THEN** Rolar está desativado com "Inventário cheio (30/30). Libere um poder para rolar."

---

## Implementation Notes

- Estados do painel da tabela do GDD (Fechado → Aberto → Esperando servidor → Revelando → Resultado); abrir o painel bloqueia a luta (`menuOpen`, Personagem história 004).
- Revelação de 2,5 s, pulável depois de 0,8 s; cartão com Equipar / Guardar / Liberar.
- Botão "Detalhes" com texto, não só ícone (política do Roblox).

---

## Out of Scope

- Épico Efeitos e sons: o som final e o Prisma Negro caprichado (aqui pode ser um placeholder visível).
- Épico HUD: o botão ROLAR PODER na tela principal.

---

## Files

- `src/client/Hud/Roll/RollPanel.luau`
- `src/client/Hud/Roll/RevealAnimation.luau`
- `production/qa/evidence/roleta-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: captura retida de cada tela tocada (painel, Detalhes, revelação, cartão, Insano, inventário cheio) em `production/qa/evidence/roleta-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/roleta-de-fragmentos/story-003-tabela-de-chances.md`; `production/epics/roleta-de-fragmentos/story-004-pedido-e-avisos.md`
- Unlocks: nenhuma
