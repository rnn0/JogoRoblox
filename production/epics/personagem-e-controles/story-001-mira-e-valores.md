# Story 001: Mira pelo mouse e valores dos controles

> **Epic**: Personagem e controles
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-???` — nenhuma entrada do registro cobre a mira; ela é lógica do cliente. O vetor que sai daqui é o que a Rede exige (`TR-net-*`, formato 0,9–1,1).
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: Todo pedido passa pelo `RemoteGate` (frequência → formato → estado → handler); a mira vai como vetor normalizado e o validador recusa vetor fora de 0,9–1,1 de tamanho, NaN ou infinito.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `UserInputService:GetMouseLocation` + `Camera:ViewportPointToRay`; a conta em si é pura e não depende do Roblox rodando.

**Control Manifest Rules (this layer)**:
- Required: valores de jogo em `src/shared/Config/`; módulo de lógica com spec em `tests/unit/`
- Forbidden: confiar em dano, alvo ou posição final vindos do cliente (a mira é só uma direção)
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md`, scoped to this story:*

- [ ] **GIVEN** personagem em (0,5,0) e cursor em (10,0,0), **WHEN** calcula a mira, **THEN** o resultado é (1,0,0).
- [ ] **GIVEN** cursor a 0,3 stud do personagem, **WHEN** calcula a mira, **THEN** usa a direção da câmera e o resultado tem tamanho 1 e Y = 0.
- [ ] **GIVEN** a configuração com `comboReset` 0,2 e `m1Cooldown` 0,3, **WHEN** o teste de configuração roda, **THEN** falha.

---

## Implementation Notes

- `Aim.direction(mouseHit, rootPos, cameraLook, cfg): Vector3` é pura (fórmula 1 do GDD); `flat(v) = (v.X, 0, v.Z)`; abaixo de `aimMinDist` (0,5) usa `cameraLook` achatado.
- Caso extremo: câmera olhando reto para baixo deixa `flat(cameraLook)` zero; usar o `LookVector` do personagem como última reserva para nunca devolver zero.
- `ControlsConfig` em `src/shared/Config/Controls.luau`: `aimMinDist`, `comboLength` 4, `m1Cooldown` 0,3, `comboReset` 1,0, `inputBuffer` 0,15, `dodgeSpeed` 60, `dodgeDuration` 0,22, `dodgeIFrames` 0,4, `dodgeCooldown` 1,2, `camMinZoom` 10, `camMaxZoom` 28, `walkSpeed` 16, `interactRange` 8, `swapTime` 0,5.
- `ControlsConfig.validate(cfg)` falha se `comboReset ≤ m1Cooldown` ou algum valor sair das faixas das fórmulas 2 e 3.

---

## Out of Scope

- História 002: combo e fila de entrada.
- O `cooldown` real fica no servidor (Rede história 002); estes valores do cliente só servem para a resposta imediata na tela.

---

## Files

- `src/shared/Input/Aim.luau`
- `src/shared/Config/Controls.luau`
- `tests/unit/input/Aim.spec.luau`
- `tests/unit/input/ControlsConfig.spec.luau`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/input/Aim.spec.luau` e `tests/unit/input/ControlsConfig.spec.luau` — must exist and pass

**Status**: [x] Criado (403 testes ok no harness local; mutações checadas)

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/personagem-e-controles/story-002-combo-e-fila.md`

## Completion Notes
**Completed**: 2026-12-15
**Criteria**: 3/3 por testes unitários
**Deviations**: `Aim` ficou em `src/shared/Input/` (não em `src/client/Input/`) e `validate` virou `Controls.check`, devolvendo a lista de problemas (como o `PlayerDataConfig.check`): assim os testes do servidor enxergam os dois. `Aim.direction` recebe também `bodyLook` (último recurso, como a história pede).
**Test Evidence**: tests/unit/input/Aim.spec.luau, tests/unit/input/ControlsConfig.spec.luau
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- Mira sem direção nenhuma (câmera e corpo olhando reto para baixo) cai em (0, 0, -1) · aguardando revisão
- Faixas verificadas além das duas da história: invencibilidade da esquiva maior que o impulso, zoom mínimo menor que o máximo · aguardando revisão
