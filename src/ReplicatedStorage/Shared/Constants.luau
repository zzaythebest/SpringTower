--!strict
-- Single source of truth for gameplay tuning.
-- Mirror changes to Workspace.Gravity in default.project.json when adjusting WORKSPACE_GRAVITY.

local Constants = {}

-- World generation
Constants.CHUNK_HEIGHT = 100          -- studs per vertical chunk
Constants.INITIAL_CHUNKS = 10         -- pre-generated at round start
Constants.PRE_GEN_DISTANCE = 500      -- generate next chunk when leader reaches topY - this
Constants.CLEANUP_DISTANCE = 500      -- destroy chunks this far below lowest player
Constants.MAX_CHUNK_INDEX = 200       -- absolute ceiling: 20,000 studs (~2.5x what 180 s of perfect play can reach)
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
