local MovementStats = require(script.Parent.MovementStats)

local function begin(cast)
    local character = cast.character
    MovementStats.set(character, "Punch", { multiplier = cast.stats.SpeedMultiplier })
    character:SetAttribute("PunchStep", cast.index)
    character:SetAttribute("PunchSpeed", cast.speed)
    character:SetAttribute("PunchStarted", cast.started)
    return function(cancelled)
        if cancelled then
            MovementStats.set(character, "Punch", nil)
            character:SetAttribute("PunchStarted", nil)
            return
        end
        -- Hold through recovery. A chained punch takes ownership during the crossfade.
        local step = cast.definition.Combo.Steps[cast.index]
        local endsAt = cast.started + step.Duration / cast.speed
        task.delay(math.max(0, endsAt - workspace:GetServerTimeNow()), function()
            if character.Parent and character:GetAttribute("PunchStarted") == cast.started then
                MovementStats.set(character, "Punch", nil)
            end
        end)
    end
end

-- Select one visible target in front at impact, independent of client aim.
local function resolve(cast)
    local character = cast.character
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local range = cast.stats.Range
    if range <= 0 then return end
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = { character }
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances = { character }
    local center = root.CFrame * CFrame.new(0, 0, -range / 2)
    local seen = {}
    local closest, target, targetRoot = range, nil, nil
    for _, part in workspace:GetPartBoundsInBox(center, Vector3.new(4.5, 5, range), overlap) do
        local model = part:FindFirstAncestorOfClass("Model")
        if not model or seen[model] then continue end
        seen[model] = true
        local h = model:FindFirstChildOfClass("Humanoid")
        local other = h and h.RootPart
        if not other or h.Health <= 0 or model:FindFirstChildOfClass("ForceField") then continue end
        local offset = other.Position - root.Position
        if offset.Magnitude > closest or offset:Dot(root.CFrame.LookVector) <= 0 then continue end
        local hit = workspace:Raycast(root.Position, offset, ray)
        if hit and not hit.Instance:IsDescendantOf(model) then continue end
        closest, target, targetRoot = offset.Magnitude, h, other
    end
    if not target then return end
    local before = target.Health
    target:TakeDamage(cast.stats.Damage)
    if target.Health < before then
        local now = workspace:GetServerTimeNow()
        cast.character:SetAttribute("LastCombatHit", now)
        if target.Parent then target.Parent:SetAttribute("LastCombatHit", now) end
    end
    if cast.index == #cast.definition.Combo.Steps and not targetRoot.Anchored and targetRoot.Parent then
        targetRoot:ApplyImpulse(root.CFrame.LookVector * cast.stats.Knockback * targetRoot.AssemblyMass)
    end
end

return { begin = begin, resolve = resolve }
