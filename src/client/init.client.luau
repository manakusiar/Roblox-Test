local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local input = game:GetService("UserInputService")
local config = storage:WaitForChild("Shared"):WaitForChild("Config")
local animations = require(config:WaitForChild("Animations"))
local movement = require(config:WaitForChild("Movement"))
local Landing = require(storage.Shared:WaitForChild("Landing"))
local request = storage:WaitForChild("SprintRequest")
local player = Players.LocalPlayer

local startBreathingIdle = require(script:WaitForChild("BreathingIdle"))
startBreathingIdle()

local shiftLock = require(script:WaitForChild("ShiftLock"))
local Dash = require(script:WaitForChild("DashController"))
local Directional = require(script:WaitForChild("Directional"))
local held = false
local requested = false
local activeCharacter
local tracks = {}
local current
local fov = movement.WalkFov

local function setHeld(value)
    held = value
end
input.InputBegan:Connect(function(key, processed)
    if not processed and key.KeyCode == Enum.KeyCode.LeftShift then
        setHeld(true)
    end
end)
input.InputEnded:Connect(function(key)
    if key.KeyCode == Enum.KeyCode.LeftShift then
        setHeld(false)
    end
end)
input.WindowFocusReleased:Connect(function()
    setHeld(false)
end)
game:GetService("GuiService").MenuOpened:Connect(function()
    setHeld(false)
end)
input.TextBoxFocused:Connect(function()
    setHeld(false)
end)

local function cleanup()
    RunService:UnbindFromRenderStep("R6Movement")
    setHeld(false)
    shiftLock.bind(nil)
    Directional.setLocal(nil, nil, false)
    requested = false
    activeCharacter = nil
    current = nil
    for _, track in tracks do
        track:Stop(0)
        track:Destroy()
    end
    table.clear(tracks)
    fov = movement.WalkFov
    if workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = fov
    end
end

local function bind(character)
    local humanoid = character:WaitForChild("Humanoid", 10)
    local animator = humanoid and humanoid:WaitForChild("Animator", 10)
    if not animator or character ~= player.Character or humanoid.Health <= 0 then
        return
    end
    if activeCharacter then
        cleanup()
    end
    activeCharacter = character
    humanoid.Died:Once(function()
        if activeCharacter == character then
            cleanup()
        end
    end)
    shiftLock.bind(humanoid)

    -- Missing clips leave the default Animate script in control.
    if humanoid.RigType == Enum.HumanoidRigType.R6 then
        for name, id in animations do
            local clip = Instance.new("Animation")
            clip.AnimationId = id
            local track = animator:LoadAnimation(clip)
            track.Priority = Enum.AnimationPriority.Movement
            track.Looped = name ~= "Jump"
            tracks[name] = track
        end
    else
        warn("R6 clips skipped. Select R6 Only in Avatar Settings.")
    end

    local carrySprint = false
    local walkGrace = 0
    local landingTracker = {}
    RunService:BindToRenderStep("R6Movement", Enum.RenderPriority.Camera.Value + 1, function(dt)
        local root = humanoid.RootPart
        local speed = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
        local state = humanoid:GetState()
        -- Start the crossfade on contact instead of dropping the fall track
        -- for the brief Landed state before Running.
        local impact = root and Landing.step(landingTracker, humanoid, root, os.clock())
        local softContact = state == Enum.HumanoidStateType.Landed and impact and impact.name == "Normal"
        local moving = (state == Enum.HumanoidStateType.Running or softContact)
            and humanoid.MoveDirection.Magnitude > 0 and speed > 0.5
        local allowed = shiftLock.update(dt, root, humanoid.MoveDirection, movement.ShiftLockRotationTime)
        local wantsSprint = held and allowed
        if wantsSprint ~= requested then
            requested = wantsSprint
            request:FireServer(character, requested)
        end
        local sprint = moving and requested and humanoid.WalkSpeed > movement.WalkSpeed
        local airborne = state == Enum.HumanoidStateType.Jumping
            or state == Enum.HumanoidStateType.Freefall
        if state == Enum.HumanoidStateType.Running then
            carrySprint = sprint
        elseif airborne and carrySprint then
            -- Coast in the current direction when controls are released. Use
            -- actual velocity so hitting a wall cannot restore lost momentum.
            if not root or speed < 0.5 then
                carrySprint = false
            elseif humanoid.MoveDirection.Magnitude < 0.01 then
                local v = root.AssemblyLinearVelocity
                humanoid:Move(Vector3.new(v.X, 0, v.Z) / math.max(speed, humanoid.WalkSpeed), false)
            end
        elseif state ~= Enum.HumanoidStateType.Landed then
            carrySprint = false
        end

        -- A/D reversals briefly lose input or cross zero speed. Keep the
        -- walk cycle running without extending physical movement or sprint.
        local nextTrack = moving and tracks[sprint and "Sprint" or "Walk"] or nil
        if moving and not sprint then
            walkGrace = 0.1
        elseif state == Enum.HumanoidStateType.Running and not moving and current == tracks.Walk then
            walkGrace = math.max(0, walkGrace - dt)
            if walkGrace > 0 then
                nextTrack = current
            end
        else
            walkGrace = 0
        end
        if state == Enum.HumanoidStateType.Jumping then
            nextTrack = tracks.Jump
        elseif state == Enum.HumanoidStateType.Freefall and root then
            if root.AssemblyLinearVelocity.Y > 0 then
                nextTrack = tracks.Jump
            else
                nextTrack = tracks.Fall
            end
        end
        local sign = 1
        if moving then
            sign = Directional.setLocal(root, humanoid.MoveDirection, shiftLock.isActive())
        elseif not nextTrack or state ~= Enum.HumanoidStateType.Running then
            Directional.setLocal(nil, nil, false)
        end
        if current ~= nextTrack then
            if current then
                current:Stop(movement.FadeTime)
            end
            current = nextTrack
            if current then
                current:Play(movement.FadeTime, 1, sign)
                if sign < 0 and current.Length > 0 then
                    current.TimePosition = current.Length
                end
            end
        end
        if moving and current then
            local base = sprint and movement.SprintSpeed or movement.WalkSpeed
            current:AdjustSpeed(sign * math.clamp(speed / base, 0.5, 1.5))
        end

        local target = carrySprint and movement.SprintFov or movement.WalkFov
        if fov ~= target then
            local step = (movement.SprintFov - movement.WalkFov) * dt / movement.FadeTime
            fov += math.clamp(target - fov, -step, step)
        end
        if workspace.CurrentCamera then
            workspace.CurrentCamera.FieldOfView = fov + Dash.fov(character)
        end
    end)
end

player.CharacterRemoving:Connect(function(character)
    if activeCharacter == character then
        cleanup()
    end
end)
player.CharacterAdded:Connect(bind)
if player.Character then
    bind(player.Character)
end
