-- Numeric offsets override emitter depth. true keeps the template's own depths.
local body = {
    Head = -2, Torso = -2,
    ["Left Arm"] = -1, ["Right Arm"] = -1,
    ["Left Leg"] = -1, ["Right Leg"] = -1,
}

return {
    AnimeShield = {
        { Template = "AnimeShield", Parts = { HumanoidRootPart = true }, InitialBurst = 1 },
    },
    Fire = {
        { Template = "FireAura", Parts = body },
    },
}
