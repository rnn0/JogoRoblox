# Roblox — Current Best Practices

## Layout (Rojo)

```
default.project.json
src/
  server/   -> ServerScriptService      (*.server.luau = Script)
  client/   -> StarterPlayerScripts      (*.client.luau = LocalScript)
  shared/   -> ReplicatedStorage.Shared  (*.luau = ModuleScript)
```

## Security

- Exploiters control the client completely. Validate every remote call on the
  server; keep currency, inventory and purchase state server-side only.
- Rate-limit remotes per player.

## Data

- DataStoreService with `UpdateAsync`, retries, session locking (ProfileStore is
  a common library for this). Save on leave and on `BindToClose`.

## Monetization

- Game Passes for permanent perks; Developer Products for consumables, with an
  idempotent `ProcessReceipt`.
- Premium Payouts reward session time from Premium players.
- Paid random items must show odds and follow Roblox policy.
- Earned Robux convert to money through DevEx (age and balance requirements
  apply; check the official page for the current rate).

## Growth

- The first 60 seconds decide retention: clear goal, instant reward.
- Session time, retention and click-through on the icon/thumbnail drive
  discovery. Test thumbnails; update regularly; use events and daily rewards.
- Track funnels with AnalyticsService.
