--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)

local SpringService = {}

-- Debounce table keyed per (springPart, player) pair so different springs
-- don't share cooldowns.
local lastTouchAt: {[Part]: {[Player]: number}} = {}

local function handleTouch(spring: Part, hit: BasePart)
    local character = hit:FindFirstAncestorOfClass("Model")
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not humanoid or not hrp then return end

    local player = Players:GetPlayerFromCharacter(character)
    if not player then return end

    if hrp.AssemblyLinearVelocity.Y > 0 then
        -- Already ascending; ignore to avoid double-bounce during launch.
        return
    end

    local now = os.clock()
    local perPlayer = lastTouchAt[spring]
    if not perPlayer then
        perPlayer = {}
        lastTouchAt[spring] = perPlayer
    end
    local last = perPlayer[player]
    if last and (now - last) < Constants.SPRING_DEBOUNCE_SECONDS then
        return
    end
    perPlayer[player] = now

    local v = hrp.AssemblyLinearVelocity
    hrp.AssemblyLinearVelocity = Vector3.new(
        v.X * Constants.SPRING_HORIZONTAL_DAMP,
        Constants.SPRING_POWER,
        v.Z * Constants.SPRING_HORIZONTAL_DAMP
    )
end

function SpringService.register(spring: Part)
    spring.Touched:Connect(function(hit)
        handleTouch(spring, hit)
    end)
    -- Destroying fires under both Immediate and Deferred SignalBehavior (an
    -- AncestryChanged handler is dropped under Deferred because Destroy()
    -- disconnects it before the deferred handler runs). It also fires when an
    -- ancestor (the chunk folder) is destroyed, which is how springs leave the
    -- tree here.
    spring.Destroying:Connect(function()
        lastTouchAt[spring] = nil
    end)
end

function SpringService.reset()
    lastTouchAt = {}
end

return SpringService
