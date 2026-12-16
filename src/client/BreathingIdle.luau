-- Original neutral R6 breathing loop. Each client poses visible players locally.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Dash = require(script.Parent:WaitForChild("DashController"))
local Directional = require(script.Parent:WaitForChild("Directional"))
local Lean = require(script.Parent:WaitForChild("BodyLean"))
local period = 4
local fade = 0.22
local poses = {}
local joints = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }

local function getRig(character)
    local torso = character:FindFirstChild("Torso")
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not torso or not root or not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
        return
    end
    local rig = { humanoid = humanoid, root = root, weight = 0, motors = {}, base = {}, landing = {} }
    for i, name in joints do
        local motor = (i == 1 and root or torso):FindFirstChild(name)
        if not motor or not motor:IsA("Motor6D") then
            return
        end
        rig.motors[i] = motor
    end
    return rig
end

local function isIdle(rig)
    local h = rig.humanoid
    if h.Health <= 0 or h:GetState() ~= Enum.HumanoidStateType.Running
        or h.MoveDirection.Magnitude > 0.01 or h.FloorMaterial == Enum.Material.Air then
        return false
    end
    local velocity = rig.root.AssemblyLinearVelocity
    if velocity.X ^ 2 + velocity.Z ^ 2 > 0.25 then
        return false
    end
    local animator = h:FindFirstChildOfClass("Animator")
    if not animator then
        return false
    end
    for _, track in animator:GetPlayingAnimationTracks() do
        if track.Priority ~= Enum.AnimationPriority.Core and track.Priority ~= Enum.AnimationPriority.Idle
            and track.WeightCurrent > 0.01 then
            return false
        end
        -- R6's built-in emotes can also use Core priority.
        if track.Priority == Enum.AnimationPriority.Core and track.Name ~= "idle"
            and track.Name ~= "Animation" and track.Name ~= "IdleAnim"
            and track.Name ~= "Animation1" and track.Name ~= "Animation2"
            and track.WeightCurrent > 0.01 then
            return false
        end
    end
    return true
end

local function pose(motor, offset, weight)
    -- Express offsets in parent space despite the mirrored R6 joint axes.
    local basis = motor.C0.Rotation
    motor.Transform = motor.Transform:Lerp(basis:Inverse() * offset * basis, weight)
end

local function update(rig, phase, dt)
    local target = isIdle(rig) and 1 or 0
    local w = math.clamp(rig.weight + (target * 2 - 1) * dt / fade, 0, 1)
    rig.weight = w
    if w == 0 then
        return
    end

    local breath = (1 - math.cos(phase)) / 2
    -- Settle over each leg, with the arms trailing the torso slightly.
    local shift = math.sin(phase * 0.4)
    local sway = math.sin(phase * 0.4 - 0.32)
    local rad = math.rad
    local lift = 0.055 * breath - 0.018 * shift * shift
    local torso = CFrame.new(0.095 * shift, lift, 0)
        * CFrame.Angles(rad(1.6 * (breath - 0.5)), rad(3.5 * sway), rad(-2 * shift))

    -- Alternate glances with a pause facing forward between them.
    local look = math.sin(phase / 6) ^ 13
    local motors = rig.motors
    pose(motors[1], torso, w)
    pose(motors[2], CFrame.Angles(
        rad(1.3 * math.sin(phase) - 2 * math.abs(look)),
        rad(14 * look - 2 * sway),
        rad(1.5 * shift)
    ), w)

    local shoulder = 0.03 * breath
    local angle = rad(4 + 2 * breath)
    local swing = rad(4 * sway + 1.5 * math.sin(phase - 0.4))
    pose(motors[3], CFrame.new(0, shoulder, 0) * CFrame.Angles(swing, 0, angle + rad(sway)), w)
    pose(motors[4], CFrame.new(0, shoulder, 0) * CFrame.Angles(-swing, 0, -angle + rad(sway)), w)

    -- Undo the torso motion around each hip's own joint pivot.
    local root = motors[1].C0.Position
    local inverse = CFrame.new(root) * torso:Inverse() * CFrame.new(-root)
    for i = 5, 6 do
        local hip = motors[i]
        local correction = hip.C0:Inverse() * inverse * hip.C0
        hip.Transform = hip.Transform:Lerp(correction, w)
    end
end

local Landing = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Landing"))

local function absorb(rig, profile, t)
    local amount = Landing.compression(t)
    if profile.name == "Normal" then
        -- Ease into a shallow dip over 0.1s, then release without a held pose.
        -- Keep the stride visible when carrying speed through touchdown.
        local v = rig.root.AssemblyLinearVelocity
        local stride = math.clamp(math.sqrt(v.X * v.X + v.Z * v.Z) / 12, 0, 1)
        local phase = t < 0.32 and t / 0.32 or (1 - t) / 0.68
        amount = phase * phase * (3 - 2 * phase) * (0.72 - 0.5 * stride)
    end
    local lean = math.rad(profile.lean)
    local function settle(index, delta)
        local motor = rig.motors[index]
        rig.base[index] = rig.base[index] or motor.Transform
        pose(motor, delta, amount)
    end

    -- Blend from the sampled animation into a fixed pose so the falling
    -- track cannot cancel the crouch. Rotate the torso about the hips.
    local hips = CFrame.new(0, -1, 0)
    local torso = CFrame.new(0, -profile.depth, 0) * hips
        * CFrame.Angles(-lean, 0, 0) * hips:Inverse()
    settle(1, torso)
    settle(2, CFrame.Angles(lean * 0.65, 0, 0))
    settle(3, CFrame.Angles(-lean * 0.6, 0, lean * 0.85))
    settle(4, CFrame.Angles(lean * 1.65, 0, -lean * 0.85))
    local spread = math.acos(1 - profile.depth / 2)
    settle(5, CFrame.Angles(lean + spread, 0, 0))
    settle(6, CFrame.Angles(lean - spread, 0, 0))
end

local options = require(script.Parent:WaitForChild("PlayerOptions"))
local function cameraImpact()
    if not options.LandingMotion then return end
    local rig = poses[Players.LocalPlayer]
    local camera = workspace.CurrentCamera
    if not rig or not rig.impact or rig.impact.dip == 0 or not camera
        or camera.CameraSubject ~= rig.humanoid or camera.CameraType == Enum.CameraType.Scriptable then
        return
    end
    local t = rig.progress
    local dip = rig.impact.dip * Landing.compression(t)
    local shake = rig.impact.dip > 0.2 and math.rad(0.85) * math.sin(t * 8 * math.pi) * (1 - t)^3 or 0
    camera.CFrame = camera.CFrame * CFrame.new(0, -dip, 0) * CFrame.Angles(shake, 0, 0)
end

return function()
    RunService:BindToRenderStep("R6LandingCamera", Enum.RenderPriority.Camera.Value + 2, cameraImpact)
    -- Remove the additive pose before Animator samples the next frame.
    RunService.PreAnimation:Connect(function()
        for _, rig in poses do
            for i, transform in rig.base do
                rig.motors[i].Transform = transform
            end
            table.clear(rig.base)
        end
    end)
    Players.PlayerRemoving:Connect(function(player)
        poses[player] = nil
    end)
    -- Animator writes the base transforms before PreSimulation each frame.
    RunService.PreSimulation:Connect(function(dt)
        local time = workspace:GetServerTimeNow()
        for _, player in Players:GetPlayers() do
            local character = player.Character
            local rig = poses[player]
            if not character or not character.Parent then
                poses[player] = nil
                continue
            end
            if not rig or rig.root.Parent ~= character then
                rig = getRig(character)
                poses[player] = rig
            end
            if rig then
                rig.impact, rig.progress = Landing.step(rig.landing, rig.humanoid, rig.root, time)
                update(rig, (time / period + 30 * (player.UserId % 97) / 97) * 2 * math.pi, dt)
                Directional.apply(rig, player == Players.LocalPlayer, dt, time)
                Lean.apply(rig, dt, Dash.isActive(character), player == Players.LocalPlayer)
                if rig.impact then
                    if rig.progress == 0 and player == Players.LocalPlayer and RunService:IsStudio() then
                        print("[Landing/client] Pose:", rig.impact.name)
                    end
                    absorb(rig, rig.impact, rig.progress)
                end
                Dash.pose(character, rig)
            end
        end
    end)
end
