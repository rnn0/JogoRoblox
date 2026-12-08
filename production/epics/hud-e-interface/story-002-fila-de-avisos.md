# Story 002: Fila de avisos grandes

> **Epic**: HUD e interface
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/hud-e-interface.md`
**Requirement**: `TR-hud-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 6, `Result("Announce")`)
**ADR Decision Summary**: Avisos do servidor chegam como `Result("Announce", {scope, kind, text})`; o cliente põe na fila por prioridade. A organização da fila não tem ADR próprio (TR-hud-002 parcial, só pastas no ADR-0006).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; relógio injetado.

**Control Manifest Rules (this layer)**:
- Required: avisos pelo `Result("Announce")`; tempos em `Config/Ui`
- Forbidden: dois avisos grandes ao mesmo tempo
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/hud-e-interface.md`, scoped to this story:*

- [ ] **GIVEN** 3 avisos (missão concluída, Fragmento no mapa, nível novo) chegando juntos, **WHEN** a fila os mostra, **THEN** a ordem é Fragmento, nível, missão.
- [ ] **GIVEN** o aviso "FRAGMENTO APARECEU NO PORTO VELHO", **WHEN** se calcula o tempo, **THEN** dura 2,75 s (fórmula 2); nenhum aviso passa de 4 s.
- [ ] **GIVEN** um aviso de prioridade 5 esperando há mais de 15 s, **WHEN** chega a vez dele, **THEN** é descartado.

---

## Implementation Notes

- `ToastQueue.new({ clock, config })` com `push(kind, text)` e `next()`; avisos pequenos ("+25") ficam fora da fila e somam em 0,5 s (`SmallGains`).

---

## Out of Scope

- O texto curto no chat do Roblox (regra 12), que sai do servidor.

---

## Files

- `src/client/Hud/ToastQueue.luau`
- `src/client/Hud/SmallGains.luau`
- `tests/unit/hud/ToastQueue.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/hud/ToastQueue.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`
- Unlocks: `production/epics/hud-e-interface/story-004-hud-de-luta.md`
