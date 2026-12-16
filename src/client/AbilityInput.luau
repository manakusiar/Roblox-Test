local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local storage = game:GetService("ReplicatedStorage")
local abilities = storage:WaitForChild("Shared"):WaitForChild("Abilities")
local registry = require(abilities)
local config = require(abilities:WaitForChild("Loadout"))
local client = require(script.Parent:WaitForChild("LoadoutController"))
local dash = require(script.Parent:WaitForChild("DashController"))
local remote = storage:WaitForChild("AbilityRequest")
local held = {}
local options = require(script.Parent:WaitForChild("PlayerOptions"))
local hud

local function release(key)
    local cast = held[key]
    held[key] = nil
    if cast and player.Character == cast.character then
        remote:FireServer(cast.character, cast.slot, "Cancel", nil, cast.id)
    end
end

local function press(entry, key)
    local character, state = player.Character, client.get()
    if not character or not state then return end
    local id = state.Assignments[entry.Slot]
    if not id then return end
    local aim
    if id == "dash" then
        aim = dash.getAim(character)
        if not aim then return end
    end
    if options.Focus == "Hold" and registry.Get(id).SpellType == "Concentration" then
        held[key] = {character = character, slot = entry.Slot, id = id}
    end
    remote:FireServer(character, entry.Slot, "Press", aim, id)
end

local shortcuts = {Loadout = Enum.KeyCode.Tab, Inventory = Enum.KeyCode.I, Abilities = Enum.KeyCode.B}
hud = require(script.Parent:WaitForChild("AbilityHUD"))(press, shortcuts)
local actions = game:GetService("ContextActionService")
local guiService = game:GetService("GuiService")
-- CoreGui consumes Tab before experience actions can receive it.
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
for page, keyCode in pairs(shortcuts) do
    actions:BindActionAtPriority("Menu" .. page, function(_, state)
        if input:GetFocusedTextBox() or guiService.MenuIsOpen then
            return Enum.ContextActionResult.Pass
        end
        if state == Enum.UserInputState.Begin then hud.toggle(page) end
        return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, keyCode)
end
remote.OnClientEvent:Connect(function(_, reason) hud.notify(reason) end)
input.InputBegan:Connect(function(key, processed)
    if processed or input:GetFocusedTextBox() then return end
    if key.UserInputType == Enum.UserInputType.MouseButton1 then
        if hud.open or (player.Character and player.Character:FindFirstChildOfClass("Tool")) then return end
    end
    for _, entry in ipairs(config.Slots) do
        if entry.Enabled == false then continue end
        if key.KeyCode.Name ~= entry.Key and key.UserInputType.Name ~= entry.Key then continue end
        if hud.open then hud.selectSlot(entry) else press(entry, key) end
        return
    end
end)
input.InputEnded:Connect(release)
input.WindowFocusReleased:Connect(function()
    for key in pairs(held) do release(key) end
end)
player.CharacterRemoving:Connect(function() table.clear(held) end)
return true
