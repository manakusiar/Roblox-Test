local punchStride = require(script.Parent:WaitForChild("PunchStride"))
local Directional = {}
local localYaw = 0

-- Roblox forward is -Z. Reverse the stride for rear diagonals so the
-- feet never need to turn all the way around relative to the torso.
function Directional.resolve(x, z)
    local reverse = z > 0.38
    local sign = reverse and -1 or 1
    local yaw = math.atan2(-x * sign, math.max(0, -z * sign))
    return yaw, sign
end

function Directional.setLocal(root, direction, locked)
    if not locked or not root or direction.Magnitude < 0.01 then
        localYaw = 0
        return 1
    end
    local v = root.CFrame:VectorToObjectSpace(direction.Unit)
    local yaw, sign = Directional.resolve(v.X, v.Z)
    localYaw = yaw
    return sign
end

function Directional.apply(rig, isLocal, dt, now)
    local yaw = 0
    if rig.humanoid:GetState() == Enum.HumanoidStateType.Running then
        if isLocal then
            yaw = localYaw
        else
            -- Remote MoveDirection isn't replicated. Use horizontal travel.
            local root = rig.root
            local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
            local speed = math.sqrt(v.X * v.X + v.Z * v.Z)
            if speed > 1 then
                yaw = Directional.resolve(v.X / speed, v.Z / speed)
            end
        end
    end
    local previous = rig.strideYaw or 0
    local angle = previous + (yaw - previous) * (1 - math.exp(-dt / 0.065))
    rig.strideYaw = angle
    local stride, correction, weight = punchStride(rig, now)
    if not stride and math.abs(angle) < 0.001 then return end

    -- Turn the stance around the torso center and redirect the remaining
    -- swing inside each hip's mirrored joint frame. Leave the torso alone.
    local stance = CFrame.Angles(0, angle * 0.55, 0)
    local swing = CFrame.Angles(0, angle * 0.45, 0)
    for i = 5, 6 do
        local hip = rig.motors[i]
        local pivot = hip.C0
        local axis = pivot.Rotation:Inverse() * swing * pivot.Rotation
        local base = hip.Transform
        rig.base[i] = base
        local turn = pivot:Inverse() * stance * pivot * axis
        local result = turn * base * axis:Inverse()
        if stride then
            local walking = turn * stride[i-3] * axis:Inverse()
            local target = pivot:Inverse() * correction * pivot * walking
            result = result:Lerp(target, weight)
        end
        hip.Transform = result
    end
end

return Directional
