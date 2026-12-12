local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local shared = storage:WaitForChild("Shared")
local config = require(shared:WaitForChild("Dash"))
local lock = require(script.Parent:WaitForChild("ShiftLock"))
local remote = storage:WaitForChild("DashRequest")
local folder = shared:WaitForChild("DashPoses")
local afterimage = require(script.Parent:WaitForChild("DashAfterimages"))
local playEffects = require(script.Parent:WaitForChild("DashEffects"))
local poses = {}
local active = {}
local Dash = {}

-- Scorp v1 contains one keyframe per direction. Blend those poses directly.
for _, name in { "Forward", "Backwards", "Left", "Right" } do
    local clip = folder:WaitForChild(name)
    local transforms = {}
    for _, pose in clip:GetDescendants() do
        if pose:IsA("Pose") then
            transforms[pose.Name] = pose.CFrame
        end
    end
    poses[name] = transforms
end

local function flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local lastRequest = -math.huge
input.InputBegan:Connect(function(key, processed)
    if processed or key.KeyCode ~= Enum.KeyCode.Q or input:GetFocusedTextBox()
        or game:GetService("GuiService").MenuIsOpen or os.clock() - lastRequest < 0.15 then
        return
    end
    local character = player.Character
    local h = character and character:FindFirstChildOfClass("Humanoid")
    if not h or not config.canUse(h) or active[character] then
        return
    end
    local dir = flat(h.MoveDirection)
    if dir.Magnitude < 0.01 then
        dir = flat(h.RootPart.CFrame.LookVector)
    end
    if dir.Magnitude > 0.01 then
        lastRequest = os.clock()
        remote:FireServer(character, dir.Unit, lock.isActive())
    end
end)

local function finish(character, dash)
    if dash.velocity then
        dash.velocity:Destroy()
        dash.attachment:Destroy()
    end
    if dash.trails then
        for _, trail in dash.trails do
            trail.Enabled = false
        end
    end
    active[character] = nil
end

-- Preload once so the real clip length is available on the first dash.
local soundTemplate = Instance.new("Sound")
soundTemplate.Name = "QuickDashSound"
soundTemplate.SoundId = config.Sound.Id
soundTemplate.Volume = config.Sound.Volume
soundTemplate.RollOffMinDistance = 10
soundTemplate.RollOffMaxDistance = config.Sound.MaxDistance
soundTemplate.Parent = script
task.spawn(function()
    game:GetService("ContentProvider"):PreloadAsync({ soundTemplate })
end)

local audioRandom = Random.new()

local function playDashSound(root)
    local sound = root:FindFirstChild(soundTemplate.Name)
    if not sound then
        sound = soundTemplate:Clone()
        sound.Parent = root
    end
    sound:Stop()
    local settings = config.Sound
    local offset = audioRandom:NextNumber(-1, 1)
    -- Avoid nearly identical pitches on consecutive dashes.
    if math.abs(settings.BaseSpeed + offset * settings.SpeedVariation - sound.PlaybackSpeed) < settings.SpeedVariation * 0.35 then
        offset += if offset > 0 then -1 else 1
    end
    sound.PlaybackSpeed = settings.BaseSpeed + offset * settings.SpeedVariation
    sound.Volume = settings.Volume * (1 + audioRandom:NextNumber(-1, 1) * settings.VolumeVariation)
    local started = os.clock()
    local function playTail()
        local remaining = config.Sound.Duration - (os.clock() - started)
        if remaining <= 0 or sound.Parent ~= root then return end
        sound.TimePosition = math.max(0, sound.TimeLength - remaining * sound.PlaybackSpeed)
        sound:Play()
    end
    if sound.IsLoaded then
        playTail()
    else
        sound.Loaded:Once(playTail)
    end
end

remote.OnClientEvent:Connect(function(character, direction, locked)
    if not character or active[character] then
        return
    end
    local h = character:FindFirstChildOfClass("Humanoid")
    if not h or not config.canUse(h) then
        return
    end
    local root = h.RootPart
    local relative = locked and root.CFrame:VectorToObjectSpace(direction) or Vector3.new(0, 0, -1)
    local dash = {
        h = h, root = root, elapsed = 0, dir = direction,
        longitudinal = poses[relative.Z > 0 and "Backwards" or "Forward"],
        lateral = poses[relative.X > 0 and "Right" or "Left"],
        blend = math.abs(relative.X) / (math.abs(relative.X) + math.abs(relative.Z)),
    }
    active[character] = dash
    if character == player.Character then
        local attachment = Instance.new("Attachment")
        attachment.Parent = root
        local velocity = Instance.new("LinearVelocity")
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
        velocity.PrimaryTangentAxis = Vector3.xAxis
        velocity.SecondaryTangentAxis = Vector3.zAxis
        velocity.MaxForce = root.AssemblyMass * 6000
        velocity.Parent = root
        dash.attachment, dash.velocity = attachment, velocity
    end
    playDashSound(root)
    playEffects(character, dash)
end)

run.PreSimulation:Connect(function(dt)
    if dt <= 0 then return end
    for character, dash in active do
        if not character.Parent or dash.root.Parent ~= character or not config.canUse(dash.h)
            or dash.elapsed >= config.Duration then
            finish(character, dash)
            continue
        end
        local start = dash.elapsed / config.Duration
        dash.elapsed = math.min(config.Duration, dash.elapsed + dt)
        if dash.velocity then
            local steer = flat(dash.h.MoveDirection)
            local dir = (dash.dir + steer * config.Steering).Unit
            local distance = config.distanceAt(dash.elapsed / config.Duration) - config.distanceAt(start)
            dash.velocity.PlaneVelocity = Vector2.new(dir.X, dir.Z) * (distance / dt)
            if not lock.isActive() then
                local root = dash.root
                root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
            end
        end
    end
end)

-- Sample after physics applies this frame's Motor6D transforms.
run.PostSimulation:Connect(function()
    for character, dash in active do
        if character.Parent and dash.root.Parent == character then
            afterimage(character, dash)
        end
    end
end)

function Dash.pose(character, rig)
    local dash = active[character]
    if not dash then return end
    local t = dash.elapsed / config.Duration
    local weight = math.min(1, t / 0.18, (1 - t) / 0.28)
    for i, motor in rig.motors do
        local name = motor.Part1 and motor.Part1.Name
        local a, b = dash.longitudinal[name], dash.lateral[name]
        if a and b then
            rig.base[i] = rig.base[i] or motor.Transform
            motor.Transform = motor.Transform:Lerp(a:Lerp(b, dash.blend), weight)
        end
    end
end

function Dash.isActive(character)
    return active[character] ~= nil
end

function Dash.fov(character)
    local dash = active[character]
    return dash and config.FovBoost * math.sin(math.pi * dash.elapsed / config.Duration) or 0
end

return Dash
