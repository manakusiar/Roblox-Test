return {
    Icon="dash",
    Id="foxStep", Name="Fox Step", Kind="Active", SpellType="Timed", Duration=3,
    Description="A burst of movement speed that scales with Charisma.",
    AllowedSlots={"Utility"}, Cooldown=8, Cost={Stamina=15}, Contract="Fox",
    Stats={SpeedMultiplier=1.45}, Scaling={SpeedMultiplier={Charisma=.01}},
}
