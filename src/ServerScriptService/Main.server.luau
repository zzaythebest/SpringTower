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

    local playing = RoundManager.getState() == "Playing"

    -- The kill plane runs in every round state so a player who walks off the
    -- platform during Waiting/Countdown/Ending is returned to the base rather
    -- than falling until Roblox destroys the character at
    -- FallenPartsDestroyHeight. Scoring only happens while Playing.
    for _, player in Players:GetPlayers() do
        local character = player.Character
        if character then
            local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp then
                local y = hrp.Position.Y
                if y < Constants.KILL_PLANE_Y then
                    hrp.CFrame = CFrame.new(0, Constants.SPAWN_BASE_Y + 5, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                elseif playing then
                    ScoreTracker.update(player.UserId, y)
                end
            end
        end
    end

    if not playing then
        return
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
