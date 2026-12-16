local shared = game:GetService("ReplicatedStorage").Shared
local registry = require(shared.Abilities)
local stats = require(shared.StatModifiers)
local loadout = require(shared.Abilities.Loadout)
local rules = require(shared.Abilities.LoadoutRules)
local Controller = require(script.Parent.AbilityController)
local behaviors = require(script.Parent.AbilityBehaviors)
local controllers = {}
local service = {}

local function now()
    return workspace:GetServerTimeNow()
end

function service.Get(character)
    return controllers[character]
end

function service.Remove(character)
    local controller = controllers[character]
    if controller then
        controllers[character] = nil
        controller:Destroy()
    end
end

function service.Create(character, assignments, saved, config)
    if controllers[character] then return controllers[character] end
    config = config or loadout
    local controller = Controller.new(character, registry, behaviors, now, stats, config, rules)
    if assignments then
        -- Explicit NPC spawn entries grant and equip their own abilities.
        for _, entry in ipairs(assignments) do
            controller:Grant(entry.Id, entry.Source or "Learned")
            controller.slots = assert(rules.plan(controller, "Equip", entry.Slot, entry.Id))
        end
    else
        for _, id in ipairs(config.Learned) do
            assert(behaviors[id], "Missing ability behavior: " .. id)
            controller:Grant(id, "Learned")
        end
        controller.slots = if saved then rules.restore(controller, saved) else assert(rules.plan(controller, "Reset"))
    end
    controllers[character] = controller
    return controller
end

game:GetService("RunService").Heartbeat:Connect(function()
    for character, controller in pairs(controllers) do
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not character.Parent or not humanoid or humanoid.Health <= 0 then
            service.Remove(character)
        else
            controller:Step()
        end
    end
end)

return service
