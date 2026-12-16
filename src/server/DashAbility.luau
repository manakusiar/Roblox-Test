local storage = game:GetService("ReplicatedStorage")
local Dash = require(storage.Shared.Dash)
local airborne = {}

-- Keep visual copies isolated even if a Humanoid changes a limb collision flag.
local physics = game:GetService("PhysicsService")
local ghosts = Dash.Afterimages.CollisionGroup
if not physics:IsCollisionGroupRegistered(ghosts) then
    physics:RegisterCollisionGroup(ghosts)
end
for _, group in physics:GetRegisteredCollisionGroups() do
    physics:CollisionGroupSetCollidable(ghosts, group.name, false)
end

game:GetService("RunService").Heartbeat:Connect(function()
    for character, humanoid in pairs(airborne) do
        if not character.Parent or humanoid.Parent ~= character or humanoid.Health <= 0 or Dash.grounded(humanoid) then
            airborne[character] = nil
            character:SetAttribute("AirDashUsed", nil)
        end
    end
end)

local function validate(character, aim)
    local h = character:FindFirstChildOfClass("Humanoid")
    if not h or not Dash.canUse(h) then return false, "Cannot dash" end
    if airborne[character] and not Dash.grounded(h) then return false, "Land to reset" end
    if type(aim) ~= "table" or typeof(aim.direction) ~= "Vector3" or type(aim.locked) ~= "boolean" then
        return false, "Invalid direction"
    end
    local flat = Vector3.new(aim.direction.X, 0, aim.direction.Z)
    if not (flat.Magnitude > 0.99 and flat.Magnitude < 1.01) then
        return false, "Invalid direction"
    end
    return true
end

local function resolve(cast)
    local character = cast.character
    local h = character:FindFirstChildOfClass("Humanoid")
    if not Dash.grounded(h) then
        airborne[character] = h
        character:SetAttribute("AirDashUsed", true)
    end
    local dir = cast.aim.direction
    -- Only broadcast accepted casts. Clients submit input through AbilityRequest.
    storage.DashRequest:FireAllClients(character, Vector3.new(dir.X, 0, dir.Z).Unit, cast.aim.locked)
end

return { validate = validate, resolve = resolve }
