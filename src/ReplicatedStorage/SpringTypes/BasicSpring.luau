--!strict
local BasicSpring = {}

function BasicSpring.create(position: Vector3): Part
    local part = Instance.new("Part")
    part.Name = "BasicSpring"
    part.Shape = Enum.PartType.Cylinder
    part.Size = Vector3.new(2, 6, 6)              -- thick disk; oversized for far visibility
    part.Orientation = Vector3.new(0, 0, 90)      -- cylinder axis horizontal so top face points up
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 200, 70)     -- warm gold; reads against blue sky
    part.Anchored = true
    part.CanCollide = true
    part.Position = position
    part:SetAttribute("SpringType", "Basic")
    return part
end

return BasicSpring
