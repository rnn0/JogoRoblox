# Roblox — Version Reference

Roblox is a live platform: the engine updates every week and has no version to
pin. What can be pinned is the tooling on the developer's machine.

| Field | Value |
|-------|-------|
| **Engine** | Roblox (Roblox Studio + Luau) |
| **`engine.version`** | `live` — the platform updates weekly |
| **Sync tool** | Rojo 7.x (7.7.0 was the newest release seen on 2026-12-08) |
| **Language** | Luau (typed, `--!strict`) |
| **Project Pinned** | 2026-12-08 |
| **LLM Knowledge Cutoff** | check the model; Roblox APIs after it may be missing |

## Recommended toolchain (all free)

- Roblox Studio — create.roblox.com
- Rojo (CLI + Studio plugin) — github.com/rojo-rbx/rojo
- Optional, installed with Rokit or Aftman: `selene` (lint), `stylua` (format),
  `wally` (packages), `luau-lsp` (editor types)

## Source of truth

Always prefer create.roblox.com/docs over memory. Monetization rules and the
DevEx exchange rate change: read
create.roblox.com/docs/production/monetization/developer-exchange before quoting numbers.
