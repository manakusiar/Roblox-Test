local samples = require(script.Parent:WaitForChild("StrideSamples"))
local punch = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Abilities")).Get("punch")
local clips = {[punch.Idle] = true}
for _,step in ipairs(punch.Combo.Steps) do clips[step.Animation] = true end

-- Read the live movement tracks even while Action priority masks their hip poses.
-- TimePosition follows speed changes and reversed strides without a separate clock.
return function(rig, now)
    local character = rig.root.Parent
    local started = character:GetAttribute("PunchStarted")
    if not started or now - started > math.max(3.2, 1 / (character:GetAttribute("PunchSpeed") or 1))
        or rig.humanoid:GetState() ~= Enum.HumanoidStateType.Running then return end
    local animator = rig.humanoid:FindFirstChildOfClass("Animator")
    if not animator then return end

    local action, movement = 0, 0
    local pose = {}
    for _,track in animator:GetPlayingAnimationTracks() do
        local id = track.Animation and track.Animation.AnimationId
        local weight = track.WeightCurrent
        local frames = samples[id]
        if clips[id] then
            action += weight
        elseif frames and weight > 0 and track.Length > 0 then
            local f = (track.TimePosition / track.Length % 1) * (#frames - 1)
            local index = math.floor(f) + 1
            movement += weight
            for joint = 1,3 do
                local value = frames[index][joint]:Lerp(frames[index+1][joint], f % 1)
                pose[joint] = pose[joint] and pose[joint]:Lerp(value, weight / movement) or value
            end
        end
    end
    if action <= 0 or movement <= 0 then return end

    -- R6 hips are children of the twisting torso. Restore the stride in root space.
    local root = rig.motors[1]
    local correction = root.C1 * root.Transform:Inverse() * pose[1] * root.C1:Inverse()
    return pose, correction, math.min(1, movement, action)
end
