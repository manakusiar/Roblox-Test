local hex = Color3.fromHex
local theme = {
    Background = hex("25262A"), Window = hex("292A2E"),
    Control = hex("36373C"), Action = hex("45464C"),
    Divider = hex("505158"), Outline = hex("505158"),
    Text = hex("F2F2F4"), Muted = hex("BCBDC5"), Secondary = hex("CDCED4"),
    Accent = hex("FFB33B"), SoftAccent = hex("FFD295"), Cooldown = hex("BC7622"),
    Health = hex("CA5559"), Crosshair = hex("FFFFFF"),
    Tab = hex("313237"), ActiveTab = hex("FFB33B"),
    DragOutlineThickness = 2, DragTint = 0.32,
    BodyFont = Enum.Font.RobotoCondensed, HeadingFont = Enum.Font.RobotoCondensed,
    PageTitleSize = 20, AbilityTitleSize = 18, HealthLabelSize = 15,
    ShortcutSize = 13, SectionTitleSize = 13,
    NavigationIcons = true,
}

function theme.customize(rules, heading)
    rules.Radius15.CornerRadius = UDim.new(0,5)
    rules.Radius10.CornerRadius = UDim.new(0,4)
    rules.Radius9.CornerRadius = UDim.new(0,3)
    rules.Radius6.CornerRadius = UDim.new(0,2)
    rules.Radius4.CornerRadius = UDim.new(0,2)
    rules.ButtonCorner.CornerRadius = UDim.new(0,2)
    rules.Window.BackgroundTransparency = 0.055
    rules.NavigationPanel.BackgroundTransparency = 0.05
    rules.HotbarSlot.BackgroundTransparency = 0.06
    for _,name in {"PageTitle", "AbilityTitle", "SectionTitle", "OptionHeading", "ActionLabel"} do
        rules[name].TextColor3 = theme.Text
    end
    rules.OptionHeading.FontFace = heading
    for _,name in {"Body", "SettingLabel", "ValueLabel", "ActionLabel", "Hint"} do
        rules[name].TextSize = 15
    end
    for _,name in {"HealthLabel", "Keybind", "Status", "Notification"} do
        rules[name].TextStrokeTransparency = 1
    end
    rules.HeavyOutline.Color = theme.Outline
    rules.HeavyOutline.Thickness = 1
    rules.AccentOutline.Color = theme.Outline
    rules.AccentOutline.Thickness = 1
    rules.BronzeOutline.Thickness = 1
    rules.NavigationOutline.Color = theme.Outline
    rules.IconPixel.BackgroundColor3 = theme.Secondary
    rules.CloseButton.BackgroundColor3 = hex("A84146")
    rules.CloseLabel.TextColor3 = theme.Text
    rules.Shortcut.BackgroundColor3 = theme.Background
    rules.Shortcut.TextColor3 = theme.Accent
end

function theme.applyTab(button, active)
    button.Outline.Transparency = active and 1 or 0.7
    button.Label.TextColor3 = active and theme.Background or theme.Text
    button.BackgroundColor3 = active and theme.ActiveTab or theme.Tab
end

return table.freeze(theme)
