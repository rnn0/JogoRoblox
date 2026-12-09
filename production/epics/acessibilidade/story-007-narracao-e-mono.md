# Story 007: Narração dos menus e áudio mono

> **Epic**: Acessibilidade
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/accessibility-requirements.md` (Platform Accessibility API Integration, Auditory Accessibility)
**Requirement**: `TR-a11y-???`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação
**ADR Decision Summary**: A narração e o mono são só do cliente: nada vai ao servidor além da opção salva.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: HIGH
**Engine Notes**: `AudioTextToSpeech` existe (create.roblox.com), mas a documentação não diz se fala português nem se roda no cliente; há relatos de `LoadAsync` travando em servidor publicado. Primeiro passo: um teste curto no Studio e no jogo publicado. Mono: o Roblox não tem opção de mono; tentar sons sem posição 3D com volume pela distância.

**Control Manifest Rules (this layer)**:
- Required: tudo atrás de uma opção, desligado por padrão
- Forbidden: travar a tela esperando a narração
- Guardrail: nenhum específico

---

## Acceptance Criteria

- [ ] **GIVEN** um teste no Studio e no jogo publicado, **WHEN** `AudioTextToSpeech` lê "Rolar poder" no cliente, **THEN** o resultado (fala em português, tempo até falar, se trava) fica registrado; se não funcionar, a narração vira limitação no documento com o ok do Renan.
- [ ] **GIVEN** a narração ligada e funcionando, **WHEN** o foco passa por um botão ou sai um resultado na Roleta, **THEN** o texto é lido sem atrasar o clique.
- [ ] **GIVEN** a opção mono ligada, **WHEN** um som de aliado toca à esquerda, **THEN** sai igual nos dois lados com o volume da fórmula 3 de Efeitos; se não for possível, vira limitação.

---

## Implementation Notes

- `MenuNarrator` e `MonoAudio` no cliente; registro do teste em `production/qa/evidence/acessibilidade-story-007-evidence.md`.

---

## Out of Scope

- Leitor de tela do sistema (o Roblox não permite).

---

## Files

- `src/client/Hud/MenuNarrator.luau`
- `src/client/Fx/MonoAudio.luau`
- `production/qa/evidence/acessibilidade-story-007-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: teste no Studio e no jogo publicado documentado em `production/qa/evidence/acessibilidade-story-007-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/hud-e-interface/story-003-telas-e-pedidos.md`; `production/epics/efeitos-e-sons/story-003-sons-e-volume.md`
- Unlocks: `production/epics/acessibilidade/story-008-mover-hud-e-teste.md`
