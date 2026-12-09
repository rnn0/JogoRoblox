# Story 005: Tocar em vez de segurar e mira automática

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Motor Accessibility)
**Requirement**: `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: As opções mudam só a entrada no cliente; os pedidos ao servidor (golpe, pegar) e a validação de frequência continuam iguais.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; entrada e relógio injetados.

**Control Manifest Rules (this layer)**:
- Required: mesmo pedido e mesma validação para todos
- Forbidden: repetir pedidos mais rápido que o limite do `RemoteGate`
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** a opção "segurar repete o combo", **WHEN** o jogador segura o M1 por 2 s, **THEN** o combo segue no ritmo normal, sem passar o limite de frequência.
- [ ] **GIVEN** a opção "um toque para pegar", **WHEN** o jogador toca F uma vez no Fragmento, **THEN** a barra de 1,5 s corre sozinha e cancela se ele levar dano ou se afastar.
- [ ] **GIVEN** a opção "mirar no mais perto", **WHEN** usa uma habilidade de direção com inimigos a 8 e 15 studs, **THEN** ela sai na direção do inimigo a 8.

---

## Implementation Notes

- `InputAssists` no cliente, entre o `InputController` e os pedidos.

---

## Out of Scope

- Botões de toque do celular (Vertical Slice).

---

## Files

- `src/client/Input/InputAssists.luau`
- `tests/unit/a11y/InputAssists.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/a11y/InputAssists.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/acessibilidade/story-001-trocar-teclas.md`; `production/epics/economia/story-005-fragmento-no-mapa.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
