return {
    Icon="focus",
    Id="secondWind", Name="Second Wind", Kind="Active", SpellType="Active",
    Description="Recover stamina. Scales with Endurance.",
    AllowedSlots={"Special","Skill"}, Cooldown=18, Stats={Recovery=20}, Scaling={Recovery={Endurance=2}},
}
