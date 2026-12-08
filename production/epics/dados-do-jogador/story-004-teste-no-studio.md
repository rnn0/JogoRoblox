# Story 004: Salvamento real no Studio e entre servidores

> **Epic**: Dados do jogador e salvamento
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dados-do-jogador.md`
**Requirement**: `TR-data-001`, `TR-data-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento do jogador
**ADR Decision Summary**: ProfileStore grava no `BindToClose` e libera a trava; no Studio com API ligada grava em `PlayerData_dev`; trocar de servidor carrega sem duplicar.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Verification Required do ADR-0002: (1) Studio grava em `PlayerData_dev`, nunca em `PlayerData`; (2) sem API cai no modo em memória com aviso; (3) servidor publicado: sair e entrar em outro servidor carrega em menos de ~15 s, sem duplicar.

**Control Manifest Rules (this layer)**:
- Required: `PlayerData_dev` no Studio
- Forbidden: gravar de novo no `BindToClose`
- Guardrail: save menor que 100 KB

---

## Acceptance Criteria

*From GDD `design/gdd/dados-do-jogador.md`, scoped to this story:*

- [ ] **GIVEN** 2 jogadores num servidor, **WHEN** o servidor é fechado, **THEN** os dois registros são gravados e as travas ficam vazias.
- [ ] **GIVEN** um jogador que acabou de rolar um poder, **WHEN** ele sai e entra em outro servidor em menos de 10 s, **THEN** o poder está lá e não está duplicado.
- [ ] **GIVEN** um registro com 30 poderes e 500 missões, **WHEN** é gravado, **THEN** o tamanho é menor que 100 KB.

---

## Implementation Notes

- Rodar no Studio com "Enable Studio Access to API Services" ligado (Servidor local com 2 clientes) e, para o 2º critério, no jogo publicado (privado) no PC.
- O teste do tamanho pode ser um spec (`HttpService:JSONEncode` do registro de teste) em `tests/integration/data/`.
- Registrar o resultado num documento de playtest curto.

---

## Out of Scope

- Celular (Vertical Slice).

---

## Files

- `tests/integration/data/SaveSize.spec.luau`
- `production/qa/playtest-salvamento.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/integration/data/SaveSize.spec.luau` + `production/qa/playtest-salvamento.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/dados-do-jogador/story-002-falhas-ao-carregar.md`, `production/epics/dados-do-jogador/story-003-gravacao-importante.md`
- Unlocks: None
