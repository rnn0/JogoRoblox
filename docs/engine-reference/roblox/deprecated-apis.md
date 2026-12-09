# Roblox — Deprecated APIs

Last verified: 2026-12-09 (from the model's knowledge; confirm each row on
create.roblox.com/docs before relying on it — Roblox updates every week)

If an agent suggests any API in the "Deprecated" column, it MUST be replaced
with the "Use Instead" column. `selene` (`std = "roblox"`) flags most of these
in CI.

## Scheduling

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `wait()` | `task.wait()` | Old one throttles and is imprecise |
| `spawn(f)` | `task.spawn(f)` / `task.defer(f)` | |
| `delay(t, f)` | `task.delay(t, f)` | |
| `RunService.Stepped` | `RunService.PreSimulation` | Heartbeat stays valid; ADR-0005 uses one Heartbeat |
| `RunService.RenderStepped` | `RunService.PreRender` | Client only |

## Physics and Movement

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `BodyVelocity` | `LinearVelocity` | Constraint-based movers |
| `BodyPosition` | `AlignPosition` | |
| `BodyGyro` | `AlignOrientation` | |
| `BodyForce` / `BodyThrust` | `VectorForce` | |
| `BodyAngularVelocity` | `AngularVelocity` | |

## Queries

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `Workspace:FindPartOnRay*` | `Workspace:Raycast(origin, direction, RaycastParams)` | ADR-0004 wall ray uses this |
| `Workspace:FindPartsInRegion3*` | `Workspace:GetPartBoundsInBox` / `GetPartsInPart` / `GetPartBoundsInRadius` | Takes `OverlapParams` |
| `Ray.new` for queries | `Workspace:Raycast` | `Ray` still exists as a value type |

## Characters and Animation

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `Humanoid:LoadAnimation()` | `Animator:LoadAnimation()` | `Humanoid.Animator` |
| `Player:GetMouse()` / `Mouse` | `UserInputService` / `ContextActionService` | Needed for key remapping (accessibility) |

## Chat and Text

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| Legacy chat (`Chat` service, `LegacyChatService`) | `TextChatService` | Server announcements (ADR-0007 Result("Announce")) go through TextChatService |
| `Chat:Chat()` bubbles | `TextChatService:DisplayBubble()` | |

## Instances and Events

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `Instance:Remove()` | `Instance:Destroy()` | |
| `:connect()` (lowercase) | `:Connect()` | Same for `:wait()` → `:Wait()`, `:disconnect()` → `:Disconnect()` |
| `Instance.new(class, parent)` | `Instance.new(class)` then set properties, then `Parent` last | Discouraged, not removed: parent-first is slow |

## Monetization

| Deprecated | Use Instead | Notes |
|------------|-------------|-------|
| `MarketplaceService:PlayerOwnsAsset()` for Game Passes | `MarketplaceService:UserOwnsGamePassAsync()` | Wrap in `pcall` |
