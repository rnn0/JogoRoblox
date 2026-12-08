# Story 006: Fragmento no mapa no Studio

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7)
**ADR Decision Summary**: O pedido de pegar passa no `RemoteGate`; o aviso do servidor vai por `Result("Announce")`; o feixe e o brilho são efeitos (`Fx` ou peça do servidor sem física).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Testar com 2 clientes locais no Studio.

**Control Manifest Rules (this layer)**:
- Required: remote no `NetSchema`; aviso por `Announce`
- Forbidden: `TweenService` no servidor em peça que se move (o feixe gira no cliente)
- Guardrail: banda ≤ 30 KB/s por jogador

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md` (regras 9–11, playtest), scoped to this story:*

- [ ] **GIVEN** o Fragmento aparece, **WHEN** 2 clientes estão no servidor, **THEN** os dois recebem "Um Fragmento de Poder caiu perto de [lugar]!" e veem o feixe de longe; quem pega ganha 1 Fragmento de Poder no save.
- [ ] **GIVEN** um servidor com 6+ jogadores, **WHEN** o Fragmento do mapa aparece, **THEN** pelo menos 2 jogadores vão até ele em 30 s.

---

## Implementation Notes

- Handler `Map.PickUpFragment(phase: "start" | "cancel")`; o aviso "F — Pegar" é o `InteractPrompt` (Personagem história 006).

---

## Out of Scope

- Épico Efeitos e sons: feixe e som finais.

---

## Files

- `src/server/Systems/Economy/MapFragmentHandler.luau`
- `src/client/World/MapFragmentBeam.luau`
- `production/qa/evidence/economia-story-006-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: playtest documentado com 2 clientes e com 6+ jogadores em `production/qa/evidence/economia-story-006-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-005-fragmento-no-mapa.md`; `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`
- Unlocks: `production/epics/rede-e-validacao/story-005-teste-com-ping-alto.md`
