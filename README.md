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
3. Accept the Rojo confirmation dialog: it removes the template Baseplate, SpawnLocation and Lighting effects so the synced scene matches the repository.
4. Edit files in `src/` and changes sync live into Studio.

## Play test

Press **Play** (F5) in Studio. For multi-client testing, Test tab → Clients and Servers → set to 2+ and Start.

Solo Play (F5) only shows the spawn platform and WAITING FOR PLAYERS — rounds need at least 2 players (`MIN_PLAYERS`). Use Test → Clients and Servers → 2+ players to see springs and play a round; the server window's Output should also show `[TestEZ] all N tests passed`.

## Layout

- `src/ReplicatedStorage/Shared/` — constants and RemoteEvents shared by server and client
- `src/ServerScriptService/Services/` — server-side game logic
- `src/StarterPlayer/StarterPlayerScripts/Controllers/` — client-side UI and input
- `src/Workspace/` — scene content (spawn base)
- `docs/` — design spec and implementation plan
