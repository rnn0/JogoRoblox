# Story 001: Orçamento de efeitos, prioridades e pool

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
**ADR Decision Summary**: O código de efeitos mora em `src/client/Fx/`, criado pela raiz `Main.client` com `new(deps)` e testável sem o Roblox rodando. Nenhum ADR decide o pool e o corte; esta história segue as regras 1, 3 e 19 do GDD.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: O pool guarda `Part`/`Attachment` prontos em `ReplicatedStorage`; a lógica do corte é pura.

**Control Manifest Rules (this layer)**:
- Required: efeitos só no cliente; peças reaproveitadas
- Forbidden: criar peças novas a cada golpe; cortar aviso de perigo
- Guardrail: Neon só em núcleos, avisos e auras (até 12 visíveis no celular)

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md`, scoped to this story:*

- [ ] **GIVEN** 70 efeitos pedidos no PC (10 P0/P1, 60 P3 a distâncias variadas), **WHEN** o orçamento é aplicado, **THEN** ficam os 10 P0/P1 e os 50 P3 mais perto.
- [ ] **GIVEN** um efeito de aliado a 120 studs e outro a 80, **WHEN** chegam, **THEN** o de 120 não aparece e o de 80 aparece na versão simples (sem partículas).
- [ ] **GIVEN** o celular abaixo de 30 fps por 3 s, **WHEN** o orçamento é recalculado, **THEN** cai para 20 até o fps voltar.

---

## Implementation Notes

- `FxBudget.new({ config = FxConfig, clock })` com `request(effect)` e `release(effect)`; `FxPool` entrega e recebe peças.
- Valores (`fxBudget` 60/30, `fxCullDistance` 100, faixa simples 60–100) em `src/shared/Config/Fx.luau`.

---

## Out of Scope

- História 002: tremor, números e câmera lenta.
- Combate, história 010: o aviso vermelho em si.

---

## Files

- `src/shared/Config/Fx.luau`
- `src/client/Fx/FxBudget.luau`
- `src/client/Fx/FxPool.luau`
- `tests/unit/fx/FxBudget.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/fx/FxBudget.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/efeitos-e-sons/story-004-efeitos-dos-outros-jogadores.md`, `production/epics/efeitos-e-sons/story-005-impactos-e-momentos.md`
