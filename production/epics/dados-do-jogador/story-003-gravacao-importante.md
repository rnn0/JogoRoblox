# Story 003: Gravação importante, mudanças atômicas e modo somente leitura

> **Epic**: Dados do jogador e salvamento
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dados-do-jogador.md`
**Requirement**: `TR-data-002`, `TR-data-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Salvamento do jogador
**ADR Decision Summary**: Mudanças são funções síncronas do `PlayerData` (gasto + prêmio juntos, ex.: `applyRoll`); gravação importante respeita `minWriteGap` 7 s e junta pedidos; formato mais novo que o servidor = Somente leitura, sem migração e sem mudanças.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Relógio injetado (`os.clock` em jogo, falso nos testes).

**Control Manifest Rules (this layer)**:
- Required: `requestImportantSave` após rolar/despertar/comprar/concluir missão; mudanças sem yield
- Forbidden: yield entre ler e escrever `profile.Data`; gravar de novo no `BindToClose`
- Guardrail: ~9 pedidos de DataStore/min/jogador no pior caso

---

## Acceptance Criteria

*From GDD `design/gdd/dados-do-jogador.md`, scoped to this story:*

- [ ] **GIVEN** uma gravação há 3 s, **WHEN** o jogador rola um poder, **THEN** a gravação acontece 4 s depois (completando 7 s), com o Fragmento gasto e o poder novo juntos.
- [ ] **GIVEN** um registro de `schemaVersion = 2` num servidor que só conhece a 1, **WHEN** o jogador joga e sai, **THEN** nenhuma gravação é feita.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- Funções de mudança da seção Key Interfaces do ADR (`applyRoll`, `addCurrency`, `spendCurrency`, `addFragments`, `setEquipped`, `addMasteryXp`, `awaken`, `releasePower`, `updateQuest`), cada uma devolve `false` fora de `Loaded`.
- `requestImportantSave`: grava na hora se a última foi há mais de 7 s; senão marca pendente; vários pedidos viram uma gravação.
- **Somente leitura (ADR-0002, seção 3.6):** o ADR diz que a ProfileStore continua gravando a tabela **intacta**; "nenhuma gravação" do GDD = nenhuma gravação **com mudança** feita por este servidor. O teste confere que o conteúdo gravado é idêntico ao carregado.

---

## Out of Scope

- Épico Roleta: o sorteio em si (aqui só a mudança atômica).

---

## Files

- `src/server/Data/PlayerData.luau`
- `tests/unit/data/PlayerDataSaves.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/data/PlayerDataSaves.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/dados-do-jogador/story-001-criar-carregar-e-validar.md`
- Unlocks: épicos Roleta, Economia, Missões, Treino, Nível
