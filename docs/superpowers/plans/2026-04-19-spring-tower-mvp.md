# Spring Tower MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable 3D Roblox competitive spring-jumping game where 10–12 players in a 3–5 minute round climb as high as possible via randomly placed springs in an infinite vertical fantasy-sky world.

**Architecture:** Server-authoritative Roblox game using Luau. ModuleScript services on the server (RoundManager, ChunkGenerator, SpringService, ScoreTracker) coordinate via direct calls; clients handle UI and local air-control dampening only. World content is procedurally generated in 100-stud vertical chunks, pre-generated 500 studs ahead of the top player.

**Tech Stack:**
- **Luau** (Roblox's scripting language; Lua 5.1 + type annotations)
- **Rojo 7+** (filesystem ↔ Roblox Studio sync)
- **Rokit** (toolchain pinning, successor to Aftman)
- **TestEZ** (unit testing in Luau, runs inside Roblox)
- **Roblox Studio** (editor + play-test runtime)

**Spec:** `docs/superpowers/specs/2026-04-19-spring-tower-design.md`

---

## Prerequisites (before Task 1)

The engineer must have installed:
1. **Roblox Studio** — Download from https://create.roblox.com (free, requires Roblox account). Runs on Windows/macOS only.
2. **A terminal with `curl` and a POSIX shell** — macOS terminal or Linux shell works.

Everything else (Rojo, TestEZ) is installed via the plan.

---

## Task 1: Install Rokit toolchain and Rojo plugin

Rokit manages versioned dev tools (like `asdf` or `nvm` but for Luau ecosystem). Rojo syncs files between this repo and Roblox Studio.

**Files:**
- Create: `rokit.toml`

- [ ] **Step 1: Install Rokit**

Run:
```bash
curl --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | sh
```

Close and reopen the terminal so `rokit` is on PATH. Verify:
```bash
rokit --version
```
Expected: a version string like `rokit 1.x.x`.

- [ ] **Step 2: Create `rokit.toml` pinning Rojo**

Create file `rokit.toml` in repo root:
```toml
[tools]
rojo = "rojo-rbx/rojo@7.4.4"
```

- [ ] **Step 3: Install pinned tools**

Run from repo root:
```bash
rokit install --no-trust-check
```
(The flag skips interactive "trust this tool?" prompts in a fresh checkout.)

Verify:
```bash
rojo --version
```
Expected: `Rojo 7.4.4`.

- [ ] **Step 4: Install the Rojo Studio plugin**

Run:
```bash
rojo plugin install
```
This installs the Rojo sync plugin into the user's Roblox Studio plugin folder. It becomes visible in Studio's Plugins tab on the next Studio launch.

- [ ] **Step 5: Commit**

```bash
git add rokit.toml
git commit -m "chore: pin rojo 7.4.4 via rokit"
```

---

## Task 2: Create Rojo project and source tree skeleton

Defines which filesystem folders map to which Roblox service, and creates all empty folders the plan will fill.

**Files:**
- Create: `default.project.json`
- Create: `README.md`
- Create: `src/ReplicatedStorage/` (folder)
- Create: `src/ServerScriptService/` (folder)
- Create: `src/StarterPlayer/StarterPlayerScripts/` (folder)
- Create: `src/StarterGui/` (folder)
- Create: `src/Workspace/` (folder)

- [ ] **Step 1: Write `default.project.json`**

Create file at repo root:
```json
{
  "name": "spring-tower",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "$path": "src/ReplicatedStorage"
    },
    "ServerScriptService": {
      "$path": "src/ServerScriptService"
    },
    "StarterPlayer": {
      "$className": "StarterPlayer",
      "StarterPlayerScripts": {
        "$path": "src/StarterPlayer/StarterPlayerScripts"
      }
    },
    "StarterGui": {
      "$path": "src/StarterGui"
    },
    "Workspace": {
      "$path": "src/Workspace",
      "$properties": {
        "Gravity": 100
      }
    },
    "Lighting": {
      "$properties": {
        "Ambient": [0.45, 0.55, 0.7],
        "OutdoorAmbient": [0.5, 0.6, 0.75],
        "ClockTime": 14,
        "GeographicLatitude": 41
      }
    }
  }
}
```

- [ ] **Step 2: Create placeholder folders with `.gitkeep`**

```bash
mkdir -p src/ReplicatedStorage/Shared
mkdir -p src/ReplicatedStorage/SpringTypes
mkdir -p src/ReplicatedStorage/Tests
mkdir -p src/ServerScriptService/Services
mkdir -p src/StarterPlayer/StarterPlayerScripts/Controllers
mkdir -p src/StarterGui
mkdir -p src/Workspace
touch src/ReplicatedStorage/Shared/.gitkeep
touch src/ReplicatedStorage/SpringTypes/.gitkeep
touch src/ReplicatedStorage/Tests/.gitkeep
touch src/ServerScriptService/Services/.gitkeep
touch src/StarterPlayer/StarterPlayerScripts/Controllers/.gitkeep
touch src/StarterGui/.gitkeep
touch src/Workspace/.gitkeep
```

- [ ] **Step 3: Write `README.md`**

Create file at repo root:
````markdown
# Spring Tower

A 3D Roblox competitive game where players bounce on randomly placed springs to climb as high as possible in a fantasy-sky world. See `docs/superpowers/specs/2026-04-19-spring-tower-design.md` for the design.

## Prerequisites

- Roblox Studio (Windows/macOS): https://create.roblox.com
- Rokit (installs pinned tools): https://github.com/rojo-rbx/rokit

## Development setup

```bash
# Install pinned tools (rojo)
rokit install

# Install the Rojo plugin into Studio (one-time)
rojo plugin install

# Start the sync server
rojo serve
```

Then in Studio:
1. Open a blank baseplate.
2. Plugins tab → Rojo → Connect.
3. Edit files in `src/` and changes sync live into Studio.

## Play test

Press **Play** (F5) in Studio. For multi-client testing, Test tab → Clients and Servers → set to 2+ and Start.

## Layout

- `src/ReplicatedStorage/Shared/` — constants and RemoteEvents shared by server and client
- `src/ServerScriptService/Services/` — server-side game logic
- `src/StarterPlayer/StarterPlayerScripts/Controllers/` — client-side UI and input
- `src/Workspace/` — scene content (spawn base)
- `docs/` — design spec and implementation plan
````

- [ ] **Step 4: Verify Rojo can parse the project**

```bash
rojo build default.project.json --output /tmp/spring-tower-smoke.rbxl
```
Expected: command exits 0 and writes a file. If it errors on an empty `$path`, it's because the folder has no children — the `.gitkeep` touch in Step 2 should prevent this, but if you still see errors, create a tiny placeholder file like `src/Workspace/_placeholder.model.json` with content `{"className":"Folder"}`.

Delete the smoke output:
```bash
rm /tmp/spring-tower-smoke.rbxl
```

- [ ] **Step 5: Commit**

```bash
git add default.project.json README.md src/
git commit -m "chore: scaffold rojo project and source tree"
```

---

## Task 3: Shared Constants module

Single source of truth for tuning values referenced across services. Any gameplay tuning later happens by editing this file.

**Files:**
- Create: `src/ReplicatedStorage/Shared/Constants.luau`

- [ ] **Step 1: Write `Constants.luau`**

Create file `src/ReplicatedStorage/Shared/Constants.luau`:
```luau
--!strict
-- Single source of truth for gameplay tuning.
-- Mirror changes to Workspace.Gravity in default.project.json when adjusting WORKSPACE_GRAVITY.

local Constants = {}

-- World generation
Constants.CHUNK_HEIGHT = 100          -- studs per vertical chunk
Constants.INITIAL_CHUNKS = 10         -- pre-generated at round start
Constants.PRE_GEN_DISTANCE = 500      -- generate next chunk when leader reaches topY - this
Constants.CLEANUP_DISTANCE = 500      -- destroy chunks this far below lowest player
Constants.SPRINGS_PER_CHUNK_MIN = 6
Constants.SPRINGS_PER_CHUNK_MAX = 10
Constants.SPAWN_RANGE_XZ = 25         -- springs placed within [-N, +N] on X and Z (a 50x50 column)

-- Starter springs: a fixed ring on the spawn platform so a first bounce is always reachable
Constants.STARTER_SPRING_COUNT = 4
Constants.STARTER_SPRING_RADIUS = 12  -- studs from the spawn point
Constants.STARTER_SPRING_Y = 1        -- disk centre; the 2-stud-thick spring sits on the platform top (Y = 0)

-- Spring physics
Constants.SPRING_POWER = 175          -- upward velocity applied on touch (apex ~153 studs at gravity 100)
Constants.SPRING_HORIZONTAL_DAMP = 0.3 -- retain 30% of incoming horizontal velocity
Constants.SPRING_DEBOUNCE_SECONDS = 0.3 -- per-player cooldown per spring

-- Player physics
Constants.BASE_WALK_SPEED = 16
Constants.AIR_WALK_SPEED_MULT = 0.4
Constants.WORKSPACE_GRAVITY = 100

-- Round timing (seconds)
Constants.ROUND_COUNTDOWN_SECONDS = 10
Constants.ROUND_PLAYING_SECONDS = 180
Constants.ROUND_ENDING_SECONDS = 10
Constants.MIN_PLAYERS = 2

-- Kill plane and spawn
Constants.SPAWN_BASE_Y = 0
Constants.KILL_PLANE_Y = -100         -- absolute Y below which player respawns

-- Leaderboard
Constants.HEIGHT_FLUSH_INTERVAL = 0.5
Constants.TOP_N_LEADERBOARD = 3

return Constants
```

- [ ] **Step 2: Commit**

```bash
git add src/ReplicatedStorage/Shared/Constants.luau
git commit -m "feat: add shared Constants module"
```

---

## Task 4: RemoteEvents module

Idempotent RemoteEvent creation in ReplicatedStorage, exposed as a typed table for use by server and client. Idempotence matters because this module may be required from multiple server scripts. The client must never create the events itself: a client-created RemoteEvent is local-only and never receives server fires, so on the client the module waits for the server-created instance to replicate instead.

**Files:**
- Create: `src/ReplicatedStorage/Shared/RemoteEvents.luau`

- [ ] **Step 1: Write `RemoteEvents.luau`**

Create file `src/ReplicatedStorage/Shared/RemoteEvents.luau`:
```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Server: create the RemoteEvent if it does not already exist (idempotent across
-- server scripts). Client: never create one -- a client-made RemoteEvent is local
-- only and would never receive server fires -- instead wait for the server-created
-- instance to replicate (one-time yield at module init).
local function ensure(name: string): RemoteEvent
    if RunService:IsClient() then
        local replicated = ReplicatedStorage:WaitForChild(name)
        assert(replicated:IsA("RemoteEvent"), `ReplicatedStorage.{name} is not a RemoteEvent`)
        return replicated
    end
    local existing = ReplicatedStorage:FindFirstChild(name)
    if existing and existing:IsA("RemoteEvent") then
        return existing
    end
    local event = Instance.new("RemoteEvent")
    event.Name = name
    event.Parent = ReplicatedStorage
    return event
end

local RemoteEvents = {
    RoundStateChanged = ensure("RoundStateChanged"),
    PlayerHeightUpdated = ensure("PlayerHeightUpdated"),
    RoundEnded = ensure("RoundEnded"),
}

return RemoteEvents
```

- [ ] **Step 2: Commit**

```bash
git add src/ReplicatedStorage/Shared/RemoteEvents.luau
git commit -m "feat: add RemoteEvents module"
```

---

## Task 5: Install TestEZ and set up the test runner

TestEZ runs Luau unit tests inside Roblox. We use a TestRunner script that executes on server start in Studio only (not in production).

Design note: Server Scripts only auto-execute if they live under `ServerScriptService` — a Script in `ReplicatedStorage` is replicated to clients but never runs. So the runner itself lives in `ServerScriptService`, while the TestEZ library and `*.spec.luau` files live in `ReplicatedStorage/Tests` so they're shareable and testable across server/client boundaries later.

**Files:**
- Create: `src/ReplicatedStorage/Tests/TestEZ/` (vendored TestEZ source)
- Create: `src/ServerScriptService/TestRunner.server.luau`

- [ ] **Step 1: Download TestEZ 1.1.0 sources**

TestEZ releases include a Rojo-compatible source folder. Download and extract:
```bash
curl -L -o /tmp/testez.zip https://github.com/Roblox/testez/archive/refs/tags/v1.1.0.zip
unzip -q /tmp/testez.zip -d /tmp/
mkdir -p src/ReplicatedStorage/Tests/TestEZ
cp -R /tmp/testez-1.1.0/src/* src/ReplicatedStorage/Tests/TestEZ/
rm -rf /tmp/testez.zip /tmp/testez-1.1.0
```

The resulting tree must have `src/ReplicatedStorage/Tests/TestEZ/init.lua` (or `init.luau`) as the module root. If the files have `.lua` extension, Rojo handles them — no rename needed.

- [ ] **Step 2: Write `TestRunner.server.luau`**

Create file `src/ServerScriptService/TestRunner.server.luau`:
```luau
--!strict
-- Runs TestEZ specs on server start when in Studio.
-- All files matching *.spec.luau under ReplicatedStorage/Tests are auto-discovered.

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
    return
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local testsRoot = ReplicatedStorage:WaitForChild("Tests")

local TestEZ = require(testsRoot:WaitForChild("TestEZ"))

local results = TestEZ.TestBootstrap:run({ testsRoot }, TestEZ.Reporters.TextReporter)

if results.failureCount > 0 then
    warn(("[TestEZ] %d failure(s) out of %d"):format(results.failureCount, results.totalCount))
else
    print(("[TestEZ] all %d tests passed"):format(results.successCount))
end
```

Rojo infers the script class from the filename: `.server.luau` → `Script`, `.client.luau` → `LocalScript`, bare `.luau` → `ModuleScript`. Living under `ServerScriptService` means Roblox auto-executes it on server start.

- [ ] **Step 3: Verify the runner starts cleanly**

With no specs written yet, the runner should complete and print `[TestEZ] all 0 tests passed`.

Start Rojo:
```bash
rojo serve
```
Open Studio → File → New → Baseplate. Rojo plugin → Connect. Press Play (F5). Open View → Output. Expected: line `[TestEZ] all 0 tests passed`.

Stop Play. Stop `rojo serve` with Ctrl+C.

- [ ] **Step 4: Commit**

```bash
git add src/ReplicatedStorage/Tests/ src/ServerScriptService/TestRunner.server.luau
git commit -m "test: vendor TestEZ 1.1.0 and add auto-discovery runner"
```

---

## Task 6: ScoreTracker module (TDD)

Pure-logic module: tracks per-player `maxHeight`, produces dirty-flag batches and sorted rankings. No Roblox API dependency, so fully unit-testable.

**Files:**
- Create: `src/ReplicatedStorage/Tests/ScoreTracker.spec.luau`
- Create: `src/ServerScriptService/Services/ScoreTracker.luau`

Note: the spec file requires `ScoreTracker` from `ServerScriptService`, which in Roblox is not visible to clients. TestEZ runs on the server side via the bootstrap, so this is fine.

- [ ] **Step 1: Write the failing tests**

Create file `src/ReplicatedStorage/Tests/ScoreTracker.spec.luau`:
```luau
--!strict
return function()
    local ServerScriptService = game:GetService("ServerScriptService")
    local ScoreTracker = require(ServerScriptService.Services.ScoreTracker)

    describe("ScoreTracker", function()
        beforeEach(function()
            ScoreTracker.reset()
        end)

        it("records initial max height for a registered player", function()
            ScoreTracker.register(1, 5)
            expect(ScoreTracker.getMaxHeight(1)).to.equal(5)
        end)

        it("updates max height when new height is higher", function()
            ScoreTracker.register(1, 5)
            local updated = ScoreTracker.update(1, 10)
            expect(updated).to.equal(true)
            expect(ScoreTracker.getMaxHeight(1)).to.equal(10)
        end)

        it("does not update when new height is lower or equal", function()
            ScoreTracker.register(1, 10)
            expect(ScoreTracker.update(1, 5)).to.equal(false)
            expect(ScoreTracker.update(1, 10)).to.equal(false)
            expect(ScoreTracker.getMaxHeight(1)).to.equal(10)
        end)

        it("tracks multiple players independently", function()
            ScoreTracker.register(1, 0)
            ScoreTracker.register(2, 0)
            ScoreTracker.update(1, 100)
            ScoreTracker.update(2, 50)
            expect(ScoreTracker.getMaxHeight(1)).to.equal(100)
            expect(ScoreTracker.getMaxHeight(2)).to.equal(50)
        end)

        it("flushDirty returns only changed entries and clears the dirty flag", function()
            ScoreTracker.register(1, 0)
            ScoreTracker.register(2, 0)
            ScoreTracker.update(1, 50)
            local first = ScoreTracker.flushDirty()
            expect(first[1]).to.equal(50)
            expect(first[2]).to.equal(nil)
            local second = ScoreTracker.flushDirty()
            expect(next(second)).to.equal(nil)
        end)

        it("returns rankings sorted descending by max height", function()
            ScoreTracker.register(1, 0)
            ScoreTracker.register(2, 0)
            ScoreTracker.register(3, 0)
            ScoreTracker.update(1, 100)
            ScoreTracker.update(2, 300)
            ScoreTracker.update(3, 200)
            local rankings = ScoreTracker.getRankings()
            expect(rankings[1].userId).to.equal(2)
            expect(rankings[2].userId).to.equal(3)
            expect(rankings[3].userId).to.equal(1)
        end)

        it("unregister removes the player from rankings", function()
            ScoreTracker.register(1, 50)
            ScoreTracker.register(2, 100)
            ScoreTracker.unregister(1)
            local rankings = ScoreTracker.getRankings()
            expect(#rankings).to.equal(1)
            expect(rankings[1].userId).to.equal(2)
        end)

        it("update on an unregistered player returns false and does not create an entry", function()
            local updated = ScoreTracker.update(99, 50)
            expect(updated).to.equal(false)
            expect(ScoreTracker.getMaxHeight(99)).to.equal(nil)
        end)
    end)
end
```

- [ ] **Step 2: Run tests — expect failure**

Start `rojo serve`, connect in Studio, press Play. Output expected to show TestEZ errors like `ScoreTracker is not a valid member of Services` (module not written yet). Stop Play.

- [ ] **Step 3: Write minimal implementation**

Create file `src/ServerScriptService/Services/ScoreTracker.luau`:
```luau
--!strict
local ScoreTracker = {}

type Entry = {
    maxHeight: number,
    dirty: boolean,
}

local entries: {[number]: Entry} = {}

function ScoreTracker.reset()
    entries = {}
end

function ScoreTracker.register(userId: number, initialY: number)
    entries[userId] = { maxHeight = initialY, dirty = false }
end

function ScoreTracker.unregister(userId: number)
    entries[userId] = nil
end

function ScoreTracker.update(userId: number, y: number): boolean
    local entry = entries[userId]
    if not entry then
        return false
    end
    if y > entry.maxHeight then
        entry.maxHeight = y
        entry.dirty = true
        return true
    end
    return false
end

function ScoreTracker.getMaxHeight(userId: number): number?
    local entry = entries[userId]
    return if entry then entry.maxHeight else nil
end

function ScoreTracker.flushDirty(): {[number]: number}
    local updates: {[number]: number} = {}
    for userId, entry in entries do
        if entry.dirty then
            updates[userId] = entry.maxHeight
            entry.dirty = false
        end
    end
    return updates
end

function ScoreTracker.getRankings(): {{userId: number, maxHeight: number}}
    local list = {}
    for userId, entry in entries do
        table.insert(list, { userId = userId, maxHeight = entry.maxHeight })
    end
    table.sort(list, function(a, b)
        return a.maxHeight > b.maxHeight
    end)
    return list
end

return ScoreTracker
```

- [ ] **Step 4: Run tests — expect pass**

Press Play in Studio. Output expected to show `[TestEZ] all 8 tests passed` (or similar count). Stop Play.

- [ ] **Step 5: Commit**

```bash
git add src/ReplicatedStorage/Tests/ScoreTracker.spec.luau src/ServerScriptService/Services/ScoreTracker.luau
git commit -m "feat: add ScoreTracker service with unit tests"
```

---

## Task 7: ChunkGenerator pure logic (TDD)

Generates deterministic spring positions for a given `(seed, chunkIndex)`. Pure function — no Roblox API.

**Files:**
- Create: `src/ReplicatedStorage/Tests/ChunkLayout.spec.luau`
- Create: `src/ReplicatedStorage/Shared/ChunkLayout.luau`

Note: the pure layout logic lives in `ReplicatedStorage/Shared` so the unit test (which runs in ReplicatedStorage's test tree) can require it without reaching into ServerScriptService. The Roblox-dependent wrapper comes in a later task.

- [ ] **Step 1: Write the failing tests**

Create file `src/ReplicatedStorage/Tests/ChunkLayout.spec.luau`:
```luau
--!strict
return function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local ChunkLayout = require(ReplicatedStorage.Shared.ChunkLayout)

    describe("ChunkLayout.generate", function()
        it("is deterministic: same seed and chunk index produce identical layout", function()
            local a = ChunkLayout.generate(12345, 0)
            local b = ChunkLayout.generate(12345, 0)
            expect(#a).to.equal(#b)
            for i = 1, #a do
                expect(a[i].X).to.equal(b[i].X)
                expect(a[i].Y).to.equal(b[i].Y)
                expect(a[i].Z).to.equal(b[i].Z)
            end
        end)

        it("produces different layouts for different chunk indices with the same seed", function()
            local a = ChunkLayout.generate(12345, 0)
            local b = ChunkLayout.generate(12345, 1)
            -- At least one position must differ; compare Ys (different chunks live at different Y)
            expect(a[1].Y == b[1].Y).to.equal(false)
        end)

        it("places between 3 and 6 springs per chunk inclusive", function()
            for idx = 0, 19 do
                local layout = ChunkLayout.generate(42, idx)
                expect(#layout >= 3).to.equal(true)
                expect(#layout <= 6).to.equal(true)
            end
        end)

        it("places springs within the chunk's Y band and XZ spawn range", function()
            local Constants = require(ReplicatedStorage.Shared.Constants)
            local chunkIndex = 3
            local layout = ChunkLayout.generate(999, chunkIndex)
            local yLow = chunkIndex * Constants.CHUNK_HEIGHT
            local yHigh = yLow + Constants.CHUNK_HEIGHT
            local range = Constants.SPAWN_RANGE_XZ
            for _, pos in layout do
                expect(pos.Y >= yLow).to.equal(true)
                expect(pos.Y <= yHigh).to.equal(true)
                expect(pos.X >= -range).to.equal(true)
                expect(pos.X <= range).to.equal(true)
                expect(pos.Z >= -range).to.equal(true)
                expect(pos.Z <= range).to.equal(true)
            end
        end)
    end)
end
```

- [ ] **Step 2: Run tests — expect failure**

Play in Studio → Output shows require error on `ChunkLayout`. Stop.

- [ ] **Step 3: Write minimal implementation**

Create file `src/ReplicatedStorage/Shared/ChunkLayout.luau`:
```luau
--!strict
local Constants = require(script.Parent.Constants)

local ChunkLayout = {}

-- Derive a per-chunk seed from (worldSeed, chunkIndex) so each chunk has a
-- stable, independent RNG stream regardless of generation order.
local function chunkSeed(worldSeed: number, chunkIndex: number): number
    -- Large prime multiplier keeps distinct inputs distinct under modulo.
    return (worldSeed * 73856093) + (chunkIndex * 19349663)
end

function ChunkLayout.generate(worldSeed: number, chunkIndex: number): {Vector3}
    local rng = Random.new(chunkSeed(worldSeed, chunkIndex))
    local count = rng:NextInteger(Constants.SPRINGS_PER_CHUNK_MIN, Constants.SPRINGS_PER_CHUNK_MAX)
    local yLow = chunkIndex * Constants.CHUNK_HEIGHT
    local yHigh = yLow + Constants.CHUNK_HEIGHT
    local range = Constants.SPAWN_RANGE_XZ

    local positions: {Vector3} = {}
    for _ = 1, count do
        local x = rng:NextNumber(-range, range)
        local y = rng:NextNumber(yLow, yHigh)
        local z = rng:NextNumber(-range, range)
        table.insert(positions, Vector3.new(x, y, z))
    end
    return positions
end

return ChunkLayout
```

- [ ] **Step 4: Run tests — expect pass**

Play in Studio. Output expected: all ChunkLayout tests pass (alongside earlier ScoreTracker tests). Stop.

- [ ] **Step 5: Commit**

```bash
git add src/ReplicatedStorage/Tests/ChunkLayout.spec.luau src/ReplicatedStorage/Shared/ChunkLayout.luau
git commit -m "feat: add deterministic ChunkLayout generator with unit tests"
```

---

## Task 8: BasicSpring factory module

Creates a visually distinct spring Part at a given Vector3. Parent assignment is the caller's job so this module stays a pure factory.

**Files:**
- Create: `src/ReplicatedStorage/SpringTypes/BasicSpring.luau`

- [ ] **Step 1: Write the factory**

Create file `src/ReplicatedStorage/SpringTypes/BasicSpring.luau`:
```luau
--!strict
local BasicSpring = {}

function BasicSpring.create(position: Vector3): Part
    local part = Instance.new("Part")
    part.Name = "BasicSpring"
    part.Shape = Enum.PartType.Cylinder
    part.Size = Vector3.new(2, 6, 6)              -- thick disk; oversized for far visibility
    part.Orientation = Vector3.new(0, 0, 90)      -- cylinder axis horizontal so top face points up
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 200, 70)     -- warm gold; reads against blue sky
    part.Anchored = true
    part.CanCollide = true
    part.Position = position
    part:SetAttribute("SpringType", "Basic")
    return part
end

return BasicSpring
```

- [ ] **Step 2: Commit**

```bash
git add src/ReplicatedStorage/SpringTypes/BasicSpring.luau
git commit -m "feat: add BasicSpring factory"
```

---

## Task 9: SpringService

Connects `Touched` handlers on spring Parts, applies bounce velocity with debounce.

**Files:**
- Create: `src/ServerScriptService/Services/SpringService.luau`

- [ ] **Step 1: Write the service**

Create file `src/ServerScriptService/Services/SpringService.luau`:
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)

local SpringService = {}

-- Debounce table keyed per (springPart, player) pair so different springs
-- don't share cooldowns.
local lastTouchAt: {[Part]: {[Player]: number}} = {}

local function handleTouch(spring: Part, hit: BasePart)
    local character = hit:FindFirstAncestorOfClass("Model")
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not humanoid or not hrp then return end

    local player = Players:GetPlayerFromCharacter(character)
    if not player then return end

    if hrp.AssemblyLinearVelocity.Y > 0 then
        -- Already ascending; ignore to avoid double-bounce during launch.
        return
    end

    local now = os.clock()
    local perPlayer = lastTouchAt[spring]
    if not perPlayer then
        perPlayer = {}
        lastTouchAt[spring] = perPlayer
    end
    local last = perPlayer[player]
    if last and (now - last) < Constants.SPRING_DEBOUNCE_SECONDS then
        return
    end
    perPlayer[player] = now

    local v = hrp.AssemblyLinearVelocity
    hrp.AssemblyLinearVelocity = Vector3.new(
        v.X * Constants.SPRING_HORIZONTAL_DAMP,
        Constants.SPRING_POWER,
        v.Z * Constants.SPRING_HORIZONTAL_DAMP
    )
end

function SpringService.register(spring: Part)
    spring.Touched:Connect(function(hit)
        handleTouch(spring, hit)
    end)
    -- Destroying fires under both Immediate and Deferred SignalBehavior (an
    -- AncestryChanged handler is dropped under Deferred because Destroy()
    -- disconnects it before the deferred handler runs). It also fires when an
    -- ancestor (the chunk folder) is destroyed, which is how springs leave the
    -- tree here.
    spring.Destroying:Connect(function()
        lastTouchAt[spring] = nil
    end)
end

function SpringService.reset()
    lastTouchAt = {}
end

return SpringService
```

- [ ] **Step 2: Commit**

```bash
git add src/ServerScriptService/Services/SpringService.luau
git commit -m "feat: add SpringService with per-spring per-player debounce"
```

---

## Task 10: ChunkGenerator (Roblox integration)

Uses `ChunkLayout` to compute positions, then spawns actual spring Parts via `BasicSpring.create`, parents them under a per-chunk Folder in Workspace, and registers with `SpringService`. Handles pre-gen trigger, initial batch, on-demand re-creation, and cleanup.

Cleanup destroys chunks more than `CLEANUP_DISTANCE` below the lowest player. Because a player can drop back below cleaned-up chunks (kill-plane respawn to the base, landing on the spawn platform after a missed spring, or joining mid-round), `tick` must also re-create every missing chunk from the chunk containing `lowestY` up through `topChunkIndex` before running cleanup. `spawnChunk` is idempotent and `ChunkLayout` is deterministic per `(seed, index)`, so a re-created chunk is identical to the original; starting at the chunk containing `lowestY` (not `lowestY - CLEANUP_DISTANCE`) leaves a hysteresis band so cleanup and re-creation never touch the same chunk. Without this, once every player has been above `CLEANUP_DISTANCE + CHUNK_HEIGHT` at the same time, chunk 0 is gone and anyone at the base has no spring within reach (one bounce gains at most `SPRING_POWER^2 / (2 * gravity)` = 112.5 studs); they would be stuck for the rest of the round and, as the new lowest player, would also freeze cleanup for everyone else.

**Files:**
- Create: `src/ServerScriptService/Services/ChunkGenerator.luau`

- [ ] **Step 1: Write the service**

Create file `src/ServerScriptService/Services/ChunkGenerator.luau`:
```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Shared.Constants)
local ChunkLayout = require(ReplicatedStorage.Shared.ChunkLayout)
local BasicSpring = require(ReplicatedStorage.SpringTypes.BasicSpring)
local SpringService = require(script.Parent.SpringService)

local ChunkGenerator = {}

local activeChunks: {[number]: Folder} = {}
local worldRoot: Folder? = nil
local currentSeed: number = 0
local topChunkIndex: number = -1

local function ensureWorldRoot(): Folder
    if worldRoot and worldRoot.Parent then
        return worldRoot
    end
    local folder = Instance.new("Folder")
    folder.Name = "ChunkWorld"
    folder.Parent = Workspace
    worldRoot = folder
    return folder
end

local function spawnChunk(chunkIndex: number)
    if activeChunks[chunkIndex] then return end
    local root = ensureWorldRoot()
    local chunkFolder = Instance.new("Folder")
    chunkFolder.Name = ("Chunk_%d"):format(chunkIndex)
    chunkFolder.Parent = root

    local positions = ChunkLayout.generate(currentSeed, chunkIndex)
    for _, pos in positions do
        local spring = BasicSpring.create(pos)
        spring.Parent = chunkFolder
        SpringService.register(spring)
    end
    activeChunks[chunkIndex] = chunkFolder
    if chunkIndex > topChunkIndex then
        topChunkIndex = chunkIndex
    end
end

local function destroyChunk(chunkIndex: number)
    local folder = activeChunks[chunkIndex]
    if folder then
        folder:Destroy()
        activeChunks[chunkIndex] = nil
    end
end

function ChunkGenerator.startRound(seed: number)
    ChunkGenerator.reset()
    currentSeed = seed
    for i = 0, Constants.INITIAL_CHUNKS - 1 do
        spawnChunk(i)
    end
end

function ChunkGenerator.reset()
    for idx in activeChunks do
        destroyChunk(idx)
    end
    if worldRoot then
        worldRoot:Destroy()
        worldRoot = nil
    end
    topChunkIndex = -1
end

-- Called periodically by the main server loop.
-- `leaderY` is the highest Y among active players; `lowestY` is the lowest.
function ChunkGenerator.tick(leaderY: number, lowestY: number)
    local topY = (topChunkIndex + 1) * Constants.CHUNK_HEIGHT
    while leaderY >= (topY - Constants.PRE_GEN_DISTANCE) do
        spawnChunk(topChunkIndex + 1)
        topY = (topChunkIndex + 1) * Constants.CHUNK_HEIGHT
    end

    -- Re-create any chunk that cleanup previously destroyed between the lowest
    -- player and the top generated chunk. Without this, a player who respawns
    -- at the base after a fall, or who joins mid-round, has no spring within
    -- reach once the pack has climbed past CLEANUP_DISTANCE (a bounce gains at
    -- most ~112 studs; a missing chunk is 100 studs tall), and as the new
    -- lowest player they would also freeze cleanup for everyone else.
    -- spawnChunk is idempotent and ChunkLayout is deterministic per
    -- (seed, index), so a re-created chunk is identical to the original.
    -- Restoring the whole range up to topChunkIndex (rather than only
    -- PRE_GEN_DISTANCE above the lowest player) keeps content above every
    -- player, so a leader who climbs back up is never capped by the progress
    -- of whoever is lowest. Starting at the chunk containing lowestY, not at
    -- lowestY - CLEANUP_DISTANCE, leaves a hysteresis band so re-creation and
    -- cleanup never fight over the same chunk.
    local lowIdx = math.max(0, math.floor(lowestY / Constants.CHUNK_HEIGHT))
    for i = lowIdx, topChunkIndex do
        spawnChunk(i)
    end

    local cleanupThresholdY = lowestY - Constants.CLEANUP_DISTANCE
    for idx, folder in activeChunks do
        local chunkTopY = (idx + 1) * Constants.CHUNK_HEIGHT
        if chunkTopY < cleanupThresholdY then
            destroyChunk(idx)
        end
    end
end

return ChunkGenerator
```

- [ ] **Step 2: Commit**

```bash
git add src/ServerScriptService/Services/ChunkGenerator.luau
git commit -m "feat: add ChunkGenerator with initial batch, pre-gen, and cleanup"
```

---

## Task 11: RoundManager

State machine and timer. Drives chunk reset on round start, respawns, ScoreTracker reset, broadcasts `RoundStateChanged`/`RoundEnded`.

**Files:**
- Create: `src/ServerScriptService/Services/RoundManager.luau`

- [ ] **Step 1: Write the state machine**

Create file `src/ServerScriptService/Services/RoundManager.luau`:
```luau
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)
local ScoreTracker = require(script.Parent.ScoreTracker)
local ChunkGenerator = require(script.Parent.ChunkGenerator)
local SpringService = require(script.Parent.SpringService)

local RoundManager = {}

export type State = "Waiting" | "Countdown" | "Playing" | "Ending"

local state: State = "Waiting"
local stateEndsAt: number = 0  -- os.clock() deadline for current state

local function broadcastState()
    local timeRemaining = math.max(0, stateEndsAt - os.clock())
    RemoteEvents.RoundStateChanged:FireAllClients(state, timeRemaining)
end

local function playerCount(): number
    return #Players:GetPlayers()
end

local function respawnPlayer(player: Player)
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if hrp then
        hrp.CFrame = CFrame.new(0, Constants.SPAWN_BASE_Y + 5, 0)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
end

local function enterWaiting()
    state = "Waiting"
    stateEndsAt = 0
    ChunkGenerator.reset()
    ScoreTracker.reset()
    SpringService.reset()
    broadcastState()
end

local function enterCountdown()
    state = "Countdown"
    stateEndsAt = os.clock() + Constants.ROUND_COUNTDOWN_SECONDS
    broadcastState()
end

local function enterPlaying()
    state = "Playing"
    stateEndsAt = os.clock() + Constants.ROUND_PLAYING_SECONDS
    local seed = math.floor(os.clock() * 1000) % 2147483647
    ChunkGenerator.startRound(seed)
    ScoreTracker.reset()
    SpringService.reset()
    for _, player in Players:GetPlayers() do
        ScoreTracker.register(player.UserId, Constants.SPAWN_BASE_Y)
        respawnPlayer(player)
    end
    broadcastState()
end

local function enterEnding()
    state = "Ending"
    stateEndsAt = os.clock() + Constants.ROUND_ENDING_SECONDS
    local rankings = ScoreTracker.getRankings()
    RemoteEvents.RoundEnded:FireAllClients(rankings)
    broadcastState()
end

local function ensureLeaderstats(player: Player)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end
    local maxH = leaderstats:FindFirstChild("MaxHeight")
    if not maxH then
        maxH = Instance.new("IntValue")
        maxH.Name = "MaxHeight"
        maxH.Value = 0
        maxH.Parent = leaderstats
    end
    return leaderstats
end

-- Player joins / leaves just trigger state re-evaluation on next tick.
local function onPlayerAdded(player: Player)
    ensureLeaderstats(player)
    if state == "Playing" then
        ScoreTracker.register(player.UserId, Constants.SPAWN_BASE_Y)
    end
end

local function onPlayerRemoving(player: Player)
    ScoreTracker.unregister(player.UserId)
end

-- Exposed so Main.server can push height updates into leaderstats without
-- coupling it to ScoreTracker internals.
function RoundManager.updateLeaderstats(userId: number, maxHeight: number)
    local player = Players:GetPlayerByUserId(userId)
    if not player then return end
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then return end
    local maxH = leaderstats:FindFirstChild("MaxHeight") :: IntValue?
    if maxH then
        maxH.Value = math.floor(maxHeight)
    end
end

function RoundManager.getState(): State
    return state
end

function RoundManager.tick()
    local now = os.clock()
    if state == "Waiting" then
        if playerCount() >= Constants.MIN_PLAYERS then
            enterCountdown()
        end
    elseif state == "Countdown" then
        if playerCount() < Constants.MIN_PLAYERS then
            enterWaiting()
        elseif now >= stateEndsAt then
            enterPlaying()
        end
    elseif state == "Playing" then
        if playerCount() < Constants.MIN_PLAYERS or now >= stateEndsAt then
            enterEnding()
        end
    elseif state == "Ending" then
        if now >= stateEndsAt then
            enterWaiting()
        end
    end
end

function RoundManager.start()
    Players.PlayerAdded:Connect(onPlayerAdded)
    Players.PlayerRemoving:Connect(onPlayerRemoving)
    -- Register already-present players (Studio play can have them joined before this hook).
    for _, player in Players:GetPlayers() do
        onPlayerAdded(player)
    end
    enterWaiting()
end

return RoundManager
```

- [ ] **Step 2: Commit**

```bash
git add src/ServerScriptService/Services/RoundManager.luau
git commit -m "feat: add RoundManager state machine"
```

---

## Task 12: Server Main bootstrap

Wires everything together. Hosts the per-frame heartbeat and the batched 0.5s flush.

**Files:**
- Create: `src/ServerScriptService/Main.server.luau`

- [ ] **Step 1: Write the bootstrap**

Create file `src/ServerScriptService/Main.server.luau`:
```luau
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)
local ScoreTracker = require(ServerScriptService.Services.ScoreTracker)
local ChunkGenerator = require(ServerScriptService.Services.ChunkGenerator)
local RoundManager = require(ServerScriptService.Services.RoundManager)

-- Apply world gravity even when running a pre-built baseplate from Studio.
workspace.Gravity = Constants.WORKSPACE_GRAVITY

RoundManager.start()

local lastFlushAt = 0

local function trackedPositions(): (number, number)
    local leaderY = -math.huge
    local lowestY = math.huge
    for _, player in Players:GetPlayers() do
        local character = player.Character
        if character then
            local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp then
                local y = hrp.Position.Y
                if y > leaderY then leaderY = y end
                if y < lowestY then lowestY = y end
            end
        end
    end
    if leaderY == -math.huge then leaderY = Constants.SPAWN_BASE_Y end
    if lowestY == math.huge then lowestY = Constants.SPAWN_BASE_Y end
    return leaderY, lowestY
end

RunService.Heartbeat:Connect(function()
    RoundManager.tick()

    if RoundManager.getState() ~= "Playing" then
        return
    end

    for _, player in Players:GetPlayers() do
        local character = player.Character
        if character then
            local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp then
                local y = hrp.Position.Y
                if y < Constants.KILL_PLANE_Y then
                    hrp.CFrame = CFrame.new(0, Constants.SPAWN_BASE_Y + 5, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                else
                    ScoreTracker.update(player.UserId, y)
                end
            end
        end
    end

    local leaderY, lowestY = trackedPositions()
    ChunkGenerator.tick(leaderY, lowestY)

    local now = os.clock()
    if now - lastFlushAt >= Constants.HEIGHT_FLUSH_INTERVAL then
        lastFlushAt = now
        local dirty = ScoreTracker.flushDirty()
        for userId, maxH in dirty do
            RemoteEvents.PlayerHeightUpdated:FireAllClients(userId, maxH)
            RoundManager.updateLeaderstats(userId, maxH)
        end
    end
end)
```

- [ ] **Step 2: Commit**

```bash
git add src/ServerScriptService/Main.server.luau
git commit -m "feat: add server bootstrap with heartbeat and batched height flush"
```

---

## Task 13: Spawn base and atmosphere

Minimum world content: a platform at `Y=0` and a sky atmosphere tuned for the fantasy-cloud feel.

**Files:**
- Create: `src/Workspace/SpawnBase.model.json`
- Create: `src/Workspace/SkyFX.model.json`

- [ ] **Step 1: Write `SpawnBase.model.json`**

Rojo interprets `.model.json` as a declarative Roblox Instance tree. Create `src/Workspace/SpawnBase.model.json`:
```json
{
  "className": "Model",
  "name": "SpawnBase",
  "children": [
    {
      "className": "Part",
      "name": "Platform",
      "properties": {
        "Size": { "Vector3": [80, 4, 80] },
        "Position": { "Vector3": [0, -2, 0] },
        "Anchored": true,
        "Material": { "Enum": "Glass" },
        "Color": { "Color3": [0.85, 0.95, 1.0] },
        "Transparency": 0.35
      }
    },
    {
      "className": "SpawnLocation",
      "name": "SpawnPoint",
      "properties": {
        "Size": { "Vector3": [6, 1, 6] },
        "Position": { "Vector3": [0, 0.5, 0] },
        "Anchored": true,
        "Transparency": 1,
        "CanCollide": false,
        "Enabled": true
      }
    }
  ]
}
```

- [ ] **Step 2: Write `SkyFX.model.json`**

Create `src/Workspace/SkyFX.model.json`:
```json
{
  "className": "Folder",
  "name": "SkyFX",
  "children": [
    {
      "className": "Atmosphere",
      "name": "FantasySkyAtmosphere",
      "properties": {
        "Density": 0.35,
        "Offset": 0.15,
        "Color": { "Color3": [0.78, 0.82, 0.92] },
        "Decay": { "Color3": [0.35, 0.42, 0.58] },
        "Glare": 0.5,
        "Haze": 0.7
      }
    }
  ]
}
```

Note: `Atmosphere` belongs under `Lighting` in Roblox, not `Workspace`. Move this to Lighting by adjusting `default.project.json` — see Step 3.

- [ ] **Step 3: Attach the atmosphere under Lighting in `default.project.json`**

Edit `default.project.json`. Replace the `"Lighting"` block with:
```json
    "Lighting": {
      "$properties": {
        "Ambient": [0.45, 0.55, 0.7],
        "OutdoorAmbient": [0.5, 0.6, 0.75],
        "ClockTime": 14,
        "GeographicLatitude": 41
      },
      "FantasySkyAtmosphere": {
        "$className": "Atmosphere",
        "$properties": {
          "Density": 0.35,
          "Offset": 0.15,
          "Color": [0.78, 0.82, 0.92],
          "Decay": [0.35, 0.42, 0.58],
          "Glare": 0.5,
          "Haze": 0.7
        }
      }
    },
```
And delete `src/Workspace/SkyFX.model.json` — it's superseded by the Lighting entry:
```bash
rm src/Workspace/SkyFX.model.json
```

- [ ] **Step 4: Verify the scene loads**

Start `rojo serve`, connect in Studio. Press Play. Expected: you spawn on a translucent glass platform in a hazy blue sky. Stop Play.

- [ ] **Step 5: Commit**

```bash
git add default.project.json src/Workspace/
git commit -m "feat: add spawn base platform and fantasy sky atmosphere"
```

---

## Task 14: InputController (client air dampening)

On each render frame, if the character is airborne, reduce `WalkSpeed` to 40%.

**Files:**
- Create: `src/StarterPlayer/StarterPlayerScripts/Controllers/InputController.client.luau`

- [ ] **Step 1: Write the controller**

Create file `src/StarterPlayer/StarterPlayerScripts/Controllers/InputController.client.luau`:
```luau
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local localPlayer = Players.LocalPlayer

local function adjust(humanoid: Humanoid)
    if humanoid.FloorMaterial == Enum.Material.Air then
        humanoid.WalkSpeed = Constants.BASE_WALK_SPEED * Constants.AIR_WALK_SPEED_MULT
    else
        humanoid.WalkSpeed = Constants.BASE_WALK_SPEED
    end
end

RunService.RenderStepped:Connect(function()
    local character = localPlayer.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        adjust(humanoid)
    end
end)
```

- [ ] **Step 2: Commit**

```bash
git add src/StarterPlayer/StarterPlayerScripts/Controllers/InputController.client.luau
git commit -m "feat: add InputController for air walk-speed dampening"
```

---

## Task 15: UIController + HUD

Programmatic HUD: altitude text, round state banner, timer, top-3 mini leaderboard. Listens to all three RemoteEvents.

**Files:**
- Create: `src/StarterPlayer/StarterPlayerScripts/Controllers/UIController.client.luau`

- [ ] **Step 1: Write the controller**

Create file `src/StarterPlayer/StarterPlayerScripts/Controllers/UIController.client.luau`:
```luau
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- ---------- UI construction ----------

local screen = Instance.new("ScreenGui")
screen.Name = "HUD"
screen.ResetOnSpawn = false
screen.Parent = playerGui

local function newLabel(name: string, size: UDim2, position: UDim2, textSize: number): TextLabel
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 0.4
    label.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
    label.BorderSizePixel = 0
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.Font = Enum.Font.GothamBold
    label.TextSize = textSize
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = ""
    label.Parent = screen
    return label
end

local stateLabel = newLabel("State", UDim2.new(0, 320, 0, 36), UDim2.new(0.5, -160, 0, 12), 20)
stateLabel.TextXAlignment = Enum.TextXAlignment.Center

local altitudeLabel = newLabel("Altitude", UDim2.new(0, 240, 0, 32), UDim2.new(0, 12, 0, 12), 18)
local maxLabel = newLabel("Max", UDim2.new(0, 240, 0, 32), UDim2.new(0, 12, 0, 48), 18)
local boardLabel = newLabel("Leaderboard", UDim2.new(0, 260, 0, 120), UDim2.new(1, -272, 0, 12), 16)
boardLabel.TextYAlignment = Enum.TextYAlignment.Top

-- ---------- State ----------

local currentState: string = "Waiting"
local timeRemaining: number = 0
local myMaxHeight: number = 0
local rankings: {{userId: number, maxHeight: number}} = {}

-- ---------- Helpers ----------

local function formatHeight(y: number): string
    return string.format("%d m", math.floor(y))
end

local function playerName(userId: number): string
    local p = Players:GetPlayerByUserId(userId)
    return if p then p.DisplayName else tostring(userId)
end

local function refreshBoard()
    local lines = { "TOP " .. Constants.TOP_N_LEADERBOARD }
    for i = 1, math.min(Constants.TOP_N_LEADERBOARD, #rankings) do
        local r = rankings[i]
        table.insert(lines, string.format("%d. %s  %s", i, playerName(r.userId), formatHeight(r.maxHeight)))
    end
    boardLabel.Text = table.concat(lines, "\n")
end

-- ---------- Event wiring ----------

RemoteEvents.RoundStateChanged.OnClientEvent:Connect(function(state: string, tRemaining: number)
    currentState = state
    timeRemaining = tRemaining
    if state == "Waiting" then
        rankings = {}
        refreshBoard()
    end
end)

RemoteEvents.PlayerHeightUpdated.OnClientEvent:Connect(function(userId: number, maxH: number)
    if userId == localPlayer.UserId then
        myMaxHeight = maxH
    end
    -- Upsert into rankings (client rebuild from broadcasts).
    local found = false
    for _, entry in rankings do
        if entry.userId == userId then
            entry.maxHeight = maxH
            found = true
            break
        end
    end
    if not found then
        table.insert(rankings, { userId = userId, maxHeight = maxH })
    end
    table.sort(rankings, function(a, b) return a.maxHeight > b.maxHeight end)
    refreshBoard()
end)

RemoteEvents.RoundEnded.OnClientEvent:Connect(function(finalRankings: {{userId: number, maxHeight: number}})
    rankings = finalRankings
    refreshBoard()
end)

-- ---------- Per-frame UI refresh ----------

RunService.RenderStepped:Connect(function(dt: number)
    timeRemaining = math.max(0, timeRemaining - dt)

    local banner = currentState
    if currentState == "Countdown" then
        banner = string.format("STARTING IN %ds", math.ceil(timeRemaining))
    elseif currentState == "Playing" then
        banner = string.format("PLAYING  %d:%02d", math.floor(timeRemaining / 60), math.floor(timeRemaining) % 60)
    elseif currentState == "Ending" then
        banner = "RESULTS"
    else
        banner = "WAITING FOR PLAYERS"
    end
    stateLabel.Text = banner

    local character = localPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if hrp then
        altitudeLabel.Text = "Altitude: " .. formatHeight(hrp.Position.Y)
    else
        altitudeLabel.Text = "Altitude: –"
    end
    maxLabel.Text = "Max: " .. formatHeight(myMaxHeight)
end)
```

- [ ] **Step 2: Commit**

```bash
git add src/StarterPlayer/StarterPlayerScripts/Controllers/UIController.client.luau
git commit -m "feat: add HUD UIController (state, altitude, leaderboard)"
```

---

## Task 16: Playtest verification

Manual verification of each MVP success criterion. No code; this task's completion requires observed behavior.

- [ ] **Step 1: Start Rojo and connect Studio**

```bash
rojo serve
```
In Studio: new baseplate → Rojo plugin → Connect.

- [ ] **Step 2: Single-client smoke test**

Press Play. Verify in Output:
- `[TestEZ] all N tests passed` (no failures).
- No red error traces during spawn or gameplay.

Verify visually:
- You spawn on the glass platform.
- Yellow/neon springs are visible above you for several hundred studs.
- Walking off and falling below the platform respawns you at the platform; output shows no errors.
- The HUD shows `WAITING FOR PLAYERS` (because only one player; `MIN_PLAYERS = 2`).

Stop Play.

- [ ] **Step 3: Multi-client round flow**

Test tab → Clients and Servers → set Number of Players to **2**, click Start. Two client windows plus a server window appear.

In each client, walk around. Within 10 seconds both should see:
- HUD switches to `STARTING IN 10s` countdown.
- Then `PLAYING m:ss` with the timer decreasing.
- Landing on a spring launches the character upward.
- `Max:` value increases as you climb.
- `TOP 3` leaderboard updates on both clients.

Fall off and verify:
- Respawn at the platform.
- `Max:` is preserved (not reset).

After `ROUND_PLAYING_SECONDS` elapses, verify:
- HUD switches to `RESULTS`, leaderboard reflects final ranks.
- 10 seconds later, state returns to `STARTING IN 10s` and a new round begins with a different seed (different spring placement).

- [ ] **Step 4: High-altitude continuity**

In one client, stack several spring bounces to climb past altitude 500, then 1000. Verify:
- New springs continue to appear above you.
- No visible gap in content, no chunk seam.
- No errors in the server Output about chunk generation.

- [ ] **Step 5: Disconnect mid-round**

During Playing, close one of the client windows. Verify on the remaining client:
- State may flip to `RESULTS` if the remaining count drops below `MIN_PLAYERS`.
- No errors in the server Output.

- [ ] **Step 6: Record results**

If all steps pass: MVP is complete. If any fail, file a follow-up task describing the symptom and the observed server/client output.

Stop Rojo (Ctrl+C) and Studio.

- [ ] **Step 7: Final commit if any tuning changed**

If playtest surfaced tuning adjustments (e.g., `SPRING_POWER` felt too weak), change `Constants.luau` and commit:
```bash
git add src/ReplicatedStorage/Shared/Constants.luau
git commit -m "tune: adjust <constant> from <old> to <new> after playtest"
```

If no changes, skip. Plan complete.

---

## Out of scope for this plan

The spec explicitly defers (not covered here):
- Additional spring types (directional, charge, one-shot, booster rings)
- Global leaderboards / `OrderedDataStore` persistence
- Skins / character customization
- Sound and polish VFX
- Matchmaking UI beyond a single server
- Anti-cheat
- Monetization

Each is appropriate for a follow-up spec + plan cycle after MVP ships.
