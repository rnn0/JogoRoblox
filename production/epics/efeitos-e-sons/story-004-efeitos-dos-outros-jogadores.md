# Story 004: Efeitos dos outros jogadores pelo Fx

> **Epic**: Efeitos e sons de combate
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Requirement**: `TR-fx-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor; ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: `Fx` é um `UnreliableRemoteEvent` com pacote menor que 1000 bytes (id do efeito, posição, direção, estilo, raridade), mandado só para jogadores perto; cabe nos 30 KB/s por jogador.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Medir a banda com 2–4 clientes locais no Studio (ADR-0005).

**Control Manifest Rules (this layer)**:
- Required: `Fx` não confiável e compacto; envio por distância
- Forbidden: mandar efeito pelo remote confiável; depender do `Fx` para regra de jogo
- Guardrail: 30 KB/s por jogador

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md` (regras 2, 3, 21) e ADR-0003, scoped to this story:*

- [ ] **GIVEN** um golpe de habilidade, **WHEN** o servidor monta o `Fx`, **THEN** o pacote tem menos de 1000 bytes e vai só para jogadores a até 100 studs.
- [ ] **GIVEN** um pacote `Fx` perdido, **WHEN** o golpe acontece, **THEN** o efeito do aliado não aparece e nada de jogo muda.
- [ ] **GIVEN** 4 clientes no Studio usando habilidades juntos por 1 min, **WHEN** se mede a banda, **THEN** cada um recebe menos de 30 KB/s; efeitos de aliados aparecem com 50% de opacidade, contorno tracejado e sem tremor.

---

## Implementation Notes

- `FxSender` no servidor (filtra por distância) e `FxReceiver` no cliente (monta o efeito com o pool da história 001).
- Medições em `production/qa/evidence/efeitos-story-004-evidence.md`.

---

## Out of Scope

- Habilidades, história 008: a área do próprio jogador.

---

## Files

- `src/server/Net/FxSender.luau`
- `src/client/Fx/FxReceiver.luau`
- `tests/unit/fx/FxSender.spec.luau`
- `production/qa/evidence/efeitos-story-004-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/fx/FxSender.spec.luau` passando + medição no Studio em `production/qa/evidence/efeitos-story-004-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/efeitos-e-sons/story-001-orcamento-e-pool.md`; `production/epics/rede-e-validacao/story-001-esquema-e-validadores.md`; `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`
- Unlocks: `production/epics/efeitos-e-sons/story-006-playtest-dos-efeitos.md`
