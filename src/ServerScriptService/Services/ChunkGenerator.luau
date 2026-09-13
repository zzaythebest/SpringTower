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

-- A fixed ring of springs resting on the spawn platform so a first bounce is
-- always within reach. These are not entries in activeChunks, so tick()
-- cleanup never touches them; reset() destroys worldRoot, which removes them
-- between rounds.
local function spawnStarterSprings()
    local root = ensureWorldRoot()
    local folder = Instance.new("Folder")
    folder.Name = "StarterSprings"
    folder.Parent = root

    local count = Constants.STARTER_SPRING_COUNT
    local radius = Constants.STARTER_SPRING_RADIUS
    for k = 0, count - 1 do
        local angle = k * (2 * math.pi / count)
        local position = Vector3.new(
            radius * math.cos(angle),
            Constants.SPAWN_BASE_Y + Constants.STARTER_SPRING_Y,
            radius * math.sin(angle)
        )
        local spring = BasicSpring.create(position)
        spring.Parent = folder
        SpringService.register(spring)
    end
end

function ChunkGenerator.startRound(seed: number)
    ChunkGenerator.reset()
    currentSeed = seed
    for i = 0, Constants.INITIAL_CHUNKS - 1 do
        spawnChunk(i)
    end
    spawnStarterSprings()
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
    -- MAX_CHUNK_INDEX bounds this against a runaway or exploited (client-authoritative) leaderY.
    while topChunkIndex < Constants.MAX_CHUNK_INDEX and leaderY >= (topY - Constants.PRE_GEN_DISTANCE) do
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
    for idx in activeChunks do
        local chunkTopY = (idx + 1) * Constants.CHUNK_HEIGHT
        if chunkTopY < cleanupThresholdY then
            destroyChunk(idx)
        end
    end
end

return ChunkGenerator
