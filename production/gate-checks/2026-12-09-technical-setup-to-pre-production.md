## Gate Check: Technical Setup → Pre-Production

**Date**: 2026-12-09
**Checked by**: gate-check skill
**Tier**: `workflow: standard` (rigor standard), `review_mode: lean`, `qa.level: standard`

### Run 1 (2026-12-09, 00:40 UTC) — FAIL

#### Required Artifacts: 12/13 present

- [x] Engine chosen — Roblox (live), Luau, Rojo 7.7.0
- [ ] Project config populated — `project.yaml` had engine but **no `naming` or `performance` block**, and `.claude/docs/technical-preferences.md` is still `[TO BE CONFIGURED]`. The values existed only in the control manifest and ADR-0005
- [x] Art bible `design/art/art-bible.md`, Sections 1–4
- [x] ADRs — 7, all Accepted (6 Foundation, 1 Core)
- [x] Engine reference — `docs/engine-reference/roblox/` (VERSION, current-best-practices, deprecated-apis)
- [x] Test framework — `tests/unit/`, `tests/integration/`, TestKit + runner (ADR-0006)
- [x] CI workflow — `.github/workflows/tests.yml` (Checks: StyLua, selene, luau-lsp, rojo build), green on main
- [x] Example test — `tests/unit/testkit/TestKit.spec.luau`
- [x] `docs/architecture/architecture.md`
- [x] `docs/architecture/requirements-traceability.md`
- [x] `/architecture-review` report — `architecture-review-2026-12-08.md`, `Mode: full`
- [x] `design/accessibility-requirements.md` — tier **Comprehensive** committed (Renan, 2026-12-09)
- [x] `design/ux/interaction-patterns.md` — 18 patterns

#### Quality Checks

- [x] Architecture decisions cover core systems (hit detection, save, remotes, movement, performance, layout/tests, health/damage)
- [ ] Naming conventions and performance budgets in technical preferences — same finding as the config item
- [x] Accessibility tier defined
- [ ] At least one screen's UX spec started — none yet (recommended at `standard`: CONCERNS)
- [x] All ADRs have Engine Compatibility and GDD Requirements sections (`adr-status.sh`: 0 missing)
- [x] No ADR uses a deprecated API (only mentions are "never use `BodyVelocity`")
- [x] ADR dependency graph has no cycles (`adr-dep-graph.sh`: ORDER 0001 → 0007)
- [x] Zero Foundation gaps in traceability (Foundation partials: TR-catalog-001, TR-data-006 (VS))
- [?] Example test actually runs — the runner needs Roblox Studio; not run yet: **MANUAL CHECK NEEDED** (Renan)

#### Blockers

1. **Project config** — add `naming`, `performance` (and `platform`) to `project.yaml` from the control manifest and ADR-0005.
2. **Example test never run** — run the test place in Studio and confirm `[Testes] 5 ok, 0 falharam`.

#### Recommendations

- Start one screen spec (`/ux-design hud`) during Pre-Production; it is required at the Production gate.
- The traceability index's count line was stale (38/11/5); fixed to 49/4/1.
- Add `TR-a11y-*` entries to the registry at the next `/architecture-review`.

#### Director Panel

Not run on Run 1: the gate already failed on a required artifact. The panel (`technical-director`, `producer` at `standard`) runs on the re-check.

#### Verdict: FAIL

---

### Run 2 (2026-12-09, 02:50 UTC) — CONCERNS

#### Blockers from Run 1

1. **Project config**: fixed. `project.yaml` now has `platform`, `naming`, `performance` and `commands.build` (PR #24).
2. **Example test**: run by Renan in Roblox Studio. The Output showed `[Testes] 5 ok, 0 falharam (1 arquivos de teste)`. Evidence: `production/qa/evidence/2026-12-09-testkit-studio-run.png`. (He pressed Play instead of Run, so his avatar fell forever. That is expected: the test place has no floor.)

#### Required Artifacts: 13/13 present

#### Quality Checks

Every item now passes except "At least one screen's UX spec started". That one is recommended at `standard`, so it is a concern and not a blocker.

#### Director Panel Assessment

Technical Director: CONCERNS
  - The architecture is sound: 7 ADRs Accepted, and traceability is 49 covered, 4 partial, 1 gap out of 54.
  - Unit tests do not run in CI. ADR-0006 records this as an exception; revisit it before Production.
  - TR-a11y entries are missing from the registry, and there is no screen UX spec yet.
  - ADR-0001 has been checked only at low ping. High latency must be tested in the Vertical Slice playtest.
  - The story that creates `place/Despertar.rbxl` must write down how the map and the Rojo code become one playable place.

Producer: CONCERNS
  - The MVP is large: 111 stories across 17 epics, against about 10 to 12 weeks for the first playable. Real velocity is not known yet.
  - The Comprehensive accessibility tier added 8 stories and nothing was cut to make room.
  - The cut list only fires if hit detection or save slips. Add a velocity check after the first 2 sprints.
  - Mobile is a blind spot because Renan has no phone that runs Roblox. Use the Studio device emulator or find a tester.
  - If ADR-0001 fails at high latency, it hits combat (10 stories) and abilities (8 stories).
  - The first prototype should cut through the dependency chain (net, combat, one enemy, roll).

Panel: 2 of 4 (`workflow: standard`). The Creative and Art perspectives were not consulted. To get the full panel, raise `modes.rigor` to `full`.

#### Verdict: CONCERNS

No blockers remain. Moving to Pre-Production needs Renan to explicitly accept the risks above.

### Accepted Risks

Accepted by Renan on 2026-12-09 ("Aceitar e avançar"):

1. The MVP is large (111 stories, unknown velocity). Mitigation: measure velocity over the first 2 sprints, then re-plan.
2. The Comprehensive accessibility tier added 8 stories with no cuts.
3. ADR-0001 is validated only at low ping. The high-latency check happens in the Vertical Slice playtest.
4. There is no mobile device for testing. Use the Studio device emulator or a tester.
5. There is no screen UX spec yet. Write `/ux-design hud` during Pre-Production.
6. TR-a11y entries are missing from the registry. Add them at the next `/architecture-review`.
7. Unit tests do not run in CI (ADR-0006 exception). Revisit before Production.

Stage set to **Pre-Production**.
