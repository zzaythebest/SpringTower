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
