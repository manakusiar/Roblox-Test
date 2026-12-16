local shared = game:GetService("ReplicatedStorage").Shared
local Stats = require(shared.StatModifiers)
local movement = require(shared.Config.Movement)
local sources = setmetatable({}, { __mode = "k" })
local MovementStats = {}

-- Use a distinct key per equipped item, perk or effect. Pass nil to remove it.
function MovementStats.set(character, source, bonus)
    local active = sources[character] or {}
    sources[character] = active
    active[source] = bonus
    local flat, percent, multiplier = Stats.combine(active)
    character:SetAttribute("SpeedFlat", flat)
    character:SetAttribute("SpeedPercent", percent)
    character:SetAttribute("SpeedMultiplier", multiplier)
    character:SetAttribute("WalkTarget", Stats.apply(movement.WalkSpeed, flat, percent, multiplier))
    character:SetAttribute("SprintTarget", Stats.apply(movement.SprintSpeed, flat, percent, multiplier))
end

return MovementStats
