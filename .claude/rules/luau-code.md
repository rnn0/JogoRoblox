---
paths:
  - "src/**/*.luau"
  - "src/**/*.lua"
---

# Luau Code Rules (Roblox)

- Start every file with `--!strict` and give public functions type annotations
- Use `task.wait` / `task.spawn` / `task.defer` / `task.delay`; never the
  deprecated `wait`, `spawn`, `delay`
- Get services once at the top: `local Players = game:GetService("Players")`
- The server is authoritative: every `OnServerEvent` / `OnServerInvoke` handler
  checks argument types and ranges, and rate-limits the caller
- Never put secrets or server-only logic in `ReplicatedStorage` or client scripts
- Wrap every DataStore, MarketplaceService and HttpService call in `pcall`, with
  retries for DataStores; `ProcessReceipt` is idempotent
- Disconnect connections you no longer need, or use `Instance:Destroy()` /
  `Maid`/`Trove` cleanup, to avoid leaks
- No allocations in `Heartbeat` / `RenderStepped` hot paths; cache and reuse
- Tunable numbers (prices, rewards, cooldowns) live in a shared config module,
  not hard-coded in logic
- Run `selene` and `stylua` when they are installed; tests use TestEZ or Jest-Lua
  when the project has them
