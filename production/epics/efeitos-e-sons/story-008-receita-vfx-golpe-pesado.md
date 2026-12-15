# Story 008: Receita de VFX do golpe pesado (carga, raios, rastro, impacto, chão)

> **Epic**: Efeitos e sons de combate
> **Status**: Backlog (ideia aprovada pelo Renan em 2026-12-15; precisa de `/story-readiness` antes de implementar)
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/efeitos-e-sons.md`
**Origem**: vídeos de referência enviados pelo Renan (tutorial em português de VFX de soco). Receita genérica de Roblox, sem arte ou nome de terceiros (pilar "Homenagem, não cópia").
**Engine**: Roblox (live) | **Risk**: LOW
**Regras que valem**: efeitos só no cliente de quem bateu (e pelo `Fx` para os outros); pool de peças; Neon só em núcleos, avisos e auras; vermelho só para perigo; respeitar as opções de acessibilidade (reduzir tremor e clarões).

## Receita (5 peças, todas nativas do Studio)

1. **Carga**: `ParticleEmitter` com partículas indo para dentro, junto de uma barra de energia.
2. **Raios**: `Beam` com textura de raio, 2 pontos e troca de forma por quadro (efeito do Insano / Prisma Negro).
3. **Rastro**: `Trail` seguindo o braço ou punho; a velocidade do golpe define o comprimento.
4. **Impacto**: clarão curto + anel 3D (`Mesh`) que cresce e some (onda de choque).
5. **Chão**: rachadura, fumaça e pedrinhas (3 peças, vindas do pool).

## Acceptance Criteria

- [ ] **GIVEN** uma habilidade pesada de cada estilo (Espírito Guardião, Broca Espiral), **WHEN** é usada, **THEN** toca a receita na cor do estilo; vermelho não aparece.
- [ ] **GIVEN** o celular, **WHEN** tocam as 5 peças, **THEN** no máximo 12 peças Neon visíveis e nenhuma peça nova é criada (tudo vem do pool).
- [ ] **GIVEN** o orçamento cheio (história 001), **WHEN** chega o efeito de um aliado longe, **THEN** ele cai na versão simples (sem carga e sem raios).
- [ ] **GIVEN** a área do golpe, **WHEN** o efeito toca, **THEN** a área de acerto continua legível (regra: toda habilidade mostra sua área).

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: captura retida de cada peça em `production/qa/evidence/`; aprovação do lead.

## Dependencies

- Depends on: `story-001-orcamento-e-pool.md`, `story-005-impactos-e-momentos.md`
