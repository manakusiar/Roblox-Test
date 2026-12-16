local player = game:GetService("Players").LocalPlayer
local storage = game:GetService("ReplicatedStorage")
local abilities = storage:WaitForChild("Shared"):WaitForChild("Abilities")
local punch = require(abilities).Get("punch")
local dash = require(script.Parent:WaitForChild("DashController"))
local animations = {}
local function clip(id)
    local animation = Instance.new("Animation")
    animation.AnimationId = id
    table.insert(animations, animation)
    return animation
end
for _, step in ipairs(punch.Combo.Steps) do clip(step.Animation) end
local idleClip = clip(punch.Idle)
task.spawn(function()
    game:GetService("ContentProvider"):PreloadAsync(animations, function(id, status)
        if status ~= Enum.AssetFetchStatus.Success then warn("Punch animation unavailable", id, status) end
    end)
end)

local bound, animator, tracks, idle, current, lastStart
local fadeAt, fadeTime
local function reset()
    if tracks then
        for _, track in pairs(tracks) do
            track:Stop(0)
            track:Destroy()
        end
    end
    bound, animator, tracks, idle, current, lastStart = nil, nil, nil, nil, nil, nil
end
player.CharacterRemoving:Connect(reset)

-- Tracks played on the owning player's Animator replicate to other players.
game:GetService("RunService").Heartbeat:Connect(function()
    local character = player.Character
    local h = character and character:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then
        if bound then reset() end
        return
    end
    if bound ~= character then
        reset()
        animator = h:FindFirstChildOfClass("Animator")
        if not animator then return end
        bound, tracks = character, {}
        for i, animation in ipairs(animations) do
            local track = animator:LoadAnimation(animation)
            tracks[i] = track
            track.Looped = animation == idleClip
            track.Priority = if track.Looped then Enum.AnimationPriority.Action else Enum.AnimationPriority.Action2
            if track.Looped then idle = track end
        end
    end
    local started = character:GetAttribute("PunchStarted")
    local index = character:GetAttribute("PunchStep")
    local elapsed = started and workspace:GetServerTimeNow() - started
    local casting = character:GetAttribute("Casting")
    local step = punch.Combo.Steps[index]
    local speed = character:GetAttribute("PunchSpeed") or 1
    if not started or not step or elapsed > math.max(3, step.Duration / speed)
        or dash.isActive(character) or (casting and casting ~= "punch") then
        if current then current:Stop(0.06) end
        if idle.IsPlaying then idle:Stop(0.12) end
        current, lastStart = nil, started
        return
    end
    if started ~= lastStart and tracks[index].Length > 0 then
        lastStart = started
        local position = math.max(0, elapsed * speed)
        fadeTime = punch.Combo.Blend / speed
        if current then current:Stop(fadeTime) end
        current = nil
        if position < step.Duration - punch.Combo.Blend then
            current = tracks[index]
            current:Play(fadeTime, 1, speed)
            -- Account for attribute replication time without delaying server damage.
            current.TimePosition = position
            fadeAt = (step.Duration - punch.Combo.Blend) / speed
        end
    elseif current and elapsed >= fadeAt then
        -- Blend back into stance if the next punch never arrives.
        current:Stop(fadeTime)
        current = nil
    end
    local standing = h.MoveDirection.Magnitude < 0.05 and h:GetState() == Enum.HumanoidStateType.Running
    if standing and not idle.IsPlaying then idle:Play(0.12) end
    if not standing and idle.IsPlaying then idle:Stop(0.1) end
end)

return true
