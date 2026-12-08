# Story 002: Mapa da Baía Serena no Studio

> **Epic**: Área 1 e mundo
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/area-1-e-mundo.md`
**Requirement**: `TR-world-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Organização do código e testes; ADR-0004: Autoridade do movimento
**ADR Decision Summary**: O mapa vive em `place/Despertar.rbxl` (só o Renan mexe); abre-se no Studio e roda `rojo serve` para o código. Peças do mapa ficam no grupo de colisão `Map`; sem escadas, `TrussPart` ou água para nadar.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Arquivo binário: o Git não mostra o que mudou. Peças repetidas como pacotes; acima de 50 MB, Git LFS.

**Control Manifest Rules (this layer)**:
- Required: peças de cenário no grupo `Map`; marcadores com tag
- Forbidden: escadas, `TrussPart` e água para nadar sem a tag `Climbable` / `SeaZone`; `rojo serve test.project.json` com o `Despertar.rbxl` aberto
- Guardrail: nenhum específico

---

## Acceptance Criteria

*From GDD `design/gdd/area-1-e-mundo.md`, scoped to this story:*

- [ ] **GIVEN** uma captura de cada zona, **WHEN** o Farol está fora da tela, **THEN** ele aparece ao girar a câmera de qualquer ponto do mapa.
- [ ] **GIVEN** os marcadores com tag no mapa (acampamento, Fragmento, orla, NPC), **WHEN** roda o script de conferência, **THEN** cada um fica a até 1 stud da posição em `World` e não sobra nenhum.
- [ ] **GIVEN** o Mestre, o Mercador e cada acampamento de missão, **WHEN** alguém anda da praça até eles no Studio, **THEN** nenhum passa de 30 s.
- [ ] **GIVEN** a luz do lugar, **WHEN** se compara praça, bairros e Mansão, **THEN** segue a regra 13 (fim de tarde; bairros ~15% menos saturados; Mansão escura com recorte), com ok do Renan.

---

## Implementation Notes

- Bloqueio primeiro (peças cinza no tamanho da tabela de zonas), arte depois; o art bible manda nas cores.
- Paredes invisíveis só na borda (penhasco e mar aberto), cobertas por cenário (regra 12).
- O script de conferência (`tools/check-world-markers.server.luau`, rodado no Studio pela barra de comandos) lê `CollectionService` e compara com `World`.

---

## Out of Scope

- História 004: as `SeaZone` (são marcadas aqui, mas o resgate é lá).
- Épico Chefes: a arena por dentro.
- Teste com jogadores novos (história 006).

---

## Files

- `place/Despertar.rbxl`
- `tools/check-world-markers.server.luau`
- `production/qa/evidence/area-1-story-002-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas de cada zona + ok do Renan em `production/qa/evidence/area-1-story-002-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/area-1-e-mundo/story-001-dados-do-mapa.md`
- Unlocks: `production/epics/area-1-e-mundo/story-004-resgate-do-mar.md`, `production/epics/area-1-e-mundo/story-006-teste-com-jogadores-novos.md`
