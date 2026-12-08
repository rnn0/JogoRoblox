# Story 001: Dados do mapa e regras de distância

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-002`, `TR-world-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes; ADR-0005: Orçamento de desempenho do servidor
**ADR Decision Summary**: O mapa é feito no Studio (`place/Despertar.rbxl`) e o código não o toca; os dados de que o código precisa (praça, acampamentos, pontos de Fragmento, orla, renascer) ficam em `src/shared/Config/World`, testáveis sem o Roblox rodando. 11 acampamentos, 40 inimigos de base, dentro do limite de 60 acordados.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Os specs leem só a tabela; a conferência com o mapa de verdade é a história 002.

**Control Manifest Rules (this layer)**:
- Required: valores de jogo em `src/shared/Config/`; spec em `tests/unit/`
- Forbidden: criar instâncias à mão dentro das pastas do Rojo
- Guardrail: inimigos acordados ≤ 60 + chefe (ADR-0005)

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md`, scoped to this story:*

- [ ] **GIVEN** os dados do mapa, **WHEN** se mede da borda da praça a cada acampamento, **THEN** nenhum fica a menos de 90 studs.
- [ ] **GIVEN** cada acampamento, **WHEN** se mede a distância ao mais próximo, **THEN** é pelo menos 35 studs; e a soma da composição dá 11 acampamentos e 40 inimigos.
- [ ] **GIVEN** o Mestre, o Mercador e cada acampamento ligado a uma missão, **WHEN** se mede a distância em linha reta da praça, **THEN** nenhum passa de 30 s a 16 studs/s (480 studs).
- [ ] **GIVEN** os 12 pontos de Fragmento, **WHEN** se lista a zona de cada um, **THEN** há 4 por bairro e nenhum na praça ou na arena.

---

## Implementation Notes

- `World` em `src/shared/Config/World.luau`: `plaza = {center, size}`, `zones` (retângulos da tabela de zonas), `camps` (`{id, zone, position, composition, questNpc?}`), `fragmentPoints`, `shorePoints` (orla segura), `spawnPoint`, `npcs` (Mestre, Mercador, 3 de missão).
- Posições provisórias aqui; a história 002 ajusta ao mapa feito no Studio.
- `WorldRules.check(world): {string}` devolve a lista de problemas (vazia = ok); o spec usa os dados reais e um mundo falso com erro de propósito.
- A linha reta é o limite de baixo; o caminho a pé de verdade é medido no Studio (história 002).

---

## Out of Scope

- História 002: o mapa no Studio.
- Épico Inimigos e IA: nascer inimigos nos acampamentos.
- Épico Economia: sortear qual ponto ganha o Fragmento.

---

## Files

- `src/shared/Config/World.luau`
- `src/shared/World/WorldRules.luau`
- `tests/unit/world/WorldRules.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/world/WorldRules.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/catalogo-de-poderes/story-001-carregar-catalogo-mvp.md` (esqueleto Rojo e TestKit)
- Unlocks: `production/epics/area-1-e-mundo/story-002-mapa-no-studio.md`, `production/epics/area-1-e-mundo/story-003-praca-segura.md`, `production/epics/area-1-e-mundo/story-004-resgate-do-mar.md`
