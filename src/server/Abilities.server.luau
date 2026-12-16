local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local service = require(script.Parent.AbilityService)
local progression = require(script.Parent.ProgressionService)
local remote = Instance.new("RemoteEvent")
remote.Name = "AbilityRequest"
local lastRequest = {}
local edits = Instance.new("RemoteEvent")
edits.Name = "LoadoutRequest"
local sessions = {}

local function publish(player, controller, reason)
    edits:FireClient(player, controller.character, controller:Snapshot(), reason)
end

edits.OnServerEvent:Connect(function(player, character, action, revision, slot, value)
    local session = sessions[player]
    if not session or not character or player.Character ~= character then return end
    local controller = service.Get(character)
    if not controller then return end
    local now = os.clock()
    -- Allow short bursts of clicks, including an edit just after initial sync.
    session.tokens = math.min(5, session.tokens + (now - session.updated) * 8)
    session.updated = now
    if session.tokens < 1 then return end
    session.tokens -= 1
    if action == "Sync" then
        publish(player, controller)
        return
    end
    if type(action) ~= "string" or #action > 16 or type(revision) ~= "number"
        or (slot ~= nil and (type(slot) ~= "string" or #slot > 64))
        or (value ~= nil and (type(value) ~= "string" or #value > 128)) then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    local ok, reason = controller:ChangeLoadout(action, slot, value, revision)
    if not ok then publish(player, controller, reason) end
end)
edits.Parent = storage

local function bind(player)
    if sessions[player] then return end
    local session = { tokens = 5, updated = os.clock() }
    sessions[player] = session
    local data = progression.load(player)
    if not data or sessions[player] ~= session then return end
    local function spawnCharacter(character)
        local humanoid = character:WaitForChild("Humanoid", 10)
        if humanoid and humanoid.Health > 0 and player.Character == character then
            if sessions[player] ~= session then return end
            local controller = service.Create(character, nil, data.loadout)
            progression.bind(player,controller)
            for slot,id in pairs(controller.slots) do
                if not controller.grants[id] then controller.slots[slot] = nil end
            end
            controller.onChanged = function(current)
                if sessions[player] ~= session or player.Character ~= character then return end
                data.loadout = table.clone(current.slots)
                publish(player, current)
            end
            controller.onChanged(controller)
        end
    end
    player.CharacterAdded:Connect(spawnCharacter)
    player.CharacterRemoving:Connect(service.Remove)
    if player.Character then task.spawn(spawnCharacter, player.Character) end
end

Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(function(player)
    sessions[player] = nil
    lastRequest[player] = nil
    if player.Character then service.Remove(player.Character) end
end)
for _, player in Players:GetPlayers() do task.spawn(bind,player) end

remote.OnServerEvent:Connect(function(player, character, slot, action, aim, expectedId)
    if not character or player.Character ~= character or type(slot) ~= "string" then return end
    local controller = service.Get(character)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not controller or not humanoid or humanoid.Health <= 0 or not controller.slots[slot] then return end
    if controller.slots[slot] ~= expectedId then return end
    if action == "Cancel" or (action == "Press" and controller.cast and controller.cast.slot == slot
        and not controller.cast.definition.Combo) then
        if controller.cast then controller:Cancel(slot) end
        return
    end
    if action ~= "Press" then return end
    local now = os.clock()
    if now - (lastRequest[player] or -1) < 0.05 then return end
    lastRequest[player] = now
    local ok, reason = controller:Activate(slot, aim)
    if ok then progression.cast(player,expectedId) end
    if not ok then remote:FireClient(player, slot, reason) end
end)
remote.Parent = storage
