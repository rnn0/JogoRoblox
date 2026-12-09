# Story 001: Trocar teclas

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Motor Accessibility)
**Requirement**: `TR-hud-003`, `TR-a11y-???` (sem entrada no registro)
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento dos dados do jogador; ADR-0003: Remotes e validação
**ADR Decision Summary**: A tabela de teclas mora no `settings` do save e muda por `Settings.Set` validado; o cliente liga as ações pela tabela.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `ContextActionService:BindAction` com as teclas da tabela; nunca `Player:GetMouse()` (ver `deprecated-apis.md`).

**Control Manifest Rules (this layer)**:
- Required: opções pelo `PlayerData`; validação no servidor
- Forbidden: tecla escrita direto no código do controle
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** o jogador troca a esquiva de Shift para Espaço, **WHEN** sai e volta, **THEN** Espaço esquiva e Shift não faz nada.
- [ ] **GIVEN** o jogador tenta pôr a mesma tecla em Q e em F, **WHEN** confirma, **THEN** aparece o aviso de conflito e nada é salvo.
- [ ] **GIVEN** qualquer tabela salva, **WHEN** o jogador aperta Esc, **THEN** Esc sempre fecha a tela (não pode ser trocado); o M1 também pode ir para uma tecla.

---

## Implementation Notes

- `KeyBindings` puro: `default()`, `validate(table)` (sem repetidas, Esc fixo, só teclas permitidas), `apply(table, cas)`.
- Tela "Teclas" dentro de Opções, usando o padrão **Opção de acessibilidade**.

---

## Out of Scope

- Controle (gamepad): pergunta aberta.

---

## Files

- `src/shared/Input/KeyBindings.luau`
- `src/client/Input/InputController.luau`
- `tests/unit/a11y/KeyBindings.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/a11y/KeyBindings.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-007-opcoes-e-carregamento.md`; `production/epics/personagem-e-controles/story-002-combo-e-fila.md`; `production/epics/personagem-e-controles/story-005-esquiva.md`
- Unlocks: `production/epics/acessibilidade/story-005-tocar-e-mirar.md`
