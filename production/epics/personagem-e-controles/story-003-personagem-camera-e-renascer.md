# Story 003: Personagem, câmera e renascer

> **Epic**: Personagem e controles
> **Status**: In Review
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: 2026-12-15

## Context

**GDD**: `design/gdd/personagem-e-controles.md`
**Requirement**: `TR-char-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seções 1 e 5); ADR-0006: Organização do código e testes
**ADR Decision Summary**: `CharacterAutoLoads = false` e o servidor chama `LoadCharacter` no renascer (5 s, numa tarefa própria com `pcall`); `src/character/` → `StarterCharacterScripts` com um `Health` vazio (sem regeneração do Roblox) e um LocalScript que desliga os estados `Dead` e `Swimming` do `Humanoid`; o espelho da vida nunca fica abaixo de 1 enquanto o renascer está pendente; renascer chama `MovementGuard:reset`.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: MEDIUM
**Engine Notes**: Conferir no Studio que espelhar vida 0 não toca a morte padrão; `StarterGui:SetCore("ResetButtonCallback", false)` pode falhar se chamado cedo demais (repetir com `pcall` até funcionar); `StarterPlayer.EnableMouseLockOption = false`.

**Control Manifest Rules (this layer)**:
- Required: só `Main.server`/`Main.client` mais as duas exceções de `src/character`; renascer chama `MovementGuard:reset`
- Forbidden: ler propriedades do `Humanoid` do cliente para checar estado; `task.delay` por jogador (a fila do renascer é única, no laço)
- Guardrail: o renascer entra no laço de jogo dentro de `PerfMonitor:measure`

---

## Acceptance Criteria

*From GDD `design/gdd/personagem-e-controles.md`, scoped to this story:*

- [ ] **GIVEN** o jogador morto, **WHEN** passam 5 s, **THEN** ele renasce na praça com vida cheia e recargas zeradas, e o `MovementGuard` foi zerado (spec da fila com relógio falso + conferido no Studio).
- [ ] **GIVEN** o personagem no Studio, **WHEN** o jogador aperta Shift e gira a roda do mouse, **THEN** o Shift Lock não liga e o zoom fica entre 10 e 28 studs, sem primeira pessoa.
- [ ] **GIVEN** a vida chega a 0, **WHEN** o renascer está pendente, **THEN** a barra do Roblox mostra no mínimo 1, o corpo não se desmonta e o botão de reset do menu não aparece.

---

## Implementation Notes

- `RespawnQueue.new({ clock, cfg, loadCharacter, movementGuard, health })`: fila única ordenada por hora; o laço de jogo chama `step(now)`; `LoadCharacter` roda fora do laço em `task.spawn` com `pcall` (o jogador pode ter saído).
- O `architecture.md` não dá um dono para o renascer; ADR-0007 seção 5 descreve o fluxo. Ele mora aqui em `src/server/Character/RespawnQueue.luau` e chama `Health`/`CombatState` do épico Combate por injeção.
- Ponto de renascer = ponto da praça de `shared/Config/World` (épico Área 1, história 001); enquanto ele não existe, usar o `SpawnLocation` do lugar.
- Câmera: `CameraMinZoomDistance` 10, `CameraMaxZoomDistance` 28 a partir do `ControlsConfig`.

---

## Out of Scope

- Épico Combate: `Health`, `CombatState`, `Damage.apply` e o evento `PlayerDied`.
- Épico HUD: tela de morte.
- Aumento de campo de visão na habilidade R (épico Efeitos e sons).

---

## Files

- `src/character/Health.server.luau` (vazio, de propósito)
- `src/shared/Camera/CameraSetup.luau`
- `src/server/Character/RespawnQueue.luau`
- `src/server/Character/PlayerEntities.luau`
- `src/server/Main.server.luau`
- `src/client/Main.client.luau`
- `default.project.json`
- `tests/unit/character/RespawnQueue.spec.luau`
- `tests/unit/character/PlayerEntities.spec.luau`
- `tests/unit/character/CameraSetup.spec.luau`
- `production/qa/evidence/personagem-story-003-evidence.md`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `tests/unit/character/RespawnQueue.spec.luau` passando + playtest no Studio documentado em `production/qa/evidence/personagem-story-003-evidence.md`

**Status**: [x] Testes unitários criados (417 ok no harness local); [ ] playtest no Studio aguardando o Renan (production/qa/evidence/personagem-story-003-evidence.md)

---

## Dependencies

- Depends on: `production/epics/rede-e-validacao/story-004-checagem-de-movimento.md` (`MovementGuard:reset`); `production/epics/combate/story-003-vida-e-regeneracao.md`; `production/epics/combate/story-004-estados-de-combate.md`
- Unlocks: `production/epics/personagem-e-controles/story-006-sentir-os-controles.md`

## Implementation Notes (2026-12-15)
**Status**: In Review. Falta só o playtest no Studio.
**Deviations**: `CameraSetup` ficou em `src/shared/Camera` (para os testes do servidor enxergarem); `CharacterStates.client` não foi criado (o estado vem pelos atributos já escritos pelo CombatState; a história 004 trata os bloqueios); a fila usa `LoadCharacterAsync` (a antiga `LoadCharacter` está marcada como obsoleta); o reset de recargas (`onRespawn`) e do `MovementGuard` (`resetMovement`) existem na fila mas o Main ainda não liga nenhum: não existem ainda (rede/003 e ADR-0004). O ponto de renascer é o `SpawnLocation` do lugar.
**Reviewed by**: self, no independent review (modo automático pedido pelo Renan em 2026-12-15)

## Calls beyond the design
- O personagem só é criado depois que os dados carregam (Loaded ou ReadOnly); `CharacterAutoLoads` fica desligado · aguardando revisão
- Proteção de nascimento de 1 s (`spawnProtect`) também no jogador, vida máxima pelo nível salvo · aguardando revisão
- Um script vazio `Health` em StarterCharacterScripts para o Roblox não curar a vida sozinho · aguardando revisão
- Se o jogador morre, o evento `PlayerDied` dispara e a fila agenda 5 s depois; um novo agendamento troca o anterior · aguardando revisão
