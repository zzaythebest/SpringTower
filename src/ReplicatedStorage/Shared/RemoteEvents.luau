--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function ensure(name: string): RemoteEvent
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
