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
