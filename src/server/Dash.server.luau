local storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Dash = require(storage.Shared.Dash)
local remote = storage.DashRequest
local cooldowns = {}

-- Keep visual copies isolated even if a Humanoid changes a limb collision flag.
local physics = game:GetService("PhysicsService")
local ghosts = Dash.Afterimages.CollisionGroup
if not physics:IsCollisionGroupRegistered(ghosts) then
    physics:RegisterCollisionGroup(ghosts)
end
for _, group in physics:GetRegisteredCollisionGroups() do
    physics:CollisionGroupSetCollidable(ghosts, group.name, false)
end

Players.PlayerRemoving:Connect(function(player)
    cooldowns[player] = nil
end)

game:GetService("RunService").Heartbeat:Connect(function()
    for player, entry in cooldowns do
        if entry.h.Parent ~= player.Character or not player.Character then
            cooldowns[player] = nil
        elseif entry.air and Dash.grounded(entry.h) then
            entry.air = false
        end
    end
end)

remote.OnServerEvent:Connect(function(player, character, direction, locked)
    if not character or character ~= player.Character or typeof(direction) ~= "Vector3"
        or typeof(locked) ~= "boolean" then
        return
    end
    local h = character:FindFirstChildOfClass("Humanoid")
    if not h or not Dash.canUse(h) then
        return
    end
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if not (flat.Magnitude > 0.99 and flat.Magnitude < 1.01) then
        return
    end
    local now = os.clock()
    local entry = cooldowns[player]
    local air = not Dash.grounded(h)
    if entry and entry.h == h and (now < entry.ready or (air and entry.air)) then
        return
    end
    cooldowns[player] = { h = h, ready = now + Dash.Cooldown, air = air }
    remote:FireAllClients(character, flat.Unit, locked)
end)
