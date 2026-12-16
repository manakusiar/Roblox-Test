-- Slot names are stable assignment keys. Several slots may share a Type.
return {
    Slots = {
        { Slot = "Primary", Type = "Primary", Key = "MouseButton1", Label = "LMB" },
        { Slot = "Utility", Type = "Utility", Key = "Q", Label = "Q" },
        { Slot = "Skill", Type = "Skill", Key = "E", Label = "E" },
        { Slot = "Special", Type = "Special", Key = "R", Label = "R" },
    },
    Learned = { "punch", "leap", "dash", "haste", "focus" },
    Defaults = { Primary = "punch", Utility = "dash", Skill = "haste", Special = "focus" },
    AllowDuplicates = false,
    CombatLockDuration = 5, -- zero disables the combat lock
}
