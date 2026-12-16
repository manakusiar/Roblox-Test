local MovementStats = require(script.Parent.MovementStats)

local function speedEffect(cast)
    local key = "Ability_" .. cast.id
    MovementStats.set(cast.character, key, { multiplier = cast.stats.SpeedMultiplier })
    return function()
        MovementStats.set(cast.character, key, nil)
    end
end

return {
    punch = require(script.Parent.PunchAbility),
    dash = require(script.Parent.DashAbility),
    leap = function(cast)
        local root = cast.character:FindFirstChild("HumanoidRootPart")
        if root then
            local velocity = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(velocity.X, cast.stats.Speed, velocity.Z)
        end
    end,
    haste = speedEffect,
    stride = speedEffect,
    foxStep = speedEffect,
    secondWind = function(cast)
        local character = cast.character
        character:SetAttribute("Stamina", math.min(character:GetAttribute("MaxStamina") or 100,
            (character:GetAttribute("Stamina") or 0) + cast.stats.Recovery))
    end,
    focus = function(cast)
        local humanoid = cast.character:FindFirstChildOfClass("Humanoid")
        local cleanup = speedEffect(cast)
        return cleanup, function(dt)
            if humanoid and humanoid.Health > 0 then
                humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + cast.stats.HealingPerSecond * dt)
            end
        end
    end,
}
