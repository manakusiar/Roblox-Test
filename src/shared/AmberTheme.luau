-- Shared palette for AmberStyles and interactive HUD states.
local hex = Color3.fromHex
local theme = {
    Background = hex("101317"),
    Window = hex("19181C"),
    Control = hex("28272B"),
    Action = hex("382F26"),
    Divider = hex("60492E"),
    Outline = hex("A9783D"),
    Text = hex("F3EFE6"),
    Muted = hex("B7B9BA"),
    Secondary = hex("B8BABA"),
    Accent = hex("FFAD41"),
    SoftAccent = hex("DBAE74"),
    Cooldown = hex("FF901A"),
    Health = hex("B54B49"),
    Crosshair = hex("FFFFFF"),
    Tab = hex("232226"),
    ActiveTab = hex("503B26"),
    InactiveOutlineTransparency = 0.55,
    DragOutlineThickness = 3,
    DragTint = 0.32,
    BodyFont = Enum.Font.RobotoCondensed,
    HeadingFont = Enum.Font.GothamBold,
    PageTitleSize = 23,
    AbilityTitleSize = 20,
    HealthLabelSize = 15,
    ShortcutSize = 14,
    SectionTitleSize = 13,
}

-- Matches the SideMenu tab hierarchy. Only affects the supplied button.
function theme.applyTab(button, active)
    button.Outline.Transparency = active and 0 or theme.InactiveOutlineTransparency
    button.Label.TextColor3 = active and theme.Accent or theme.Text
    button.BackgroundColor3 = active and theme.ActiveTab or theme.Tab
end

return table.freeze(theme)
