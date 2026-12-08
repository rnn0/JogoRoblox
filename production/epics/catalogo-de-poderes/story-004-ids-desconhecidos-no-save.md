# Story 004: Ids desconhecidos no save (poder perdido, raridade Comum)

> **Epic**: Catálogo de poderes
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/catalogo-de-poderes.md`
**Requirement**: `TR-catalog-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento do jogador
**ADR Decision Summary**: `PlayerData` valida o save ao carregar (regra 11): ids desconhecidos ficam guardados mas fora da exibição; números negativos viram 0; só `PlayerData` muda dados.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Testado com `FakeStore`, sem DataStore.

**Control Manifest Rules (this layer)**:
- Required: todo acesso a dados salvos por `PlayerData`; mudanças síncronas
- Forbidden: apagar campos do save
- Guardrail: —

---

## Acceptance Criteria

*From GDD `design/gdd/catalogo-de-poderes.md`, scoped to this story:*

- [ ] **GIVEN** um save com `powerId` desconhecido, **WHEN** o jogador entra, **THEN** o poder vira "poder perdido", o jogador ganha 1 Fragmento de Poder e o log registra o id.
- [ ] **GIVEN** um save com `rarityId` desconhecido, **WHEN** o jogador entra, **THEN** a raridade vira Comum.

---

## Implementation Notes

- Parte da validação do `PlayerData` (regra 11 do ADR-0002): a entrada **continua guardada** com o id original (o ADR não apaga nada) e ganha a marca `lost = true`; ela some da exibição.
- O Fragmento de compensação é dado **uma vez**: a marca `lost` só é posta quando ainda não existia, na mesma mudança que soma o Fragmento.
- Raridade desconhecida: a exibição e o combate tratam como `comum`; o `rarityId` original fica guardado.

---

## Out of Scope

- Épico Dados do jogador, story 001: carregar e validar o save em geral.

---

## Files

- `src/server/Data/Validation.luau`
- `tests/unit/data/Validation.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/data/Validation.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md`, `production/epics/dados-do-jogador/story-001-criar-carregar-e-validar.md`
- Unlocks: None
