# Story 005: Impactos e momentos clipáveis

> **Epic**: Efeitos e sons de combate
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Requirement**: `TR-fx-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: Os momentos chegam por `Fx` (perto), `Result("Announce")` (servidor inteiro) ou previsão local; o cliente monta tudo com as peças do pool.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Cores do art bible (vermelho só para perigo, cor do estilo nos impactos); Neon com moderação.

**Control Manifest Rules (this layer)**:
- Required: efeitos pelo pool; opções de acessibilidade respeitadas
- Forbidden: esconder o aviso vermelho com qualquer opção
- Guardrail: Neon até 12 peças visíveis no celular

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md`, scoped to this story:*

- [ ] **GIVEN** qualquer configuração de opções, **WHEN** um inimigo começa um ataque, **THEN** o aviso vermelho e o som de aviso aparecem.
- [ ] **GIVEN** uma luta de chefe com 8 jogadores, **WHEN** se tira uma captura no meio do Golpe Supremo, **THEN** o anel seguro e o aviso vermelho estão claros na imagem.
- [ ] **GIVEN** cada momento da tabela da regra 11 (esquiva perfeita, golpe final no chefe, Golpe Supremo, Insano, Despertar, Fragmento no mapa, Tempo Parado, Broca Gigante), **WHEN** acontece, **THEN** há uma captura retida e o ok do Renan.

---

## Implementation Notes

- `ImpactFx` (faísca 0,15 s, onda no pesado, pausa de impacto 0,05 s só no cliente de quem bateu) e `MomentFx` (uma função por momento).
- Capturas em `production/qa/evidence/efeitos-story-005-evidence.md`.

---

## Out of Scope

- Roleta, história 005, e Treino, história 004: a revelação e a transformação em si (esta história só garante o visual comum e as opções).

---

## Files

- `src/client/Fx/ImpactFx.luau`
- `src/client/Fx/MomentFx.luau`
- `production/qa/evidence/efeitos-story-005-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas + ok do Renan em `production/qa/evidence/efeitos-story-005-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/efeitos-e-sons/story-002-tremor-numeros-e-camera-lenta.md`; `production/epics/efeitos-e-sons/story-003-sons-e-volume.md`; `production/epics/combate/story-010-aviso-na-tela-e-teste.md`; `production/epics/chefes/story-005-colosso-no-mundo.md`
- Unlocks: `production/epics/efeitos-e-sons/story-006-playtest-dos-efeitos.md`
