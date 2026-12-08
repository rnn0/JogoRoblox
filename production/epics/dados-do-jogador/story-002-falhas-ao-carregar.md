# Story 002: Falhas ao carregar, tempo limite e sessão tomada por outro servidor

> **Epic**: Dados do jogador e salvamento
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dados-do-jogador.md`
**Requirement**: `TR-data-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento do jogador
**ADR Decision Summary**: `StartSessionAsync` devolvendo `nil` = estado Falhou e kick sem gravar; `Cancel` com `loadTimeout` 60 s; `OnLastSave("External")` = kick e nenhuma mudança depois; a configuração passa num teste de limites.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Passar `Cancel` desliga o limite interno de 120 s da ProfileStore: o `loadTimeout` é obrigatório.

**Control Manifest Rules (this layer)**:
- Required: kick em `OnLastSave("External")`; `loadTimeout` 60 s
- Forbidden: usar `OnSessionEnd` para detectar sessão tomada; `params.Steal`
- Guardrail: —

---

## Acceptance Criteria

*From GDD `design/gdd/dados-do-jogador.md`, scoped to this story:*

- [ ] **GIVEN** um armazenamento falso cujo `StartSessionAsync` devolve `nil`, **WHEN** o jogador entra, **THEN** ele é desconectado com a mensagem da regra 8 e nenhuma gravação acontece.
- [ ] **GIVEN** um armazenamento falso que demora mais que `loadTimeout`, **WHEN** o jogador entra, **THEN** o `Cancel` devolve `true` e vale a regra 8.
- [ ] **GIVEN** um perfil cuja sessão foi assumida por outro servidor (`OnLastSave("External")`), **WHEN** isso acontece com o jogador no servidor, **THEN** ele é desconectado com a mensagem da regra 6 e nenhuma mudança é aceita depois.
- [ ] **GIVEN** a configuração com `loadTimeout` 40, **WHEN** o teste de configuração roda, **THEN** ele falha (fórmula 2).

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- Mensagens: "Não conseguimos carregar seus dados. Tente entrar de novo." (Falhou) e "Seus dados foram abertos em outro servidor." (External).
- Perfil voltou depois do jogador sair → `EndSession` e para.
- Teste de configuração: `assumeDead (630) > autosaveInterval + autosaveSpread` e `loadTimeout ≥ firstLoadRepeat + ceil(sessionSteal / loadRepeatPeriod) × loadRepeatPeriod + 10` (5 + 40 + 10 = 55 ≤ 60).
- O `kick` entra por injeção para os testes.

---

## Out of Scope

- Story 003: gravações.

---

## Files

- `src/server/Data/PlayerData.luau`
- `tests/unit/data/PlayerDataLoadFailures.spec.luau`, `tests/unit/data/PlayerDataConfig.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/data/PlayerDataLoadFailures.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/dados-do-jogador/story-001-criar-carregar-e-validar.md`
- Unlocks: `production/epics/dados-do-jogador/story-004-teste-no-studio.md`
