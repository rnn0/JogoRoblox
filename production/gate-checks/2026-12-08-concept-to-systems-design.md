# Gate Check: Concept → Systems Design

- **Date:** 2026-12-08
- **Workflow tier:** standard (rigor standard) · **Review mode:** lean
- **Director panel:** technical-director (TD-PHASE-GATE: CONCERNS), producer (PR-PHASE-GATE: CONCERNS)
- **Note:** the skill's settings block did not run in this session (untrusted folder); settings were read from `project.yaml` by hand.

## Checklist

| Item | Status |
|---|---|
| `design/gdd/game-concept.md` exists with content (required) | PASS |
| Game pillars defined (recommended at standard) | PASS (4 pillars + anti-pillars) |
| Visual Identity Anchor with rule + 2 principles (recommended) | PASS (provisional, awaits `/art-bible`) |
| Concept prototype REPORT.md with PROCEED (recommended) | PASS (`prototypes/luta-roleta-concept/REPORT.md`) |
| Concept reviewed, not MAJOR REVISION NEEDED | PASS (lean review: NEEDS REVISION, minor; fixes applied) |
| Core loop described | PASS |
| Target audience identified | PASS |

## Verdict: CONCERNS

### Concerns
1. MVP (~10 weeks) optimistic for a first-time solo developer [producer, technical-director].
2. MVP list and Scope Tiers table disagreed on PvP arena and purchases [producer].
3. Server-authoritative hit detection under real latency untested; prototype ran locally [technical-director].
4. Thin playtest evidence: 1 internal playtester; hypothesis signals not measured [both].
5. Displayed roll odds (including luck potions) must come from the same server-side config the roll uses (Roblox odds-disclosure rule) [technical-director].
6. Visual Identity Anchor provisional until `/art-bible` [both].

### Accepted Risks
Accepted by Renan on 2026-12-08 ("Avançar e enxugar o MVP"), with concerns 1–2 addressed the same day: MVP cut to 2–3 powers per style, PvP arena and purchases moved to the Vertical Slice, concept doc made consistent. Concerns 3–6 accepted as risks to handle in Systems Design / Technical Setup (first ADR: hit detection and latency; roll/economy GDD: single source of truth for odds).

## Stage
Concept → **Systems Design**
