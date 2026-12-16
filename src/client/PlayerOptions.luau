-- Client preferences live for the lifetime of PlayerScripts, across respawns.
local styles = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AmberStyles"))
local defaults = {
    Theme = styles.names[1],
    Focus = "Toggle", Shoulder = "Right", Reticle = true,
    AutoSprint = false, DoubleTapSprint = true,
    FieldOfView = 70, SprintZoom = true, DashZoom = true, LandingMotion = true,
    DashVolume = 100, DashTrails = true, Afterimages = true, Shadows = game.Lighting.GlobalShadows,
    HotbarScale = 100, HealthText = true, KeyLabels = true, MenuMotion = true,
}
local choices = {
    Theme = styles.names,
    Focus = {"Toggle", "Hold"}, Shoulder = {"Right", "Left"},
    FieldOfView = {60, 65, 70, 75, 80, 85, 90},
    DashVolume = {0, 25, 50, 75, 100}, HotbarScale = {75, 85, 100, 110, 125},
}
local settings = table.clone(defaults)
local changed = Instance.new("BindableEvent")
settings.Changed = changed.Event

local function change(key, value)
    if key == "Theme" then styles.select(value) end
    settings[key] = value
    changed:Fire(key)
end

function settings.cycle(key)
    local values = choices[key]
    if values then
        change(key, values[table.find(values, settings[key]) % #values + 1])
    else
        change(key, not settings[key])
    end
end

function settings.bind(page)
    for key in pairs(defaults) do
        local button = page:FindFirstChild(key.."Button", true)
        local function render()
            local value = settings[key]
            if key == "Theme" then
                button.Text = "Theme: " .. value
                return
            end
            local label = tostring(value)
            if type(value) == "boolean" then
                label = value and "On" or "Off"
            elseif key == "DashVolume" or key == "HotbarScale" then
                label ..= "%"
            end
            button.ValueLabel.Text = label
            button.ValueLabel.TextColor3 = (value == false or value == 0)
                and styles.theme().Muted or styles.theme().Accent
        end
        button.Activated:Connect(function() settings.cycle(key) end)
        settings.Changed:Connect(function(name)
            if name == key or name == "Theme" then render() end
        end)
        render()
    end
    page.RestoreDefaultsButton.Activated:Connect(function()
        for key,value in pairs(defaults) do
            if settings[key] ~= value then
                change(key, value)
            end
        end
    end)
    settings.Changed:Connect(function(key)
        if key == "Shadows" then game.Lighting.GlobalShadows = settings.Shadows end
    end)
end

return settings
