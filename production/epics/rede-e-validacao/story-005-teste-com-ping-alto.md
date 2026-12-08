# Story 005: Teste com 200 ms de atraso e disputa pelo mesmo Fragmento

> **Epic**: Rede e validação no servidor
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/rede-e-validacao.md`
**Requirement**: `TR-net-001`, `TR-net-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação; ADR-0001: Acerto e esquiva com latência
**ADR Decision Summary**: Tempo do cliente fora da janela só é cortado, sem punir; previsão no cliente (anima no mesmo frame); o servidor decide quem pega primeiro.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Network Simulator do Studio; `GetNetworkPing` não vê o atraso do Studio (o ADR-0001 usa eco próprio).

**Control Manifest Rules (this layer)**:
- Required: todo tempo do cliente por `LagComp.acceptedTime`
- Forbidden: punir tempo fora da janela que não seja absurdo (> 2 s)
- Guardrail: —

---

## Acceptance Criteria

*From GDD `design/gdd/rede-e-validacao.md`, scoped to this story:*

- [ ] **GIVEN** um cliente com 200 ms de atraso simulado (Studio: Network Simulator), **WHEN** o jogador usa M1 e habilidades por 2 min, **THEN** nenhum golpe legítimo gera suspeita e a animação sai no mesmo frame do botão.
- [ ] **GIVEN** 2 jogadores perto do mesmo Fragmento do mapa, **WHEN** os dois apertam para pegar ao mesmo tempo, **THEN** só um recebe o Fragmento e o outro vê "Alguém pegou primeiro!".

---

## Implementation Notes

- Teste de playtest no Studio, registrado em `production/qa/playtest-rede.md`.
- Precisa que existam o M1/habilidades (épicos Combate e Habilidades) e o Fragmento no mapa (épico Economia); por isso fica por último na ordem.

---

## Out of Scope

- Celular e ping de 4G (Vertical Slice).

---

## Files

- `production/qa/playtest-rede.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `production/qa/playtest-rede.md` (documented playtest)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md`; `production/epics/combate/story-007-golpe-do-jogador.md`; `production/epics/habilidades-qer/story-008-areas-visiveis-e-teste.md`; `production/epics/economia/story-005-fragmento-no-mapa.md`
- Unlocks: None
