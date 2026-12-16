-- Select block parts in Roblox Studio, then run this in the Command Bar.
local selection = game:GetService("Selection"):Get()
local thickness = 1.15
local grassColor = BrickColor.new("Earth green")
local updated = 0

for _, ground in selection do
    if not ground:IsA("Part") or ground.Shape ~= Enum.PartType.Block then
        continue
    end

    local cap = ground:FindFirstChild("GrassCap")
    if ground.Name == "GrassCap" or (cap and not cap:IsA("Part")) then
        continue
    end

    cap = cap or Instance.new("Part")
    cap.Name = "GrassCap"
    cap.Shape = Enum.PartType.Block
    cap.Anchored = true
    cap.Material = Enum.Material.Grass
    cap.BrickColor = grassColor
    cap.Size = Vector3.new(ground.Size.X, thickness, ground.Size.Z)
    cap.CFrame = ground.CFrame * CFrame.new(0, (ground.Size.Y + thickness) / 2, 0)
    cap.Parent = ground
    updated += 1
end

print(string.format("Grass caps applied: %d. Selection entries skipped: %d.", updated, #selection - updated))
