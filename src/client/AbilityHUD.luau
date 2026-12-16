local player = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local abilities = game.ReplicatedStorage.Shared.Abilities
local registry = require(abilities)
local config = require(abilities.Loadout)
local rules = require(abilities.LoadoutRules)
local client = require(script.Parent.LoadoutController)
local choices = require(script.Parent.LoadoutActions)
local lock = require(script.Parent.ShiftLock)
local options = require(script.Parent:WaitForChild("PlayerOptions"))
local slots = {}
for _, entry in ipairs(config.Slots) do
    if entry.Enabled ~= false then table.insert(slots, entry) end
end

local styles = require(game.ReplicatedStorage.Shared:WaitForChild("AmberStyles"))
local navigationIcon = require(script.Parent:WaitForChild("NavigationIcons"))

-- InputObject.Position already uses the inset-adjusted GUI coordinates.
local function pointer(key)
    return Vector2.new(key.Position.X,key.Position.Y)
end

local function inside(obj,p)
    local d = p - obj.AbsolutePosition
    return d.X >= 0 and d.Y >= 0 and d.X < obj.AbsoluteSize.X and d.Y < obj.AbsoluteSize.Y
end

return function(press, shortcuts)
    local hud = {open=false}
    local gui = player:WaitForChild("PlayerGui"):WaitForChild("AbilityHUD")
    styles.link(gui)
    local theme = styles.theme()
    local bar = gui:WaitForChild("Hotbar")
    local health = bar.HealthBar.HealthLabel
    local fill = bar.HealthBar.HealthTrack.HealthFill
    local staminaFill = bar.Stamina.Fill
    local veil = gui:WaitForChild("MenuBackdrop")
    local window = veil.MenuWindow
    local pages = window.Pages
    local panel = pages.Loadout
    local preview = panel.AbilityPreview
    local library, row = panel.AbilityLibrary, panel.EquippedSlots
    local title, details, hint = preview.AbilityTitle, preview.DescriptionLabel, panel.HintLabel
    local clear, toast, ghost = preview.UnequipButton, gui.NotificationLabel, gui.AbilityDragPreview
    veil.Visible = false
    ghost.Visible = false

    local function icon(parent,id)
        local definition = id and registry.Get(id)
        id = definition and definition.Icon or id
        local holder = parent.AbilityIcon
        local current = holder:FindFirstChild("Artwork")
        if current and current:GetAttribute("Ability") == id then return end
        if current then current:Destroy() end
        local template = id and gui.AbilityIcons:FindFirstChild(id)
        if template then
            local art = template:Clone()
            art.Name = "Artwork"
            art:SetAttribute("Ability",id)
            art.Visible = true
            art.Parent = holder
        end
    end

    local menu = gui:WaitForChild("SideMenu")
    menu.ZIndex = veil.ZIndex + 1
    local menuScale = menu.MenuScale
    local arrow, tabs = menu.ToggleButton, menu.TabPanel
    local tweenService = game:GetService("TweenService")
    local slideInfo = TweenInfo.new(0.24, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local menuExpanded = false
    local slide, turn
    local function expandMenu(expanded, animate)
        menuExpanded = expanded
        if slide then
            slide:Cancel()
            turn:Cancel()
        end
        local position = expanded and UDim2.fromOffset(0,0) or UDim2.new(1,24,0,0)
        local handle = UDim2.new(expanded and 0 or 1, -arrow.Size.X.Offset - (expanded and 10 or 0),
            0.5, -arrow.Size.Y.Offset / 2)
        local rotation = expanded and 180 or 0
        if not animate or not options.MenuMotion then
            tabs.Visible = expanded
            tabs.Position = position
            arrow.Position = handle
            arrow.Rotation = rotation
            return
        end
        tabs.Visible = true
        slide = tweenService:Create(tabs, slideInfo, {Position = position})
        turn = tweenService:Create(arrow, slideInfo, {Position = handle, Rotation = rotation})
        slide.Completed:Once(function(status)
            if status == Enum.PlaybackState.Completed and not menuExpanded then
                tabs.Visible = false
            end
        end)
        slide:Play()
        turn:Play()
    end
    expandMenu(false)
    if input.TouchEnabled then
        bar.AnchorPoint = Vector2.new(0.5,1)
        bar.Position = UDim2.new(0.5,0,1,-12)
    end
    local activePage
    local buttons = {}
    for _,page in pages:GetChildren() do
        if page:IsA("Frame") then
            local name = page.Name
            local button = tabs:WaitForChild(name.."Button")
            local badge = button:FindFirstChild("ShortcutLabel")
            if badge then
                badge.Visible = shortcuts[name] ~= nil and not input.TouchEnabled
                if badge.Visible then
                    badge.Text = string.upper(shortcuts[name].Name)
                else
                    button.Label.Size = UDim2.fromScale(1,1)
                end
            end
            buttons[name] = navigationIcon.bind(button, name)
            button.Activated:Connect(function() hud.toggle(name) end)
        end
    end
    window.CloseButton.Activated:Connect(function() hud.toggle(activePage) end)
    panel.ResetButton.Activated:Connect(function() client.request("Reset") end)
    clear.Activated:Connect(function() hud.clear() end)
    options.bind(pages.Options)
    panel.FocusModeButton.Activated:Connect(function() options.cycle("Focus") end)
    local expires = 0
    function hud.notify(reason)
        if activePage == "Loadout" then hint.Text = reason or "" else
            toast.Text = reason or ""
            expires = os.clock()+1.6
        end
    end

    local barScale, panelScale = bar.DisplayScale, window.DisplayScale
    local baseWidth, baseHeight = window.Size.X.Offset, window.Size.Y.Offset
    local preferredWidth, preferredHeight = 880, 610
    -- Store the authored dimensions once so repeated resizes never accumulate offsets.
    local stretches = {}
    local function stretch(obj, move, grow)
        local position, size = obj.Position, obj.Size
        table.insert(stretches, function(extra)
            obj.Position = position + UDim2.fromOffset(0, math.round(extra * move))
            obj.Size = size + UDim2.fromOffset(0, math.round(extra * grow))
        end)
    end
    stretch(window, 0, 1)
    stretch(library, 0, 1)
    for _,obj in {panel.FooterDivider, hint, row, panel.IconCredits, pages.Options.SessionHint} do
        stretch(obj, 1, 0)
    end
    -- Distribute extra width independently of the vertical stretches.
    local widths = {}
    local function widen(obj, move, grow)
        local x, w = obj.Position.X, obj.Size.X
        table.insert(widths,function(extra)
            local p, s = obj.Position.Y, obj.Size.Y
            obj.Position = UDim2.new(x.Scale,x.Offset+math.round(extra*move),p.Scale,p.Offset)
            obj.Size = UDim2.new(w.Scale,w.Offset+math.round(extra*grow),s.Scale,s.Offset)
        end)
    end
    for _,obj in {window,window.HeaderDivider,pages.Options.SessionHint} do
        widen(obj,0,1)
    end
    widen(window.CloseButton,1,0)
    for _,obj in {panel.ResetButton,panel.FocusModeButton,pages.Options.ThemeButton,pages.Options.RestoreDefaultsButton} do
        widen(obj,1,0)
    end
    local progress = Instance.new("NumberValue")
    local stopDrag
    local sections = require(script.Parent:WaitForChild("MenuSections"))(window, registry, slots, client.get,
        function() stopDrag() end)
    local transition, restingPosition
    local function positionWindow()
        -- One reversible timeline keeps the drawer attached even during rapid toggles.
        local t = progress.Value
        local remaining = (1 - t)^4
        local distance = gui.AbsoluteSize.Y * 0.5 + window.AbsoluteSize.Y * 0.6 + 64
        window.Position = restingPosition - UDim2.fromOffset(0, remaining * distance)
        -- Finish the tilt before revealing the clipped, unrotated drawer.
        local start = 0.25
        window.Rotation = -6 * math.max(0, 1 - t/start)^2
        local slide = math.clamp((t-start)/(1-start), 0, 1)
        sections.position(window.Position, panelScale.Scale, slide*slide*(3-2*slide))
    end
    progress.Changed:Connect(positionWindow)
    local width = math.max(1,bar.Size.X.Offset)
    local function resize()
        local size = gui.AbsoluteSize
        menuScale.Scale = math.clamp((size.Y - 24) / menu.Size.Y.Offset, 0.1, 1)
        local available = input.TouchEnabled and size.X * 0.58 or size.X - 44
        barScale.Scale = math.clamp(math.min(available/width,size.Y/390),0.1,options.HotbarScale/100)
        local left, top = 12, 12
        local sideWidth = arrow.Size.X.Offset + (menuExpanded and menu.Size.X.Offset + 10 or 0)
        local rightEdge = size.X + menu.Position.X.Offset - sideWidth * menuScale.Scale - 4
        local topInset,bottomInset = game:GetService("GuiService"):GetGuiInset()
        local centerX = (size.X + bottomInset.X - topInset.X)/2
        local leftRoom = centerX-left
        local rightRoom = rightEdge-centerX
        local hotbarTop = size.Y*bar.Position.Y.Scale + bar.Position.Y.Offset
            - bar.AnchorPoint.Y*bar.Size.Y.Offset*barScale.Scale
        local bottom = hotbarTop-12
        local heightRoom = math.max(1,bottom-top)
        local sideRoom = math.min(leftRoom,rightRoom)
        local scale = math.clamp(math.min(2*sideRoom/baseWidth,
            heightRoom/(baseHeight+sections.height)),0.01,1)
        local widthRoom = 2*sideRoom/scale
        local extraWidth = math.clamp(math.floor(widthRoom)-baseWidth,
            0, math.max(0, preferredWidth-baseWidth))
        local extra = math.clamp(math.floor(heightRoom/scale-sections.height)-baseHeight,
            0, math.max(0, preferredHeight-baseHeight))
        for _,apply in stretches do apply(extra) end
        for _,apply in widths do apply(extraWidth) end
        local centerY = (top+bottom-sections.height*scale)/2
        restingPosition = UDim2.fromOffset(centerX,centerY)
        sections.layout()
        panelScale.Scale = scale
        positionWindow()
        toast.Position = UDim2.new(0.5,0,1,-30-bar.Size.Y.Offset*barScale.Scale)
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    arrow.Activated:Connect(function()
        expandMenu(not menuExpanded, true)
        resize()
    end)
    resize()

    local cards, targets, tiles = {}, {}, {}
    local actions, selected, source, drag
    local function describe(id)
        local d = id and registry.Get(id)
        icon(preview,id)
        title.Text = d and string.upper(d.Name) or "SELECT AN ABILITY"
        details.Text = d and string.format("%s\n\n%s\nWindup %gs   /   Cooldown %gs%s",
            d.Description or "",table.concat(d.AllowedSlots,"  /  "),d.Windup or 0,d.Cooldown or 0,
            d.Duration and ("\nDuration "..d.Duration.."s") or "")
            or "Select an ability to see its details and compatible slots."
    end

    local function selectAbility(id,entry)
        selected, source = id, entry
        describe(id)
        clear.Visible = id ~= nil and (entry or actions.source(id)) ~= nil
        local valid = false
        for slot,obj in pairs(targets) do
            local ok = actions.drop(id,source,slot)
            obj.Outline.Color = ok and theme.Accent or (slot == source and theme.Text or theme.Outline)
            if ok then valid = true end
        end
        for ability,obj in pairs(tiles) do
            obj.BackgroundColor3 = ability == id and theme.Action or theme.Control
            obj.Outline.Color = ability == id and theme.Accent or theme.Outline
        end
        hint.Text = not id and "Choose an ability or drag it to a slot."
            or valid and "Select an amber slot to equip, move or swap."
            or "No valid destination. Clear an occupied compatible slot first."
    end

    function hud.clear()
        local entry = source or (selected and actions.source(selected))
        if entry then client.request("Unequip",entry.Slot) end
    end

    function hud.selectSlot(entry)
        if not sections.isEditor() then return end
        local state = client.get()
        if not state or not actions then return end
        local action = actions.drop(selected,source,entry)
        if action then client.request(table.unpack(action)) else
            selectAbility(state.Assignments[entry.Slot],entry)
            if not selected then hint.Text = "Empty "..entry.Type.." slot. Choose an ability above." end
        end
    end

    local function highlightDrop(d,target)
        if d.target == target then return end
        if d.target then d.target.Outline:ResetPropertyToDefault("Thickness") end
        d.target = target
        if target then
            target.Outline.Thickness = theme.DragOutlineThickness
        end
    end

    stopDrag = function()
        if drag and ghost.Visible then
            drag.obj.Visible = true
            highlightDrop(drag,nil)
            for obj in pairs(drag.backgrounds) do
                obj:ResetPropertyToDefault("BackgroundColor3")
            end
        end
        drag = nil
        library.ScrollingEnabled = true
        row.ScrollingEnabled = true
        ghost.Visible = false
    end

    local function bindTile(obj,id,entry)
        obj.MouseEnter:Connect(function()
            if not drag and not selected and id then describe(id) end
        end)
        obj.InputBegan:Connect(function(key)
            if drag then return end
            if key.UserInputType == Enum.UserInputType.MouseButton2 then
                selectAbility(id or client.get().Assignments[entry.Slot],entry)
                return
            end
            local touch = key.UserInputType == Enum.UserInputType.Touch
            if not touch and key.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            drag = {key=key, start=pointer(key), time=os.clock(), touch=touch,
                id=id or client.get().Assignments[entry.Slot], entry=entry, obj=obj}
        end)
    end

    input.InputChanged:Connect(function(key)
        local d = drag
        if not d or (d.touch and key ~= d.key) or
            (not d.touch and key.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
        local p = pointer(key)
        if not ghost.Visible then
            if (p-d.start).Magnitude < (d.touch and 10 or 4) then return end
            if not d.id or (d.touch and os.clock()-d.time < 0.16) then stopDrag() return end
            selectAbility(d.id,d.entry)
            d.backgrounds = {}
            for entry,obj in pairs(targets) do
                if actions.drop(d.id,d.entry,entry) then
                    d.backgrounds[obj] = true
                    obj.BackgroundColor3 = obj:GetStyled("BackgroundColor3"):Lerp(theme.Accent,theme.DragTint)
                end
            end
            ghost.Label.Text = registry.Get(d.id).Name
            icon(ghost,d.id)
            ghost.DisplayScale.Scale = panelScale.Scale
            d.obj.Visible = false
            ghost.Visible = true
            library.ScrollingEnabled = false
            row.ScrollingEnabled = false
        end
        -- Keep the card centered on the pointer, or above a finger on touch.
        ghost.Position = UDim2.fromOffset(p.X,p.Y-(d.touch and 54 or 0))
        local target
        if inside(row,p) then
            for entry,obj in pairs(targets) do
                if inside(obj,p) and actions.drop(d.id,d.entry,entry) then
                    target = obj
                    break
                end
            end
        end
        highlightDrop(d,target)
    end)
    input.InputEnded:Connect(function(key)
        local d = drag
        if not d or d.key ~= key then return end
        local p, moved = pointer(key), ghost.Visible
        stopDrag()
        if key.UserInputState == Enum.UserInputState.Cancel then return end
        if not moved then
            if not inside(d.obj,p) then return end
            if d.entry then hud.selectSlot(d.entry) else selectAbility(d.id,nil) end
        elseif inside(library,p) and d.entry then
            hud.clear()
        elseif inside(row,p) then
            for entry,obj in pairs(targets) do
                if inside(obj,p) then
                    local action = actions.drop(d.id,d.entry,entry)
                    if action then client.request(table.unpack(action)) else hint.Text = "Incompatible destination" end
                    return
                end
            end
        end
    end)
    input.WindowFocusReleased:Connect(stopDrag)
    input.InputBegan:Connect(function(key)
        if key.KeyCode == Enum.KeyCode.Escape then stopDrag() end
    end)

    for _,entry in ipairs(slots) do
        -- Slot buttons can be grouped inside layout frames in Studio.
        local card = bar.AbilitySlots:FindFirstChild(entry.Slot, true)
        card.KeyLabel.Text = entry.Label
        cards[entry] = card
        card.InputBegan:Connect(function(key)
            if not hud.open and (key.UserInputType == Enum.UserInputType.MouseButton1
                or key.UserInputType == Enum.UserInputType.Touch) then press(entry,key) end
        end)
        local target = row:FindFirstChild(entry.Slot, true)
        target.Binding.Text = entry.Label.."  /  "..entry.Type
        targets[entry] = target
        bindTile(target,nil,entry)
    end
    local function updatePreferences()
        panel.FocusModeButton.Label.Text = "Focus: "..options.Focus
        health.Visible = options.HealthText
        for _,card in pairs(cards) do card.KeyLabel.Visible = options.KeyLabels end
        resize()
    end
    options.Changed:Connect(updatePreferences)
    updatePreferences()
    -- New registry abilities reuse the editable library card template.
    for _,definition in registry.GetAll() do
        if definition.Kind == "Active" and not library:FindFirstChild(definition.Id) then
            local tile = library.punch:Clone()
            tile.Name = definition.Id
            tile.Parent = library
        end
    end
    for _,tile in library:GetChildren() do
        if tile:IsA("TextButton") then
            tiles[tile.Name] = tile
            bindTile(tile,tile.Name,nil)
        end
    end


    local function refreshLibrary()
        for _,tile in pairs(tiles) do tile.Visible = false end
        local first
        local count = 0
        -- Pack the Studio cards in display-name order, keeping positions stable during a drag.
        local columns, padding, gap = 2, 4, 8
        local height = 0
        for _,id in ipairs(actions.ids) do
            local tile = tiles[id]
            if tile and not actions.source(id) then
                first = first or id
                local size = tile.Size
                local column = count % columns
                local y = padding + math.floor(count / columns) * (size.Y.Offset + gap)
                tile.Position = UDim2.new(column/columns,padding-column*4,0,y)
                tile.Size = UDim2.new(1/columns,-12,0,size.Y.Offset)
                tile.Label.Text = registry.Get(id).Name
                icon(tile,id)
                tile.Visible = true
                height = y + size.Y.Offset + padding
                count += 1
            end
        end
        library.CanvasSize = UDim2.fromOffset(0,height)
        panel.LibraryTitle.Text = "ABILITY LIBRARY   /   "..count
        return first
    end

    local function refresh(state,reason)
        stopDrag()
        if not state then
            if hud.open then hud.toggle(activePage) end
            bar.Visible = false
            expandMenu(false)
            menu.Visible = false
            return
        end
        bar.Visible = true
        menu.Visible = true
        for entry,card in pairs(cards) do
            local id = state.Assignments[entry.Slot]
            local name = id and registry.Get(id).Name or "Empty"
            icon(card,id)
            card.Label.Text = name
            card.Label.TextColor3 = state.Blocked[id] and theme.Muted or theme.Text
            local target = targets[entry]
            icon(target,id)
            target.Label.Text = name
            target.Label.TextColor3 = id and theme.Text or theme.Muted
        end
        sections.refresh(state)
        if activePage ~= "Loadout" then return end
        actions = choices(state,registry,rules,config,slots)
        local first = refreshLibrary()
        selectAbility(nil,nil)
        if first then describe(first) end
        if reason then hud.notify(reason) end
    end

    local function showPage(name)
        stopDrag()
        local wasOpen = hud.open
        activePage = name
        hud.open = name ~= nil
        for id,renderTab in pairs(buttons) do
            local active = id == name
            -- Keep the outgoing page intact until the window leaves the screen.
            if name or not wasOpen then pages[id].Visible = active end
            renderTab(theme, active)
        end
        sections.open(name)
        if name then
            window.PageTitle.Text = string.upper(name)
        end
        if wasOpen ~= hud.open then
            if transition then transition:Cancel() end
            if menuExpanded ~= hud.open then expandMenu(hud.open, true) end
            if hud.open then
                resize()
                veil.Visible = true
                lock.suspend(true)
            end
            window.Interactable = false
            local duration = hud.open and 0.32 or 0.24
            local info = TweenInfo.new(options.MenuMotion and duration or 0, Enum.EasingStyle.Linear)
            local tween = tweenService:Create(progress, info, {Value = hud.open and 1 or 0})
            transition = tween
            tween.Completed:Once(function(status)
                if transition ~= tween or status ~= Enum.PlaybackState.Completed then return end
                transition = nil
                window.Interactable = true
                positionWindow()
                if not hud.open then
                    veil.Visible = false
                    for id in pairs(buttons) do pages[id].Visible = false end
                    lock.suspend(false)
                end
            end)
            tween:Play()
        end
        if name == "Loadout" then refresh(client.get()) end
    end

    function hud.toggle(name)
        name = name or "Loadout"
        if activePage == name then
            showPage(nil)
        elseif client.get() then
            showPage(name)
        end
    end

    options.Changed:Connect(function(key)
        if key ~= "Theme" then return end
        theme = styles.theme()
        sections.paint()
        for id,renderTab in pairs(buttons) do renderTab(theme, id == activePage) end
        refresh(client.get())
    end)
    client.Changed:Connect(refresh)
    showPage(nil)
    refresh(client.get())
    task.spawn(function()
        while gui.Parent do
            local character, state = player.Character, client.get()
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            toast.Visible = not hud.open and os.clock() < expires
            if state and humanoid then
                local now = workspace:GetServerTimeNow()
                fill.Size = UDim2.fromScale(math.clamp(humanoid.Health/math.max(1,humanoid.MaxHealth),0,1),1)
                local maximum = character:GetAttribute("MaxStamina") or 1
                staminaFill.Size = UDim2.fromScale((character:GetAttribute("Stamina") or maximum)/maximum,1)
                health.Text = string.format("HP  %d / %d",math.ceil(humanoid.Health),humanoid.MaxHealth)
                for entry,card in pairs(cards) do
                    local id = state.Assignments[entry.Slot]
                    local status = ""
                    local fraction = 0
                    if id then
                        local cd = (character:GetAttribute("Cooldown_"..id) or 0)-now
                        local effect = (character:GetAttribute("Effect_"..id) or 0)-now
                        if state.Blocked[id] then status = state.Blocked[id]
                        elseif character:GetAttribute("Stunned") then status = "Stunned"
                        elseif character:GetAttribute("Casting") == id then
                            status = string.format("%s %.1f",character:GetAttribute("CastStage") or "Casting",
                                math.max(0,(character:GetAttribute("CastUntil") or now)-now))
                        elseif cd > 0 then
                            status = string.format("%.1fs",cd)
                            fraction = math.clamp(cd / math.max(0.01,registry.Get(id).Cooldown or 1),0,1)
                        elseif effect > 0 then status = string.format("Active %.1fs",effect)
                        end
                    end
                    card.StatusLabel.Text = status
                    card.CooldownOverlay.Visible = fraction > 0
                    card.CooldownOverlay.Size = UDim2.fromScale(1,fraction)
                    card.BlockedOverlay.Visible = state.Blocked[id] ~= nil
                end
            end
            task.wait(0.05)
        end
    end)
    return hud
end
