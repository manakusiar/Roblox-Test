return {
    WalkSpeed = 16,
    SprintSpeed = 32,
    AccelerationTime = 0.12,
    DecelerationTime = 0.15,
    ShiftLockRotationTime = 0, -- Seconds. Set to 0.08 for the previous smoothing.
    Lean = {
        -- Maximum angles in degrees, response times in seconds.
        Walk = 4,
        Sprint = 9,
        Backward = 3,
        Strafe = 7,
        Turn = 4,
        Response = 0.095,
        Recovery = 0.14,
    },
    FadeTime = 0.15,
    WalkFov = 70,
    SprintFov = 78,
}
