# Story 003: Grupos de som, distância e som de impacto

> **Epic**: Efeitos e sons de combate
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Requirement**: `TR-fx-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Remotes e validação de pedidos no servidor
**ADR Decision Summary**: O som de saída toca na hora no cliente (previsão); o som de impacto só toca quando o servidor confirma o acerto; um golpe negado (`Result` Denied) não toca impacto.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: `SoundGroup` por grupo (Perigo, Seus golpes, Chefe, Aliados, Interface, Música, Ambiente); a lógica de volume e vozes é pura.

**Control Manifest Rules (this layer)**:
- Required: impacto só com confirmação; volumes em `Config/Fx`
- Forbidden: desligar o som de aviso pelas opções
- Guardrail: no máximo 24 vozes

---

## Acceptance Criteria

*From GDD `design/gdd/efeitos-e-sons.md`, scoped to this story:*

- [ ] **GIVEN** um som de aliado a 50 studs com volume de grupo 0,5, **WHEN** toca, **THEN** o volume é 0,25.
- [ ] **GIVEN** um golpe que o servidor nega, **WHEN** a resposta chega, **THEN** o som de saída tocou e o de impacto não toca.
- [ ] **GIVEN** 30 sons pedidos de uma vez e o mesmo som 6 vezes em 0,1 s, **WHEN** o mixer aplica os limites, **THEN** tocam no máximo 24, cortando Aliados mais longe primeiro, e o mesmo som toca no máximo 4 vezes.

---

## Implementation Notes

- `SoundMixer.new({ config, clock })` com a fórmula 3 do GDD (`dMin` 10, `dMax` 90); Perigo e Seus golpes não atenuam.
- Abafamento: com som de Perigo ou momento clipável, Música e Ambiente caem 6 dB por 1 s.

---

## Out of Scope

- A escolha das músicas (pergunta aberta do GDD para a Pré-produção).

---

## Files

- `src/client/Fx/SoundMixer.luau`
- `tests/unit/fx/SoundMixer.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/fx/SoundMixer.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`; `production/epics/combate/story-007-golpe-do-jogador.md`
- Unlocks: `production/epics/efeitos-e-sons/story-005-impactos-e-momentos.md`
