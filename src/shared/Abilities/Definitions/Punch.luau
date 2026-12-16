-- Source clips are keyed at 60 fps. Contact is the forward strike pose.
local function strike(id, damage, contact, frames, overlap)
    return {
        Animation = "rbxassetid://"..id, Damage = damage,
        Impact = contact / 60, Duration = frames / 60,
        Interval = (frames - overlap) / 60,
    }
end

return {
    Scaling = {Damage={Strength=0.25}},
    Id = "punch", Name = "Punch", Kind = "Active", SpellType = "Active",
    Description = "Click to chain four punches. The final hit knocks the target back.",
    AllowedSlots = { "Primary" }, Tags = { "Melee", "Combo" },
    Stats = { Range = 5, Knockback = 26, SpeedMultiplier = 0.6, AttackSpeed = 1.25 },
    Idle = "rbxassetid://130262069046282",
    Combo = {
        Reset = 1.2, Buffer = 0.20, Blend = 6 / 60,
        Steps = {
            strike("76152683131331", 5, 31, 50, 6),
            strike("108938934009229", 5, 29, 50, 6),
            strike("96376881873228", 7, 30, 50, 6),
            strike("104765684844583", 10, 28, 58, 0),
        },
    },
}
