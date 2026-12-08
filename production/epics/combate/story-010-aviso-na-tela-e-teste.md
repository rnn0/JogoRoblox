# Story 010: Aviso vermelho na tela e teste com jogadores

> **Epic**: Combate
> **Status**: Ready
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/combate.md`
**Requirement**: `TR-combat-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 6); ADR-0001: Acerto e esquiva com latência (seção 3)
**ADR Decision Summary**: O cliente desenha `progress = TelegraphProgress + TelegraphRate × (GetServerTimeNow() − TelegraphAt)` e só relê os atributos ao mudar `TelegraphEndsAt`; assim o fim do aviso aparece na hora certa do servidor.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Desenhar com peças locais (`Part` + `Texture` de hachura) ou `SurfaceGui`; o art bible manda: vermelho #FF2A2A, hachura diagonal, enche de fora para dentro.

**Control Manifest Rules (this layer)**:
- Required: o cliente usa o mesmo relógio (`GetServerTimeNow`)
- Forbidden: vermelho fora de perigo (art bible)
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/combate.md` (visual / playtest), scoped to this story:*

- [ ] **GIVEN** um inimigo atacando, **WHEN** captura a tela no meio do aviso, **THEN** a área é vermelha, com hachura, enchendo de fora para dentro, e diferente da área do jogador.
- [ ] **GIVEN** 3 playtesters novos, **WHEN** lutam 5 min na Área 1, **THEN** cada um consegue pelo menos 1 esquiva perfeita e diz o que significa o aviso vermelho sem explicação.

---

## Implementation Notes

- `TelegraphRenderer` no cliente: escuta `TelegraphEndsAt` dos inimigos próximos; desenha a cada `RenderStepped`; apaga ao terminar ou se o inimigo morrer.
- Pausado (`-1`) = o enchimento para onde está.
- "PERFEITO!" e câmera lenta visual ficam no épico Efeitos; aqui basta um texto simples para o teste.

---

## Out of Scope

- Épico Efeitos e sons: som do aviso, câmera lenta e "PERFEITO!" final.

---

## Files

- `src/client/Combat/TelegraphRenderer.luau`
- `production/qa/evidence/combate-story-010-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: captura retida + relatório do teste + ok do Renan em `production/qa/evidence/combate-story-010-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/combate/story-008-aviso-e-espera-do-defensor.md`; `production/epics/personagem-e-controles/story-005-esquiva.md`; épico Inimigos e IA, história do primeiro inimigo (ainda não escrita)
- Unlocks: nenhuma
