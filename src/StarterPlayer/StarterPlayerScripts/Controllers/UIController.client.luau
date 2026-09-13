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
        myMaxHeight = 0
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

Players.PlayerRemoving:Connect(function(player: Player)
    for i, entry in rankings do
        if entry.userId == player.UserId then
            table.remove(rankings, i)
            break
        end
    end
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
