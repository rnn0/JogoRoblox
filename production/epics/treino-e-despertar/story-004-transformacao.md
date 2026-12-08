# Story 004: Transformação do Despertar

> **Epic**: Treino e Despertar
> **Status**: Ready
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/treino-e-despertar.md`
**Requirement**: `TR-train-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: O aviso do Despertar vai por `Result("Announce", {scope = "near"})` para quem está a até 60 studs; durante os 3 s o jogador fica com `spawnProtect`/invencível no `CombatState`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Câmera e efeitos só no cliente; a forma desperta é o modelo do poder escalado (Espírito +25% com armadura; Broca maior, núcleo mais brilhante).

**Control Manifest Rules (this layer)**:
- Required: aviso por `Announce`; cor do estilo
- Forbidden: vermelho fora de perigo
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/treino-e-despertar.md` (visual), scoped to this story:*

- [ ] **GIVEN** cada um dos 4 poderes, **WHEN** desperta, **THEN** a captura mostra a forma maior na cor do estilo e o texto "[Poder] DESPERTO".
- [ ] **GIVEN** outro jogador a 50 studs, **WHEN** alguém desperta, **THEN** ele vê a transformação e recebe o aviso no chat; a 70 studs, não recebe o aviso.

---

## Implementation Notes

- Sequência de 3 s da regra 9 (câmera aproxima, onda no chão, forma nova, nome); a versão final de som e partículas é do épico Efeitos.

---

## Out of Scope

- Épico Efeitos e sons: polimento.

---

## Files

- `src/client/Training/AwakenCinematic.luau`
- `production/qa/evidence/treino-story-004-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: 4 capturas retidas + ok do Renan em `production/qa/evidence/treino-story-004-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/treino-e-despertar/story-003-despertar-no-mestre.md`
- Unlocks: `production/epics/treino-e-despertar/story-005-tempo-ate-o-despertar.md`
