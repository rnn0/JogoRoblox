# Story 004: MovementGuard — checagem de velocidade, subida, voo e parede

> **Epic**: Rede e validação no servidor
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/rede-e-validacao.md`
**Requirement**: `TR-net-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Autoridade do movimento
**ADR Decision Summary**: O jogador move o próprio personagem; o `MovementGuard` do servidor confere a cada 0,5 s horizontal, subida, tempo no ar e parede (raio por `Heartbeat`), com folgas concedidas (`grant`) para esquiva, avanços e empurrões; falha = volta à última posição válida (`PivotTo` + `Result("Correct")`) e +3 suspeita acima de 1,5× o limite.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Verificar que `PivotTo` do servidor chega ao dono do personagem e não volta; com 200 ms simulados, 2 min andando/pulando/esquivando sem correção.

**Control Manifest Rules (this layer)**:
- Required: um laço só; valores do `MovementConfig`; `grant` no handler que aceita a ação; `reset` em teleporte/renascer; correção = `PivotTo` + `Result("Correct")`
- Forbidden: `SetNetworkOwner` no personagem; ler o `Humanoid` do cliente; punir queda
- Guardrail: 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/rede-e-validacao.md`, scoped to this story:*

- [ ] **GIVEN** um personagem que andou 30 studs em 0,5 s sem esquiva aceita, **WHEN** roda a checagem, **THEN** ele volta para a última posição válida e a suspeita sobe 3.
- [ ] **GIVEN** o mesmo deslocamento com a Investida da Broca aceita no intervalo, **WHEN** roda a checagem, **THEN** nada acontece (30 ≤ 44).

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- `MovementGuard:check(player, sample): CheckOutcome` é o núcleo puro; raios (`wallRay`, `groundRay`), relógio e `correct` injetados.
- Horizontal (fórmula 3 do GDD), subida ≤ 7,2 + 3, pairar ≤ 1,5 s, parede por `stepWall` em cada `Heartbeat` com movimento, `killY` −100 = renascer sem suspeita.
- Correção leve (até `softCorrectFactor` 1,5×) sem suspeita; a amostra seguinte à correção é ignorada.
- Também cobre o resgate do mar (ADR-0007 seção 5) só se o épico Área 1 já tiver as `SeaZone`; senão fica para ele.

---

## Out of Scope

- Épico Personagem: impulso de esquiva com `LinearVelocity` no cliente.
- Épico Área 1: `SeaZone`.

---

## Files

- `src/server/Movement/MovementGuard.luau`
- `src/shared/Config/Movement.luau`
- `tests/unit/movement/MovementGuard.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/movement/MovementGuard.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-003-suspeita-e-kick.md`
- Unlocks: `production/epics/rede-e-validacao/story-005-teste-com-ping-alto.md`
