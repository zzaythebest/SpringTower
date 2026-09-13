--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Server: create the RemoteEvent if it does not already exist (idempotent across
-- server scripts). Client: never create one -- a client-made RemoteEvent is local
-- only and would never receive server fires -- instead wait for the server-created
-- instance to replicate (one-time yield at module init).
local function ensure(name: string): RemoteEvent
    if RunService:IsClient() then
        local replicated = ReplicatedStorage:WaitForChild(name)
        assert(replicated:IsA("RemoteEvent"), `ReplicatedStorage.{name} is not a RemoteEvent`)
        return replicated
    end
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
