# Spring Tower — Design Spec

**Date:** 2026-04-19
**Status:** Draft (awaiting user review)
**Project codename:** `rbx-sonic` (working dir), game title TBD

## 1. Game Concept

A 3D competitive multiplayer game on Roblox. Players stand in an empty fantasy-sky space filled with randomly placed springs that stretch infinitely upward. Touching a spring bounces the player strongly up. Players compete over how high they can climb in a round before falling.

The core aesthetic is a vast, sky-bound "look up and see wonder" feeling — content must be visible far above the player to sell the sense of "reaching into the heavens."

## 2. Decided Requirements

### 2.1 Game Mode
- **Round-based competitive matches.**
- **10–12 players per server, 3–5 minute rounds.**
- On fall: **respawn allowed**, no elimination. Server tracks each player's `maxHeight` for the round; that is the scoring metric.
- Round end: leaderboard shown, sorted by `maxHeight` descending.

### 2.2 Spring System (MVP)
- **MVP = single spring type only** (basic vertical-bounce spring).
- Future spring variants (post-MVP, for progressive extension):
  - Directional/diagonal spring
  - Charge spring (stronger if held)
  - One-shot (breaks after use)
  - Booster ring (temporary low-gravity zone)

### 2.3 Physics Feel
- **Semi-realistic.** Air control is limited (horizontal speed × 0.4 while airborne). Once launched by a spring, players can fine-tune but cannot fully redirect. Skill lives in picking entry angles and reading paths.

### 2.4 Player Collision
- **Physical collision ON.** Players can push, stand on, and be blocked by each other incidentally. No dedicated attack/knockback action.

### 2.5 Persistence
- **MVP has no persistence.** No global leaderboards, no unlocks, no cross-round memory. Scope is intentionally minimal.

### 2.6 Tech Stack
- **Luau** (Roblox's native scripting language).
- **Rojo** for filesystem ↔ Studio sync; code edited in VS Code, committed to Git.
- Studio used for world editing, play-testing, and publishing.

## 3. Architecture

### 3.1 High-Level

```
[Clients 1–12]  ←→  [Roblox Server (authoritative)]
                     │
                     ├─ RoundManager         (state machine)
                     ├─ ChunkGenerator       (procedural vertical chunks)
                     ├─ SpringService        (spring touch handlers)
                     └─ ScoreTracker         (per-player maxHeight)

[Client]
  ├─ UIController     (HUD: timer, height, leaderboard)
  └─ InputController  (air-control dampening)
```

Server is authoritative for scoring, chunk generation, spring activation, and respawn. Clients handle UI and local input feel only. No client→server RPCs in MVP — Roblox's default character replication carries movement.

### 3.2 Project Structure (Rojo)

```
rbx-sonic/
├── default.project.json
├── .gitignore
├── README.md
├── src/
│   ├── ReplicatedStorage/
│   │   ├── Shared/
│   │   │   ├── Constants.luau          # tuning: gravity, spring power, chunk size, kill plane
│   │   │   └── RemoteEvents.luau       # RemoteEvent definitions
│   │   └── SpringTypes/
│   │       └── BasicSpring.luau        # MVP spring definition
│   │
│   ├── ServerScriptService/
│   │   ├── Main.server.luau            # bootstrap
│   │   └── Services/
│   │       ├── RoundManager.luau
│   │       ├── ChunkGenerator.luau
│   │       ├── SpringService.luau
│   │       └── ScoreTracker.luau
│   │
│   ├── StarterPlayer/StarterPlayerScripts/
│   │   ├── Main.client.luau
│   │   └── Controllers/
│   │       ├── UIController.luau
│   │       └── InputController.luau
│   │
│   ├── StarterGui/
│   │   └── HUD.luau                    # HUD root
│   │
│   └── Workspace/
│       └── SpawnBase.model.json        # starting platform
│
└── docs/
    └── superpowers/specs/
        └── 2026-04-19-spring-tower-design.md
```

Principles:
- One responsibility per ModuleScript.
- Shared constants/events live in `ReplicatedStorage/Shared` so both server and client import them.
- File suffixes (`.server.luau`, `.client.luau`, `.luau`) make execution context explicit.

## 4. Component Design

### 4.1 RoundManager (server)

State machine:

```
Waiting (≥2 players, 10s countdown) → Playing (timer 3–5 min) → Ending (10s results) → Waiting ...
```

Trigger rules:
- **Waiting → Playing:** when ≥2 players are connected, start a 10-second countdown (broadcast via `RoundStateChanged`). If the player count drops below 2 during the countdown, cancel and stay Waiting. Countdown completes → Playing.
- **Playing → Ending:** either the round timer elapses, or the connected player count drops below 2.
- **Ending → Waiting:** after the 10-second results display.

Responsibilities:
- Broadcast state transitions to all clients via `RoundStateChanged` event.
- On enter Playing: reset chunks (new seed), respawn all players to spawn base, start timer, zero out `ScoreTracker`.
- On enter Ending: compute rankings, fire `RoundEnded`, freeze spawning of new chunks.
- On enter Waiting: clear world; wait for the next countdown trigger.

Edge cases:
- Player leaves mid-round: remove from tracking tables, do not affect others.
- Player joins during Playing: they spawn at the base and can participate; their `maxHeight` starts at their spawn Y.

### 4.2 ChunkGenerator (server)

- **Chunk height:** `CHUNK_HEIGHT = 100 studs` (Y axis).
- **Pre-generation distance:** when any player's `maxHeight` reaches `topChunkY - 500`, generate the next chunk. This keeps ~500 studs of content visible above the leader at all times (preserves the "sky reaching into space" feeling).
- **Initial generation:** on round start, pre-build 10 chunks (1000 studs) so players see a long vertical path from frame one.
- **Springs per chunk:** random 6–10.
- **Horizontal spawn range:** X and Z ∈ [-25, 25] studs, random per spring.
- **Starter springs:** a fixed ring of 4 basic springs at radius 12 studs around the spawn point, resting on the platform (Y = 1), created at round start so a first bounce is always reachable; never subject to cleanup.
- **Spring visual:** oversized Parts with `Material.Neon` so they read well from far away. (Color gradient by altitude is a post-MVP nice-to-have.)
- **Determinism:** round start creates `Random.new(seed)` where `seed = os.time()`. All players see the same world.
- **Cleanup:** any chunk whose top-Y is more than 500 studs below the lowest active player is destroyed to bound memory.
- **Re-creation on demand:** cleanup is not permanent. On every tick, before cleanup, any missing chunk from the chunk containing the lowest active player up through the topmost generated chunk is re-created. Layouts are deterministic per `(seed, chunkIndex)`, so a re-created chunk is identical to the original. This is required because players drop back below cleaned-up chunks routinely: a kill-plane respawn, a missed spring landing on the spawn platform, or a mid-round join all put a player at the base, where a single bounce gains at most ~112 studs and a missing chunk is 100 studs tall. Without re-creation such a player is stuck for the rest of the round and, as the new lowest player, freezes cleanup for everyone else. Re-creation starts at the lowest player's own chunk (not 500 studs below it), so there is a hysteresis band and cleanup never destroys a chunk that was just re-created.
- **Streaming:** `StreamingEnabled` is pinned to false in `default.project.json` so the whole column replicates to every client; revisit if part counts grow.
- **World ceiling:** `MAX_CHUNK_INDEX = 200` (20,000 studs) bounds pre-generation against runaway or exploited player Y.

### 4.3 SpringService (server)

- On each spawned spring Part, connect a `Touched` handler.
- Handler logic:
  1. Resolve `hit.Parent` → must contain a `Humanoid` and a `HumanoidRootPart` (HRP); bail otherwise.
  2. Only activate when HRP's `AssemblyLinearVelocity.Y <= 0` (descending or neutral) to prevent multi-touch double-launches during ascent.
  3. Apply velocity: `HRP.AssemblyLinearVelocity = Vector3.new(vx * 0.3, SPRING_POWER, vz * 0.3)`. Horizontal component is damped to 30% to prevent runaway horizontal drift.
  4. Per-player debounce: reject if `now - lastTouch[player] < 0.3s`.

Constants (in `Shared/Constants.luau`):
- `SPRING_POWER = 175` (initial tuning; adjust in playtest).
- `WORKSPACE_GRAVITY = 100` (softened for airtime feel).

### 4.4 ScoreTracker (server)

- Table keyed by `Player.UserId`: `{ maxHeight = number, current = number }`.
- Each Heartbeat, if `HRP.Position.Y > maxHeight`, update `maxHeight` and mark dirty.
- Every 0.5 seconds, flush dirty entries to all clients via `PlayerHeightUpdated` (batched — do not broadcast every frame).
- A final flush is performed when the round ends, before `RoundEnded` is fired.
- On round end: return sorted list `{ userId, maxHeight }[]` to RoundManager.
- On `PlayerRemoving`: remove the entry.
- `Leaderstats` folder exposes current and max height for the native Roblox leaderboard overlay.

### 4.5 InputController (client)

- On `RenderStepped`:
  - If `humanoid.FloorMaterial == Enum.Material.Air`, set `humanoid.WalkSpeed = BASE_SPEED * 0.4`.
  - Else, restore `humanoid.WalkSpeed = BASE_SPEED`.
- No other input handling in MVP; jump and movement use Roblox defaults.

### 4.6 UIController (client)

Receives:
- `RoundStateChanged` → swap HUD between Waiting / Playing / Ending panels; drive the timer.
- `PlayerHeightUpdated` → update the mini leaderboard (top N by maxHeight).
- `RoundEnded` → show the final ranking screen for ~10 seconds.
- Removes a player's row when they leave (`PlayerRemoving`).

HUD elements (MVP):
- Current altitude (from local HRP.Y).
- Personal max altitude (from server).
- Round timer.
- Top-3 leaderboard.

## 5. Data Flow & Networking

### 5.1 RemoteEvents

Server → Client:
- `RoundStateChanged(state, timeRemaining)` — state transitions and timer sync.
- `PlayerHeightUpdated(userId, newMaxHeight)` — batched every 0.5s.
- `RoundEnded(rankings)` — array of `{ userId, maxHeight }`.
- On join, the server pushes the current state, and during Playing/Ending also the current rankings, to that client only (`FireClient`).

Client → Server:
- None in MVP.

### 5.2 Server Loops

```
Heartbeat (60 Hz):
  for each tracked player:
    if HRP.Y < KILL_PLANE_Y:   respawn at spawn base (maxHeight preserved)
    elif HRP.Y > maxHeight:    maxHeight = HRP.Y; dirty = true

Every 0.5s:
  flushDirtyHeights()  → PlayerHeightUpdated broadcast
  checkChunkGeneration()
```

`KILL_PLANE_Y = spawnBase.Y - 100` — a safety net so a player who falls out is respawned promptly.

### 5.3 Client Loop

```
RenderStepped:
  adjustAirWalkSpeed()

On RemoteEvent → update UI.
```

## 6. Error Handling & Edge Cases

| Scenario | Handling |
|---|---|
| Spring `Touched` fires on a non-character Part | Check `Humanoid` and HRP; bail cleanly. |
| Player leaves mid-round | `PlayerRemoving` handler removes from ScoreTracker and debounce tables. |
| Round drops below 2 players | RoundManager ends round, broadcasts Ending. |
| Chunk generation overruns frame budget | Split work with `task.wait()` between chunks; profile in Studio. |
| Player teleports above existing chunks (cheat or glitch) | ChunkGenerator triggers on any tracked player's height; will still extend upward. Cheat prevention is out-of-scope for MVP. |

## 7. Testing Strategy

### 7.1 Local play testing (Studio)
- **Solo:** F5 play-test shows only the spawn platform in WAITING (`MIN_PLAYERS = 2`); gameplay checks (spring feel, respawn, HUD, air control) need the 2–4 client mode.
- **Multi-client:** Studio's "2–4 Clients" test mode for round flow, collision, leaderboard sync.

### 7.2 Unit tests (TestEZ)
Location: `src/ReplicatedStorage/Tests/`.

Worth unit-testing (pure logic only):
- `ChunkGenerator.spec.luau`
  - Same seed produces identical spring positions (reproducibility).
  - Chunk create/destroy counts match expectations as simulated player Y advances.
- `ScoreTracker.spec.luau`
  - Concurrent updates for multiple players keep `maxHeight` correct.
  - `maxHeight` is preserved across a respawn.

Roblox-API-dependent paths (Touched handlers, character replication) are not unit-tested; they are covered by playtest.

### 7.3 Pre-release manual checklist (MVP)
- [ ] Round Waiting → Playing → Ending → Waiting cycles cleanly.
- [ ] Two or more clients see consistent world and synced leaderboard.
- [ ] Falling triggers immediate respawn; `maxHeight` is preserved within the round.
- [ ] Continuous ascent past 100, 500, 1000 studs shows no chunk seam / content gap.
- [ ] World resets properly between rounds.
- [ ] A player disconnecting mid-round does not throw server errors.

### 7.4 Performance
- Use Studio's Script Performance tab during multi-client tests.
- If `ChunkGenerator` causes frame spikes, split work across frames with `task.wait()`.

## 8. Out of Scope (MVP)

Explicitly deferred:
- Extra spring types (directional, charge, one-shot, booster ring).
- Global leaderboards / `OrderedDataStore` persistence.
- Skins or character customization.
- Sound design and polish particles beyond minimal defaults.
- Matchmaking UI beyond a single server's lobby.
- Anti-cheat.
- Monetization (Robux, passes, products).

Each of these is suitable for its own follow-up spec after MVP ships.

## 9. Success Criteria for MVP

The MVP is considered done when:
1. A player can join a live server, wait for a round, play a round, and see their rank at the end — all without errors.
2. Two or more players in the same round see a consistent world and consistent scores.
3. Vertical ascent continues indefinitely with visible content ~500 studs above the leader at all times.
4. The entire pipeline — Rojo project, Luau sources, Studio world, publishable place file — is reproducible from the Git repository.

## 10. Playability tuning (2026-09-13)

A Monte-Carlo reachability analysis of the originally committed constants (gravity 100, `SPRING_POWER = 150` → bounce apex 112.5 studs and 3.0 s flight, air control 16 × 0.4 = 6.4 studs/s → ~19 studs of horizontal steering per bounce, spring disk radius 3, jump height ~12.5 studs, springs per chunk 3–6, spawn range ±50) showed the level was unplayable as configured: from the 80×80 spawn platform a jump-reachable spring existed in only ~37% of rounds, from a random spring a higher reachable spring existed only ~36% of the time, and a path from the platform to Y = 1000 existed in ~0% of rounds.
With springs per chunk 6–10, spawn range ±25 and `SPRING_POWER = 175` (apex ~153 studs, 3.5 s flight), plus a guaranteed ring of 4 starter springs on the platform, a path to Y = 1000 exists in 100% of rounds, a naive always-take-the-highest strategy reaches it in ~92%, and ~1% of springs are dead ends (so reading paths still matters).
The simulation assumes perfect steering, so real play is harder; the MVP errs generous.
These values are initial; re-tune after the first multi-client playtest.
