# Story 008: Áreas visíveis e teste dos 4 poderes

> **Epic**: Habilidades Q/E/R
> **Status**: Ready
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/habilidades-qer.md`
**Requirement**: `TR-abil-???` — o registro não tem entrada para mostrar a área (regra 2).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: A área da habilidade é efeito e vai por `Fx` (não confiável, < 1000 bytes, só para quem está a até 150 studs); o dono já desenha na hora, no próprio cliente.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Contorno sólido + preenchimento 20% na cor do estilo (art bible: Espírito turquesa, Broca esmeralda); vermelho nunca.

**Control Manifest Rules (this layer)**:
- Required: `Fx` < 1000 bytes, só perto
- Forbidden: vermelho fora de perigo
- Guardrail: banda ≤ 30 KB/s por jogador

---

## Acceptance Criteria

*From GDD `design/gdd/habilidades-qer.md` (visual / playtest), scoped to this story:*

- [ ] **GIVEN** cada uma das 12 habilidades, **WHEN** é usada, **THEN** a captura mostra a área na cor do estilo antes ou no momento do golpe.
- [ ] **GIVEN** 3 playtesters, **WHEN** jogam 3 min com cada poder, **THEN** cada um consegue descrever com as próprias palavras a diferença entre os 4 poderes.

---

## Implementation Notes

- `AbilityAreaRenderer` no cliente desenha a forma pelo tempo do `windup` (ou 0,15 s se 0).
- Registro com `/playtest-report`.

---

## Out of Scope

- Épico Efeitos e sons: visual final de cada habilidade.

---

## Files

- `src/client/Abilities/AbilityAreaRenderer.luau`
- `production/qa/evidence/habilidades-story-008-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: 12 capturas retidas + relatório + ok do Renan em `production/qa/evidence/habilidades-story-008-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/habilidades-qer/story-003-golpes-e-area-no-alvo.md` a `story-007-escudo-e-contra-ataque.md`
- Unlocks: `production/epics/personagem-e-controles/story-006-sentir-os-controles.md`
