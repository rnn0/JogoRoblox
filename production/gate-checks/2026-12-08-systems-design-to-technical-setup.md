# Gate Check: Systems Design → Technical Setup

- **Date:** 2026-12-08
- **Workflow tier:** standard (rigor standard) · **Review mode:** lean · **qa.level:** standard
- **Director panel:** technical-director (TD-PHASE-GATE: CONCERNS), producer (PR-PHASE-GATE: CONCERNS)
- **Note:** the skill's settings block was not executed in this cloud session; settings were read from `project.yaml` by hand (no `workflow_overrides`, so no per-system overrides to check).

## Checklist

| Item | Status |
|---|---|
| Systems index with MVP systems enumerated (`design/gdd/systems-index.md`, required) | PASS (16 MVP of 32) |
| All MVP GDDs exist (required) | PASS (16/16; `artifact-check.sh` reports these steps as NO_CHECK, checked by hand against the index) |
| All MVP GDDs pass `/design-review` at the 5 standard sections + Formulas (required) | PASS (all 16 Approved; `gdd-structure-check.sh`: every required section present; Player Fantasy absent everywhere, advisory at standard). Lean review in one session; 8 GDDs had blocking factual inconsistencies that were fixed and re-checked in the same session (logs in `design/gdd/reviews/`) |
| Cross-GDD review report (recommended at standard) | PASS (`design/gdd/gdd-cross-review-2026-12-08.md`, verdict CONCERNS, both passes run, no blockers left) |
| Cross-GDD consistency issues resolved or accepted | PASS (C-01 to C-10 and W-01 to W-04 fixed) |
| Dependencies mapped and bidirectional | PASS (Depends On column updated to match each GDD; two potential cycles documented) |
| MVP tier defined | PASS |
| No stale GDD references | PASS (fixed in this review) |

## Verdict: CONCERNS

### Concerns
1. **Scope:** 3 L + 12 M + 1 S systems is ~11 weeks of code alone, before animation and VFX; realistic first-game pace is ~16–18 weeks against the 10–12 week target [producer].
2. **MVP grew past the concept:** the concept MVP has "1 NPC de missões"; the GDDs add 3 story NPCs, the Mestre, the Mercador with potions, and Liberar. The planned MVP re-check after the first 5 GDDs did not happen [producer].
3. **Two open design decisions** change numbers in economia, treino-e-despertar and catalogo-de-poderes: XP potion limit (D-01) and whether E/R unlock with mastery (D-02) [both].
4. **ADR-0001 must cover the defender too:** enemy hits are decided on the server when the warning fills and i-frames count only after the server accepts the dodge, so at 100–200 ms a dodge that looked on time can be hit; `perfectWindow` (0,15 s) is smaller than a round trip (combate.md 8–11, rede-e-validacao.md 12–13) [technical-director].
5. **Roll reveal can stall up to ~7 s** when a second roll falls inside `minWriteGap` (roleta-de-fragmentos.md Edge Cases × dados-do-jogador.md rule 7) [technical-director].
6. **Vertical movement unchecked** (rede-e-validacao.md formula 3 counts horizontal distance only) [technical-director].
7. **Save library open** (ProfileStore vs own code) and `BindToClose` retries (~23 s) close to Roblox's ~30 s shutdown limit [technical-director].
8. **No server performance budgets** (frame time, enemy cap, bandwidth), `State` message has no delta rule, registries are empty [technical-director].

### ADRs Technical Setup should write first
ADR-0001 hit detection under latency (attacker and defender) · ADR-0002 player data storage · ADR-0003 remote contract and validation pipeline · ADR-0004 movement authority · ADR-0005 server performance budgets · ADR-0006 code layout and testing.

### Scope-protection recommendations [producer]
1. Settle D-01 and D-02 before the first ADR.
2. Agree a cut list now, applied if hit detection or saving slips 2+ weeks: Mercador and potions, map Fragments, NPC stories beyond one, Liberar.
3. Run `/estimate` on the 3 L systems during Technical Setup; if the total passes 12 weeks, run `/scope-check` before the first sprint.

### Accepted Risks
Accepted by Renan on 2026-12-08 ("Avançar com lista de cortes"). Concerns 1–8 accepted as risks to handle in Technical Setup. Concern 3 closed the same day: XP potion limited to 2 per day, and all abilities unlocked from the start (no mastery gate). **Cut list** (moves to the Vertical Slice if hit detection or saving slips 2+ weeks, in this order): Mercador and potions, Fragmentos no mapa, NPC stories beyond one (keep Duda Topete), Liberar.

## Stage
Systems Design → **Technical Setup**
