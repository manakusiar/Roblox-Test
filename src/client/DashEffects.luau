local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Dash = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Dash"))
local fx = Dash.Effects
local wind = ColorSequence.new(Color3.fromRGB(235, 247, 255), Color3.new(1, 1, 1))

local function anchor(parent, frame, lifetime)
    local point = Instance.new("Attachment")
    point.Name = "DashFX"
    point.CFrame = frame
    point.Parent = parent
    Debris:AddItem(point, lifetime)
    return point
end

local function handTrail(arm)
    local lifetime = Dash.Duration + fx.TrailLifetime + 0.05
    local center = -arm.Size.Y * 0.41
    local a = anchor(arm, CFrame.new(0, center - fx.TrailWidth / 2, 0), lifetime)
    local b = anchor(arm, CFrame.new(0, center + fx.TrailWidth / 2, 0), lifetime)
    local trail = Instance.new("Trail")
    trail.Attachment0 = a
    trail.Attachment1 = b
    trail.Lifetime = fx.TrailLifetime
    trail.FaceCamera = true
    trail.Color = wind
    trail.LightEmission = 0.5
    trail.WidthScale = NumberSequence.new(1, 0)
    trail.Transparency = NumberSequence.new(0.35, 1)
    trail.Parent = a
    return trail
end

local function groundDust(character, origin, direction)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character }
    params.RespectCanCollide = true
    local hit = workspace:Raycast(origin, Vector3.new(0, -5, 0), params)
    if not hit or hit.Material == Enum.Material.Water then return end
    local color = hit.Instance == workspace.Terrain and workspace.Terrain:GetMaterialColor(hit.Material)
        or hit.Instance.Color
    local position = hit.Position + hit.Normal * 0.12
    local axis = (hit.Normal * 0.68 - direction).Unit
    local point = anchor(workspace.Terrain, CFrame.lookAt(position, position + axis), 0.55)
    local dust = Instance.new("ParticleEmitter")
    dust.Enabled = false
    dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
    dust.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.14))
    dust.EmissionDirection = Enum.NormalId.Front
    dust.SpreadAngle = Vector2.new(45, 28)
    dust.Speed = NumberRange.new(7, 15)
    dust.Drag = 5
    dust.Lifetime = NumberRange.new(0.23, 0.44)
    dust.Rotation = NumberRange.new(0, 360)
    dust.RotSpeed = NumberRange.new(-95, 95)
    dust.Size = NumberSequence.new(0.55, 2.3)
    dust.Transparency = NumberSequence.new(0.48, 1)
    dust.Parent = point
    dust:Emit(fx.DustCount)
end

-- Four tangent-aligned Beams form a ring perpendicular to the dash.
-- Terrain attachments leave the burst at takeoff without creating physical parts.
local function airBurst(origin, direction)
    local frame = CFrame.lookAt(origin, origin + direction)
    local points = {}
    local tween = TweenInfo.new(fx.BurstDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local initial = 0.85
    for i = 1, 4 do
        local angle = (i - 1) * math.pi / 2
        local radial = frame.RightVector * math.cos(angle) + frame.UpVector * math.sin(angle)
        local tangent = frame.UpVector * math.cos(angle) - frame.RightVector * math.sin(angle)
        local cf = CFrame.fromMatrix(origin + radial * initial, tangent, radial)
        local point = anchor(workspace.Terrain, cf, fx.BurstDuration + 0.05)
        points[i] = point
        TweenService:Create(point, tween, {
            Position = origin + radial * fx.BurstRadius - direction * 0.65,
        }):Play()
    end
    local curve = 4 / 3 * math.tan(math.pi / 8)
    for i, point in points do
        local beam = Instance.new("Beam")
        beam.Attachment0 = point
        beam.Attachment1 = points[i % 4 + 1]
        beam.FaceCamera = true
        beam.Color = wind
        beam.LightEmission = 0.6
        beam.Transparency = NumberSequence.new(0.38)
        beam.Width0, beam.Width1 = 0.17, 0.17
        beam.CurveSize0, beam.CurveSize1 = initial * curve, initial * curve
        beam.Parent = point
        TweenService:Create(beam, tween, {
            Width0 = 0, Width1 = 0,
            CurveSize0 = fx.BurstRadius * curve, CurveSize1 = fx.BurstRadius * curve,
        }):Play()
    end
end

return function(character, dash)
    local camera = workspace.CurrentCamera
    local origin = dash.root.Position
    if not camera or (camera.CFrame.Position - origin).Magnitude > fx.MaxDistance then return end
    dash.trails = {}
    for _, name in { "Left Arm", "Right Arm" } do
        local arm = character:FindFirstChild(name)
        if arm then table.insert(dash.trails, handTrail(arm)) end
    end
    if Dash.grounded(dash.h) then
        groundDust(character, origin, dash.dir)
    else
        airBurst(origin, dash.dir)
    end
end
