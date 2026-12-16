local masks = require(script.Parent:WaitForChild("NavigationMasks"))

-- Group adjacent pixels into strips like the existing ability artwork.
local function badge(container, name, color, padding)
    local mask = assert(masks[name], "Missing navigation icon: " .. name)
    local size = masks.size
    color = color or Color3.new(1,1,1)
    padding = padding or 5
    for y = 0,size-1 do
        local start
        for x = 0,size do
            local i = (y*size+x)*2+1
            local filled = x < size and tonumber(mask:sub(i,i+1),16) >= 100
            if filled and not start then start = x end
            if start and not filled then
                local strip = Instance.new("Frame")
                strip.BorderSizePixel = 0
                strip.BackgroundColor3 = color
                strip.Position = UDim2.fromOffset(padding+start,padding+y)
                strip.Size = UDim2.fromOffset(x-start,1)
                strip.Parent = container
                start = nil
            end
        end
    end
    return container
end

local function bind(button, name)
    local label = button.Label
    local position, size = label.Position, label.Size
    local shortcut = button:FindFirstChild("ShortcutLabel")
    local shortcutPosition = shortcut and shortcut.Position
    local icon = button.NavigationIcon
    local drawn = false
    return function(theme, active)
        theme.applyTab(button,active)
        if not masks[name] then return end
        if theme.NavigationIcons then
            if not drawn then
                badge(icon, name)
                drawn = true
            end
            icon.Visible = true
            if shortcut and shortcut.Visible and shortcut.Size.X.Offset > 20 then
                icon.Position = UDim2.new(0.5,-16,0,20)
                label.Position = UDim2.fromOffset(0,52)
            else
                label.Position = UDim2.fromOffset(0,45)
            end
            icon.BackgroundColor3 = active and theme.Background or theme.Divider
            label.Size = UDim2.new(1,0,0,26)
            if shortcut then shortcut.Position = UDim2.new(1,-shortcut.Size.X.Offset-2,0,2) end
        else
            if icon then icon.Visible = false end
            label.Position, label.Size = position, size
            if shortcut then shortcut.Position = shortcutPosition end
        end
    end
end

return {bind = bind, badge = badge}
