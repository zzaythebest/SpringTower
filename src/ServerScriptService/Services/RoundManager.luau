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

local function timeRemaining(): number
    return math.max(0, stateEndsAt - os.clock())
end

local function broadcastState()
    RemoteEvents.RoundStateChanged:FireAllClients(state, timeRemaining())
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

-- Broadcast every max that improved since the last flush and mirror it into
-- leaderstats. Main.server calls this on the HEIGHT_FLUSH_INTERVAL cadence;
-- enterEnding calls it once more so a max set in the final interval reaches
-- the "Max:" label and leaderstats, not only the RoundEnded results board.
local function flushHeights()
    for userId, maxH in ScoreTracker.flushDirty() do
        RemoteEvents.PlayerHeightUpdated:FireAllClients(userId, maxH)
        RoundManager.updateLeaderstats(userId, maxH)
    end
end

local function enterEnding()
    state = "Ending"
    stateEndsAt = os.clock() + Constants.ROUND_ENDING_SECONDS
    flushHeights()
    local rankings = ScoreTracker.getRankings()
    RemoteEvents.RoundEnded:FireAllClients(rankings)
    broadcastState()
end

local function ensureLeaderstats(player: Player): Instance
    -- Explicit non-optional local: strict mode does not narrow a
    -- `FindFirstChild` result after an `if not x then x = ... end` block.
    local existing = player:FindFirstChild("leaderstats")
    local leaderstats: Instance
    if existing then
        leaderstats = existing
    else
        local folder = Instance.new("Folder")
        folder.Name = "leaderstats"
        folder.Parent = player
        leaderstats = folder
    end
    if not leaderstats:FindFirstChild("MaxHeight") then
        local maxH = Instance.new("IntValue")
        maxH.Name = "MaxHeight"
        maxH.Value = 0
        maxH.Parent = leaderstats
    end
    return leaderstats
end

-- Player joins / leaves just trigger state re-evaluation on next tick.
local function onPlayerAdded(player: Player)
    ensureLeaderstats(player)
    -- Push the current state to the joining client: broadcastState() only
    -- fires on transitions, and the client has no RPC to ask, so a mid-round
    -- joiner would otherwise sit on its initial "Waiting" until the next
    -- transition. Roblox queues RemoteEvent fires per client until
    -- OnClientEvent is connected, so firing from PlayerAdded is safe.
    RemoteEvents.RoundStateChanged:FireClient(player, state, timeRemaining())
    if state == "Playing" then
        -- Seed the joiner's board with every current max: flushDirty only resends
        -- entries that improved, so an unchanging player would never appear otherwise.
        for _, r in ScoreTracker.getRankings() do
            RemoteEvents.PlayerHeightUpdated:FireClient(player, r.userId, r.maxHeight)
        end
        ScoreTracker.register(player.UserId, Constants.SPAWN_BASE_Y)
    elseif state == "Ending" then
        RemoteEvents.RoundEnded:FireClient(player, ScoreTracker.getRankings())
    end
end

local function onPlayerRemoving(player: Player)
    ScoreTracker.unregister(player.UserId)
end

-- Public so height updates can reach leaderstats without coupling the caller
-- to ScoreTracker internals; flushHeights is the only caller in the MVP.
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

RoundManager.flushHeights = flushHeights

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
