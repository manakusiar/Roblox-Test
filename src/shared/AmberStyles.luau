-- Native rules shared by every linked ScreenGui. Tags are stored in the Rojo models.
local themes = {
    Graphite = require(script.Parent:WaitForChild("GraphiteTheme")),
    Amber = require(script.Parent:WaitForChild("AmberTheme")),
}
local styles = { names = {"Amber", "Graphite"} }
local current = styles.names[1]
local sheets = {}
local links = {}

local function getSheet(name)
    if sheets[name] and sheets[name].Parent then return sheets[name] end
    local theme = themes[name]
    local heading = Font.fromEnum(theme.HeadingFont)
    if theme.NavigationIcons then heading.Bold = true end
    local body = Font.fromEnum(theme.BodyFont)

    local components = {
        Container = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0 },
        HealthLabel = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Text, TextSize = theme.HealthLabelSize, TextStrokeTransparency = 0.7 },
        HealthTrack = { BackgroundColor3 = theme.Tab, BackgroundTransparency = 0.12, BorderSizePixel = 0 },
        HealthFill = { BackgroundColor3 = theme.Health, BorderSizePixel = 0 },
        Radius6 = { CornerRadius = UDim.new(0,6) },
        HeavyOutline = { Color = theme.Accent, Thickness = 2 },
        HealthCross = { BackgroundColor3 = theme.Health, BorderSizePixel = 0 },
        Radius2 = { CornerRadius = UDim.new(0,2) },
        SlotGroup = { BackgroundColor3 = theme.Crosshair, BackgroundTransparency = 1, BorderSizePixel = 0 },
        HotbarSlot = { BackgroundColor3 = theme.Tab, BackgroundTransparency = 0.12, BorderSizePixel = 0 },
        AccentOutline = { Color = theme.Accent, Thickness = 1.5 },
        SlotLabel = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Text, TextSize = 15 },
        Keybind = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Accent, TextSize = 14, TextStrokeTransparency = 0.55 },
        Status = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Accent, TextSize = 14, TextStrokeTransparency = 0.1 },
        Cooldown = { BackgroundColor3 = theme.Cooldown, BackgroundTransparency = 0.68, BorderSizePixel = 0 },
        Radius9 = { CornerRadius = UDim.new(0,9) },
        ButtonCorner = { CornerRadius = UDim.new(0,9) },
        BlockedOverlay = { BackgroundColor3 = theme.Background, BackgroundTransparency = 0.38, BorderSizePixel = 0 },
        Group = { BorderSizePixel = 0, BackgroundTransparency = 1 },
        AccentBar = { BackgroundColor3 = theme.Accent, BorderSizePixel = 0 },
        CloseButton = { BackgroundColor3 = theme.Accent, BorderSizePixel = 0 },
        NavigationPanel = { BackgroundColor3 = theme.Background, BorderSizePixel = 0, BackgroundTransparency = 0.08 },
        BronzeOutline = { Color = theme.Outline, Thickness = 1.5 },
        Radius10 = { CornerRadius = UDim.new(0,10) },
        NavigationButton = { BackgroundColor3 = theme.Tab, BackgroundTransparency = 0.12, BorderSizePixel = 0 },
        ToggleLabel = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Accent, TextSize = 14 },
        Shortcut = { BackgroundColor3 = theme.Accent, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Tab, TextSize = theme.ShortcutSize },
        Radius4 = { CornerRadius = UDim.new(0,4) },
        NavigationOutline = { Color = theme.Accent, Transparency = 0.55, Thickness = 1 },
        NavigationLabel = { BackgroundTransparency = 1, FontFace = body, TextSize = 13, TextColor3 = theme.Secondary },
        Window = { BackgroundColor3 = theme.Window, BackgroundTransparency = 0.025, BorderSizePixel = 0 },
        PageTitle = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Accent, TextSize = theme.PageTitleSize },
        CloseLabel = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Window, TextSize = 17 },
        Divider = { BackgroundColor3 = theme.Divider, BorderSizePixel = 0 },
        Radius15 = { CornerRadius = UDim.new(0,15) },
        Page = { BackgroundTransparency = 1 },
        AbilityTitle = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Accent, TextSize = theme.AbilityTitleSize },
        Body = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Text, TextSize = 17 },
        Control = { BackgroundColor3 = theme.Control, BorderSizePixel = 0 },
        ActionLabel = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Accent, TextSize = 17 },
        SectionTitle = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = heading, TextColor3 = theme.Accent, TextSize = theme.SectionTitleSize },
        AbilitySlot = { BackgroundColor3 = theme.Control, BorderSizePixel = 0 },
        Hint = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Accent, TextSize = 16 },
        Credits = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Muted, TextSize = 13 },
        Placeholder = { BackgroundTransparency = 1, FontFace = body, TextSize = 17, TextColor3 = theme.Secondary },
        OptionHeading = { BorderSizePixel = 0, BackgroundTransparency = 1, FontFace = body, TextSize = 15, TextColor3 = theme.Accent },
        OptionButton = { BorderSizePixel = 0, BackgroundTransparency = 0, BackgroundColor3 = theme.Control, FontFace = body, TextSize = 16, TextColor3 = theme.Accent },
        SettingLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, FontFace = body, TextSize = 16, TextColor3 = theme.Text },
        ValueLabel = { BorderSizePixel = 0, BackgroundTransparency = 0, BackgroundColor3 = theme.Action, FontFace = body, TextSize = 16, TextColor3 = theme.Accent },
        PrimaryButton = { BorderSizePixel = 0, BackgroundTransparency = 0, BackgroundColor3 = theme.Action, FontFace = body, TextSize = 15, TextColor3 = theme.Accent },
        SessionHint = { BorderSizePixel = 0, BackgroundTransparency = 1, FontFace = body, TextSize = 14, TextColor3 = theme.Muted },
        Notification = { BackgroundColor3 = theme.Background, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.Text, TextSize = 17, TextStrokeTransparency = 0.3 },
        DragPreview = { BackgroundColor3 = theme.Control, BackgroundTransparency = 0.08, BorderSizePixel = 0, FontFace = body, TextColor3 = theme.SoftAccent, TextSize = 19 },
        IconPixel = { BackgroundColor3 = theme.Text, BorderSizePixel = 0 },
        Crosshair = { BackgroundColor3 = theme.Crosshair, BorderSizePixel = 0 },
        Round = { CornerRadius = UDim.new(1, 0) },
    }

    if theme.customize then theme.customize(components, heading) end
    local sheet = Instance.new("StyleSheet")
    sheet.Name = name
    for component, properties in pairs(components) do
        local rule = Instance.new("StyleRule")
        rule.Name = component
        rule.Selector = ".Amber" .. component
        rule:SetProperties(properties)
        rule.Parent = sheet
    end
    sheet.Parent = script.Parent
    sheets[name] = sheet
    return sheet
end

function styles.theme()
    return themes[current]
end

function styles.select(name)
    assert(themes[name], "Unknown UI theme")
    local sheet = getSheet(name)
    current = name
    for link in pairs(links) do
        if link.Parent then link.StyleSheet = sheet else links[link] = nil end
    end
end

function styles.link(gui)
    local sheet = getSheet(current)
    local link = gui:FindFirstChildOfClass("StyleLink") or Instance.new("StyleLink")
    link.Name = "AmberStyle"
    link.StyleSheet = sheet
    link.Parent = gui
    links[link] = true
    return sheet
end

return styles
