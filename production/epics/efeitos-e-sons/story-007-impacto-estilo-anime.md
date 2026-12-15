# Story 007: Impacto estilo anime: pausa, silhueta, linhas de velocidade e zoom

> **Epic**: Efeitos e sons de combate
> **Status**: Backlog (ideia aprovada pelo Renan em 2026-12-15; precisa de `/story-readiness` antes de implementar)
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Origem**: vídeos de referência enviados pelo Renan (vídeo "How to make anime hits"). Receita genérica de Roblox, sem arte ou nome de terceiros (pilar "Homenagem, não cópia").
**Engine**: Roblox (live) | **Risk**: LOW
**Regras que valem**: efeitos só no cliente de quem bateu (e pelo `Fx` para os outros); pool de peças; Neon só em núcleos, avisos e auras; vermelho só para perigo; respeitar as opções de acessibilidade (reduzir tremor e clarões).

## Receita (5 passos)

1. **Congelar**: pausa curta no golpe final (reusa o `hitstop` de 0,05 s da história 002 e do GDD, regra 7).
2. **Silhueta**: no instante da pausa, o atacante vira silhueta na cor do estilo (Espírito turquesa, Broca esmeralda).
3. **Inverter**: quadro curto com cores invertidas só no golpe final e em habilidades pesadas. **Desligado** pela opção de clarões reduzidos.
4. **Linhas de velocidade**: linhas radiais em `ImageLabel` ou `Beam` saindo do ponto de impacto.
5. **Zoom**: aproximar o campo de visão (`FieldOfView`) por ~0,1 s e voltar.

## Acceptance Criteria

- [ ] **GIVEN** o golpe final do combo, **WHEN** acerta, **THEN** os 5 passos tocam em até 0,25 s no total, só para quem bateu e para o alvo.
- [ ] **GIVEN** a opção de clarões reduzidos ligada, **WHEN** sai o golpe final, **THEN** não há inversão de cores nem flash; a pausa e o zoom suave continuam.
- [ ] **GIVEN** a opção de tremor em 0, **WHEN** sai o golpe, **THEN** não há zoom de câmera.
- [ ] **GIVEN** 8 jogadores batendo ao mesmo tempo, **WHEN** os efeitos chegam pelo `Fx`, **THEN** os passos 3 e 5 não tocam para golpes dos outros.

## Out of Scope

- Aviso vermelho de perigo (Combate, história 010): nunca é coberto por silhueta ou inversão.

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: captura retida de cada passo em `production/qa/evidence/` + aprovação do lead; a lógica de opções pode ter teste em `tests/unit/fx/`.

## Dependencies

- Depends on: `story-002-tremor-numeros-e-camera-lenta.md`, `story-001-orcamento-e-pool.md`
