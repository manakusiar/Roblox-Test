local normal = { name = "Normal", duration = 0.32, depth = 0.24, lean = 14, dip = 0, speed = 1 }
local medium = { name = "Medium", duration = 0.38, depth = 0.60, lean = 30, dip = 0.20, speed = 0.1 }
local heavy = { name = "Heavy", duration = 1, depth = 0.74, lean = 40, dip = 0.36, speed = 0 }

local Landing = {}

function Landing.classify(speed)
    if speed >= 100 then
        return heavy
    elseif speed >= 65 then
        return medium
    elseif speed >= 18 then
        return normal
    end
    return nil
end

-- Maintain a separate tracker on each side. Contact can skip the Landed state
-- and network updates can miss the final downward velocity sample.
function Landing.sample(tracker, airborne, grounded, y, vertical, gravity, now)
    if airborne then
        tracker.active = nil
        tracker.top = math.max(tracker.top or y, y)
        tracker.peak = math.max(tracker.peak or 0, -vertical)
    elseif grounded then
        if tracker.top then
            local drop = math.max(0, tracker.top - y)
            local speed = math.max(tracker.peak, math.sqrt(2 * gravity * drop))
            tracker.active = Landing.classify(speed)
            tracker.start = now
            tracker.top, tracker.peak = nil, nil
        end
    else
        tracker.active, tracker.top, tracker.peak = nil, nil, nil
    end

    local profile = tracker.active
    if profile then
        local progress = (now - tracker.start) / profile.duration
        if progress < 1 then
            return profile, progress
        end
        tracker.active = nil
    end
    return nil, 0
end

function Landing.step(tracker, humanoid, root, now)
    local states = Enum.HumanoidStateType
    local state = humanoid:GetState()
    local running = state == states.Running
    local grounded = state == states.Landed or (running and humanoid.FloorMaterial ~= Enum.Material.Air)
    local airborne = state == states.Freefall or state == states.Jumping or (running and not grounded)
    return Landing.sample(tracker, airborne, grounded, root.Position.Y,
        root.AssemblyLinearVelocity.Y, workspace.Gravity, now)
end

local function smooth(x)
    return x * x * (3 - 2 * x)
end

function Landing.compression(t)
    if t < 0.16 then
        return smooth(t / 0.16)
    elseif t < 0.32 then
        return 1
    end
    return smooth((1 - t) / 0.68)
end

function Landing.speedFactor(profile, t)
    return profile.speed + (1 - profile.speed) * smooth(math.max(0, t - 0.2) / 0.8)
end

return Landing
