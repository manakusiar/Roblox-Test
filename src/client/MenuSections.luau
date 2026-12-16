local styles = require(game.ReplicatedStorage.Shared:WaitForChild("AmberStyles"))
local icons = require(script.Parent:WaitForChild("NavigationIcons"))

local sections = {
    Loadout = {"Editor", "Equipped"},
    Inventory = {"All items", "Attributes", "Skill trees", "Contracts"},
    Abilities = {"All", "Equipped", "Available"},
    Options = {"All", "Controls", "Camera", "Effects", "Interface"},
}
local iconNames = {
    ["All items"]="Inventory", Attributes="Equipped", ["Skill trees"]="Abilities", Contracts="Available",
}

return function(window, registry, slots, getState, stopDrag)
    local pages = window.Pages
    local choose
    local inventory = require(script.Parent:WaitForChild("InventoryView"))(pages.Inventory,function(tree)
        choose("Skill trees",tree)
    end)
    local clip = window.Parent.Submenu
    local panel, displayScale = clip.Panel, clip.DisplayScale
    local overlap = 2
    local openPosition = panel.Position
    local drawer = {height = clip.Size.Y.Offset - overlap}
    local list = window.AbilityList
    local templates = window.Parent.Parent.Templates
    local page, selected
    local rows = {}
    local drawn = {}

    local function abilityList(state)
        for _,child in list:GetChildren() do
            if child:GetAttribute("AbilityEntry") then child:Destroy() end
        end
        local equipped, ids = {}, {}
        for _,entry in slots do
            local id = state.Assignments[entry.Slot]
            if id then
                equipped[id] = entry.Label
                if page == "Loadout" then table.insert(ids, id) end
            end
        end
        if page == "Abilities" then
            for id,available in pairs(state.Available) do
                if available and (selected == "All" or (selected == "Equipped") == (equipped[id] ~= nil)) then
                    table.insert(ids,id)
                end
            end
            table.sort(ids,function(a,b) return registry.Get(a).Name < registry.Get(b).Name end)
        end
        local theme = styles.theme()
        local stride = templates.AbilityRow.Size.Y.Offset + 10
        for i,id in ids do
            local ability = registry.Get(id)
            local row = templates.AbilityRow:Clone()
            row:SetAttribute("AbilityEntry",true)
            row.Visible = true
            row.Name = id
            row.Position += UDim2.fromOffset(0,(i-1)*stride)
            row.Parent = list
            local emblem = row.Emblem
            emblem.BackgroundColor3 = equipped[id] and theme.Action or theme.Background
            local template = window.Parent.Parent.AbilityIcons:FindFirstChild(ability.Icon or id)
            if template then
                local icon = template:Clone()
                icon.Size = UDim2.fromScale(1,1)
                icon.Position = UDim2.new()
                icon.Visible = true
                icon.Parent = emblem.Icon
            end
            row.Title.Text = ability.Name
            local stateLabel = row.Status
            stateLabel.Text = equipped[id] and ("Equipped  ·  "..equipped[id]) or "Available"
            stateLabel.BackgroundColor3 = equipped[id] and theme.Action or theme.Background
            stateLabel.TextColor3 = equipped[id] and theme.Accent or theme.Muted
            row.Description.Text = ability.Description or ""
            local stats = string.format("Windup  %gs     /     Cooldown  %gs     /     %s",
                ability.Windup or 0,ability.Cooldown or 0,table.concat(ability.AllowedSlots,"  ·  "))
            row.Stats.Text = stats
        end
        if #ids == 0 then
            local empty = templates.EmptyAbilities:Clone()
            empty:SetAttribute("AbilityEntry",true)
            empty.Visible = true
            empty.Text = selected == "Equipped" and "No abilities equipped." or "No abilities available."
            empty.Parent = list
        end
    end

    function drawer.isEditor()
        return page == "Loadout" and selected == "Editor"
    end

    function drawer.refresh(state)
        if list.Visible and state then abilityList(state) end
    end

    function drawer.position(center, scale, reveal)
        displayScale.Scale = scale
        clip.Position = center + UDim2.fromOffset(0,(window.Size.Y.Offset/2 - overlap) * scale)
        panel.Position = openPosition + UDim2.fromScale(0,reveal - 1)
        clip.Visible = reveal > 0
        clip.Interactable = reveal >= 1 and page ~= nil
    end

    local layouts = {}
    local single = pages.Options.SingleSectionBounds
    for _,name in {"Controls","Camera","Effects","Interface"} do
        local section = pages.Options[name]
        layouts[section] = {Position = section.Position, Size = section.Size}
    end

    function drawer.layout()
        if page ~= "Options" then return end
        for section, grid in layouts do
            section.Visible = selected == "All" or selected == section.Name
            local bounds = selected == section.Name and single or grid
            section.Position, section.Size = bounds.Position, bounds.Size
        end
    end

    function drawer.paint()
        local theme = styles.theme()
        for _,button in rows do
            if button.Visible then
                local active = button.Name == selected
                theme.applyTab(button,active)
                button.NavigationIcon.BackgroundColor3 = active and theme.Background or theme.Divider
            end
        end
    end

    choose = function(name,tree)
        stopDrag()
        selected = name
        list.Visible = page == "Abilities" or (page == "Loadout" and not drawer.isEditor())
        pages[page].Visible = not list.Visible
        if page == "Inventory" then inventory(name,tree) end
        if page == "Options" then drawer.layout() end
        list.CanvasPosition = Vector2.zero
        drawer.refresh(getState())
        drawer.paint()
    end

    function drawer.open(name)
        page = name
        if not name then
            clip.Interactable = false
            return
        end
        local entries = sections[name]
        local group = panel[name]
        local rowWidth = group.ButtonRow.Padding.Offset * (#entries - 1)
        table.clear(rows)
        for group in sections do panel[group].Visible = group == name end
        for _,entry in entries do
            local button = group[entry]
            rowWidth += button.Size.X.Offset
            if not drawn[button] then
                icons.badge(button.NavigationIcon, iconNames[entry] or entry)
                button.Activated:Connect(function() choose(button.Name) end)
                drawn[button] = true
            end
            table.insert(rows,button)
        end
        -- The clip includes the inset on each side of the visible panel.
        clip.Size = UDim2.new(0, rowWidth - panel.Size.X.Offset, clip.Size.Y.Scale, clip.Size.Y.Offset)
        choose(entries[1])
    end
    return drawer
end
