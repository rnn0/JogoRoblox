# Story 005: Fragmento no mapa (regras)

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0007: Vida, dano, estados do jogador e evento de abate
**ADR Decision Summary**: `Map.PickUpFragment` começa e termina o "segurar F" no servidor, que confere distância (posição do servidor) e o tempo; quem completar primeiro, na ordem em que o servidor processa, leva. Dano levado (`CombatState.lastDamageTakenAt`) interrompe. Sorteios pelo `rng`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Puro; pontos vêm de `shared/Config/World`.

**Control Manifest Rules (this layer)**:
- Required: o servidor decide quem pegou; distância pela posição do servidor
- Forbidden: confiar no tempo de "segurar" do cliente
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md`, scoped to this story:*

- [ ] **GIVEN** um jogador que não causou dano há 6 min, **WHEN** tenta pegar o Fragmento do mapa, **THEN** é recusado com aviso.
- [ ] **GIVEN** um jogador segurando F há 1,0 s, **WHEN** leva dano, **THEN** o progresso zera.
- [ ] **GIVEN** dois jogadores que completam 1,5 s no mesmo quadro, **WHEN** o servidor processa, **THEN** só o primeiro processado leva e o outro vê "Alguém pegou primeiro!".
- [ ] **GIVEN** todos os pontos com jogador a menos de 30 studs, **WHEN** o Fragmento aparece, **THEN** escolhe o ponto com menos jogadores; sem ninguém pegar em 3 min, ele some.

---

## Implementation Notes

- `MapFragment.new({ world, rng, clock, config, playerData, state })`: estados Esperando → Ativo → Sendo pego, como no GDD; intervalo sorteado entre 8 e 12 min.
- Ao aparecer: `Result("Announce", {scope = "server"})` com o nome do lugar.
- Em servidor privado (Alpha) o evento fica desligado ou dobra o intervalo: deixar a chave `privateServerMode` no config.

---

## Out of Scope

- História 006: feixe de luz, aviso de F e o teste no Studio.

---

## Files

- `src/server/Systems/Economy/MapFragment.luau`
- `tests/unit/economy/MapFragment.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/economy/MapFragment.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-001-tabelas-da-economia.md`; `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/economia/story-006-fragmento-no-mapa-no-studio.md`
