local Dash = {
    Distance = 16,
    Duration = 0.28,
    Cooldown = 1,
    Sound = {
        Id = "rbxassetid://136320987701592", -- Quick Dash by GGMANOOOTH
        Duration = 0.54,
        Volume = 0.3,
        BaseSpeed = 0.94,
        SpeedVariation = 0.05,
        VolumeVariation = 0.06,
        MaxDistance = 70,
    },
    Afterimages = {
        CollisionGroup = "DashAfterimages",
        Count = 5,
        Interval = 0.05,
        Lifetime = 0.2,
        Transparency = 0.6,
        MaxDistance = 100,
    },
    Effects = {
        MaxDistance = 100,
        DustCount = 12,
        TrailLifetime = 0.095,
        TrailWidth = 0.14,
        BurstRadius = 3.2,
        BurstDuration = 0.24,
    },
    Steering = 0.22,
    FovBoost = 4,
}

-- Integral of a decelerating speed curve, normalized to one dash.
function Dash.distanceAt(t)
    return Dash.Distance * (1.8 * t - 0.8 * t * t)
end

function Dash.canUse(h)
    local s = h:GetState()
    local states = Enum.HumanoidStateType
    return h.Health > 0 and not h.Sit and not h.PlatformStand and h.RootPart and not h.RootPart.Anchored
        and (s == states.Running or s == states.Landed or s == states.Jumping or s == states.Freefall)
end

function Dash.grounded(h)
    local s = h:GetState()
    return s == Enum.HumanoidStateType.Landed or
        (s == Enum.HumanoidStateType.Running and h.FloorMaterial ~= Enum.Material.Air)
end

return Dash
