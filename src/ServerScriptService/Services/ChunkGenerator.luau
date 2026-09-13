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

    local cleanupThresholdY = lowestY - Constants.CLEANUP_DISTANCE
    for idx, folder in activeChunks do
        local chunkTopY = (idx + 1) * Constants.CHUNK_HEIGHT
        if chunkTopY < cleanupThresholdY then
            destroyChunk(idx)
        end
    end
end

return ChunkGenerator
