return {
    Id = "haste", Name = "Haste", Kind = "Active", SpellType = "Timed",
    Aura = "Fire",
    Description = "Move faster. Recast to refresh.", Tags = { "Movement", "Buff" },
    AllowedSlots = { "Skill", "Utility" }, Windup = 0.3, Duration = 5, Cooldown = 12,
    Stats = { SpeedMultiplier = 1.5 },
}
