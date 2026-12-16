return {
    Icon="haste",
    Id="stride", Name="Wind Stride", Kind="Active", SpellType="Timed", Duration=4,
    Description="Run faster for four seconds. Scales with Dexterity.",
    AllowedSlots={"Utility","Skill"}, Cooldown=10, Cost={Stamina=12},
    Stats={SpeedMultiplier=1.3}, Scaling={SpeedMultiplier={Dexterity=.01}},
}
