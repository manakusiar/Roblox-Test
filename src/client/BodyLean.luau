local movement = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Movement"))
local config = movement.Lean
local Lean = {}

-- Velocity is in character space. Side acceleration adds a short bank
-- when the player changes course, even outside Shift Lock.
function Lean.targets(x, z, lateralAcceleration)
    local speed = math.sqrt(x*x + z*z)
    if speed < 0.5 then return 0, 0 end
    local stride = math.min(1, speed / movement.WalkSpeed)
    local sprint = math.clamp((speed - movement.WalkSpeed) / (movement.SprintSpeed - movement.WalkSpeed), 0, 1)
    local pitch = z > 0 and config.Backward or config.Walk + (config.Sprint - config.Walk) * sprint
    local bank = config.Turn * math.clamp(lateralAcceleration / 140, -1, 1)
    return pitch * z / speed * stride, -(config.Strafe * x / speed + bank) * stride
end

function Lean.apply(rig, dt, dashing, isLocal)
    local h, root = rig.humanoid, rig.root
    local grounded = h:GetState() == Enum.HumanoidStateType.Running
        and h.FloorMaterial ~= Enum.Material.Air and h.Health > 0
    local moving = grounded and not dashing and (not isLocal or h.MoveDirection.Magnitude > 0.01)
    local pitch, roll = 0, 0
    if moving then
        local v = root.AssemblyLinearVelocity
        local flat = Vector3.new(v.X, 0, v.Z)
        local travel = root.CFrame:VectorToObjectSpace(flat)
        local change = flat - (rig.previousTravel or flat)
        local acceleration = change:Dot(root.CFrame.RightVector) / math.max(dt, 0.001)
        pitch, roll = Lean.targets(travel.X, travel.Z, acceleration)
        rig.previousTravel = flat
    else
        rig.previousTravel = nil
    end

    local response = moving and config.Response or config.Recovery
    if dashing or not grounded then response = 0.035 end
    local blend = 1 - math.exp(-dt / response)
    rig.pitch = (rig.pitch or 0) * (1 - blend) + pitch * blend
    rig.roll = (rig.roll or 0) * (1 - blend) + roll * blend
    if math.abs(rig.pitch) + math.abs(rig.roll) < 0.01 then return end

    local motors = rig.motors
    local hips = CFrame.new((motors[5].C0.Position + motors[6].C0.Position) * 0.5)
    local rotation = CFrame.Angles(math.rad(rig.pitch), 0, math.rad(rig.roll))
    local tilt = hips * rotation * hips:Inverse()
    local joint = motors[1]
    rig.base[1] = joint.Transform
    joint.Transform = joint.Transform * joint.C1:Inverse() * tilt * joint.C1

    -- Undo the torso rotation at both hips to preserve the directional stride.
    local inverse = tilt:Inverse()
    for i = 5, 6 do
        local hip = motors[i]
        rig.base[i] = rig.base[i] or hip.Transform
        hip.Transform = hip.C0:Inverse() * inverse * hip.C0 * hip.Transform
    end

    -- Counter-rotate the head slightly to keep the gaze near level.
    local neck = motors[2]
    local basis = neck.C0.Rotation
    rig.base[2] = neck.Transform
    local steady = CFrame.identity:Lerp(rotation:Inverse(), 0.65)
    neck.Transform = basis:Inverse() * steady * basis * neck.Transform
end

return Lean
