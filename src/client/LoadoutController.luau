-- Keep networking independent of the hotbar and future library views.
local player = game:GetService("Players").LocalPlayer
local remote = game:GetService("ReplicatedStorage"):WaitForChild("LoadoutRequest")
local changed = Instance.new("BindableEvent")
local client = { Changed = changed.Event }
local current, state

function client.get()
    if current == player.Character then return state end
end

function client.request(action, slot, value)
    if not client.get() then return end
    remote:FireServer(current, action, state.Revision, slot, value)
end

remote.OnClientEvent:Connect(function(character, snapshot, reason)
    if not character or character ~= player.Character then return end
    if current == character and state and snapshot.Revision < state.Revision then return end
    current, state = character, snapshot
    changed:Fire(snapshot, reason)
end)

local function sync(character)
    while player.Character == character and not client.get() do
        remote:FireServer(character, "Sync")
        task.wait(1)
    end
end
player.CharacterRemoving:Connect(function()
    current, state = nil, nil
    changed:Fire(nil)
end)
player.CharacterAdded:Connect(sync)
if player.Character then task.spawn(sync, player.Character) end
return client
