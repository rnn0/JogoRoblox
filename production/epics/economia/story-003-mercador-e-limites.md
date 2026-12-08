# Story 003: Mercador e limites diários

> **Epic**: Economia
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-08
> **Last Updated**: —

## Context

**GDD**: `design/gdd/economia.md`
**Requirement**: `TR-econ-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Vida, dano, estados do jogador e evento de abate (seção 7); ADR-0002: Salvamento dos dados do jogador; ADR-0003: Remotes e validação
**ADR Decision Summary**: Limites diários usam `DayClock.dayKey(os.time())` (Brasília, UTC−3, deslocamento em dados) e guardam o `dayKey` da última compra; dia novo = zera, também para quem está online. A compra `Shop.Buy(itemId)` passa no `RemoteGate` (distância do Mercador) e gasta + entrega numa função só do `PlayerData`, com gravação importante.
**ADR Version**: 2026-12-08

**Engine**: Roblox (live) | **Risk**: LOW
**Engine Notes**: Relógio injetado; `os.time()` só no `Main.server`.

**Control Manifest Rules (this layer)**:
- Required: `DayClock`; gasto e prêmio juntos; gravação importante na compra
- Forbidden: `os.date` local do servidor para o dia
- Guardrail: Missões, Economia e Fragmentos 0,5 ms/quadro

---

## Acceptance Criteria

*From GDD `design/gdd/economia.md`, scoped to this story:*

- [ ] **GIVEN** 3 Fragmentos comprados hoje, **WHEN** tenta comprar o 4º, **THEN** é recusado com "Volte amanhã (renova à meia-noite)" e nada é gasto.
- [ ] **GIVEN** 2.999 MultiChips, **WHEN** tenta comprar um Fragmento, **THEN** é recusado.
- [ ] **GIVEN** 3 Fragmentos comprados às 23:59 de Brasília, **WHEN** compra à 00:00 sem sair do jogo, **THEN** é aceito.

---

## Implementation Notes

- `DayClock.dayKey(t, cfg)` (ADR-0007) e `Shop.new({ playerData, clock, config })` com `buy(player, itemId) → ok | reason`.
- Itens do MVP: Fragmento de Poder (3.000, 3/dia), Poção de sorte (1.500, 2/dia), Poção de XP (800, 2/dia). O Mercador e as poções estão no topo da lista de corte.

---

## Out of Scope

- Épico HUD: a tela do Mercador.
- Loja rotativa e Robux (Vertical Slice).

---

## Files

- `src/shared/Time/DayClock.luau`
- `src/server/Systems/Economy/Shop.luau`
- `tests/unit/economy/DayClock.spec.luau`
- `tests/unit/economy/Shop.spec.luau`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `tests/unit/economy/DayClock.spec.luau` e `tests/unit/economy/Shop.spec.luau` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/economia/story-001-tabelas-da-economia.md`; `production/epics/dados-do-jogador/story-003-gravacao-importante.md`; `production/epics/rede-e-validacao/story-002-frequencia-recarga-e-estado.md`
- Unlocks: `production/epics/economia/story-004-pocoes.md`
