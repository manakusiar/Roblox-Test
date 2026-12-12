local TweenService = game:GetService("TweenService")
local physics = game:GetService("PhysicsService")
local Debris = game:GetService("Debris")
local settings = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Dash")).Afterimages
local fade = TweenInfo.new(settings.Lifetime)
local limbs = {
    Head = true, Torso = true,
    ["Left Arm"] = true, ["Right Arm"] = true,
    ["Left Leg"] = true, ["Right Leg"] = true,
}

local function snapshotPart(model, source)
    if not source or not source:IsA("BasePart") or source.Transparency >= 1 then
        return
    end
    local part = source:Clone()
    if not part then return end
    -- Keep mesh geometry, but never copy joints, tools, scripts or emitters into play.
    for _, child in part:GetChildren() do
        if child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") then
            child:ClearAllChildren()
        else
            child:Destroy()
        end
    end
    for _, tag in part:GetTags() do
        part:RemoveTag(tag)
    end
    part.Anchored = true
    part.CollisionGroup = settings.CollisionGroup
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.LocalTransparencyModifier = 0
    part.Transparency = settings.Transparency + (1 - settings.Transparency) * source.Transparency
    part.Parent = model
    TweenService:Create(part, fade, { Transparency = 1 }):Play()
end

local function snapshot(character)
    local model = Instance.new("Model")
    model.Name = "DashAfterimage"
    for _, item in character:GetChildren() do
        if limbs[item.Name] then
            snapshotPart(model, item)
        elseif item:IsA("Accessory") then
            snapshotPart(model, item:FindFirstChild("Handle"))
        elseif item:IsA("Clothing") or item:IsA("ShirtGraphic") or item:IsA("CharacterMesh") then
            local copy = item:Clone()
            if copy then
                copy:ClearAllChildren()
                copy.Parent = model
            end
        end
    end
    -- Classic clothing needs a Humanoid. No character controllers or physics.
    local display = Instance.new("Humanoid")
    display.EvaluateStateMachine = false
    display.RequiresNeck = false
    display.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    display.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    display.Parent = model
    model.Parent = workspace
    Debris:AddItem(model, settings.Lifetime)
end

return function(character, dash)
    local index = math.floor(dash.elapsed / settings.Interval)
    if index >= settings.Count or index == dash.lastImage then return end
    dash.lastImage = index
    local camera = workspace.CurrentCamera
    if not camera or (camera.CFrame.Position - dash.root.Position).Magnitude > settings.MaxDistance then
        return
    end
    -- Skip a frame if the server collision matrix has not replicated yet.
    local group = settings.CollisionGroup
    if not physics:IsCollisionGroupRegistered(group)
        or physics:CollisionGroupsAreCollidable(group, "Default")
        or physics:CollisionGroupsAreCollidable(group, dash.root.CollisionGroup) then
        return
    end
    snapshot(character)
end
