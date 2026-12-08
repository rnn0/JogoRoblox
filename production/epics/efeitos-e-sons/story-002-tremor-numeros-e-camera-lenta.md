# Story 002: Tremor, números de dano e câmera lenta

> **Epic**: Efeitos e sons de combate
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Requirement**: `TR-fx-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes (cobertura parcial: só a pasta `Fx/`)
**ADR Decision Summary**: Módulos puros em `src/client/Fx/` com relógio injetado; as regras vêm do GDD (regras 7–10 e 18, fórmula 2).
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: A câmera lenta é só visual e local (velocidade das animações e partículas); o servidor nunca desacelera.

**Control Manifest Rules (this layer)**:
- Required: números em `Config/Fx`; opções do jogador respeitadas
- Forbidden: câmera lenta que mexe no tempo do servidor
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md`, scoped to this story:*

- [ ] **GIVEN** 5 tremores pesados em 0,1 s, **WHEN** se calcula o tremor, **THEN** não passa de 0,8; com a opção em 0, é 0.
- [ ] **GIVEN** 6 acertos de 8 no mesmo alvo em 0,12 s, **WHEN** os números aparecem, **THEN** aparece um número só: 48.
- [ ] **GIVEN** uma câmera lenta há 1 s, **WHEN** outra é pedida, **THEN** é ignorada; depois de 3 s, toca.
- [ ] **GIVEN** a opção de clarões reduzidos, **WHEN** sai um Insano, **THEN** não há flash branco e o resto da revelação toca.

---

## Implementation Notes

- `CameraShake`, `DamageNumbers` (janela `numberMergeWindow` 0,15 s) e `SlowMo` (`slowmoMax` 0,6 s, `slowmoCooldown` 3 s); cada um recebe as opções do jogador por injeção.
- Se uma esquiva perfeita cai durante a câmera lenta, o "PERFEITO!" ainda aparece.

---

## Out of Scope

- HUD, história 007: a tela de Opções.

---

## Files

- `src/client/Fx/CameraShake.luau`
- `src/client/Fx/DamageNumbers.luau`
- `src/client/Fx/SlowMo.luau`
- `tests/unit/fx/CameraShake.spec.luau`
- `tests/unit/fx/DamageNumbers.spec.luau`
- `tests/unit/fx/SlowMo.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: os 3 arquivos de teste acima — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/efeitos-e-sons/story-001-orcamento-e-pool.md`
- Unlocks: `production/epics/efeitos-e-sons/story-005-impactos-e-momentos.md`
