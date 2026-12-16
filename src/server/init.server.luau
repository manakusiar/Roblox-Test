local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local movement = require(storage.Shared.Config.Movement)

-- Clients request a state only. The server chooses the speed and ramp.
local requests = {}
local Landing = require(storage.Shared.Landing)
local landings = {}
storage.SprintRequest.OnServerEvent:Connect(function(player, character, held)
    if typeof(held) ~= "boolean" or not character or character ~= player.Character then
        return
    end
    requests[player] = held and character or nil
end)

Players.PlayerRemoving:Connect(function(player)
    landings[player] = nil
    requests[player] = nil
end)

if RunService:IsStudio() then
    local MovementStats = require(script.MovementStats)
    local options = require(storage.Shared.SpeedExamples)
    local toggle = Instance.new("RemoteEvent")
    toggle.Name = "ToggleSpeedExample"
    toggle.OnServerEvent:Connect(function(player, index)
        local character = player.Character
        local option = typeof(index) == "number" and options[index]
        if not character or not option then
            return
        end
        local key = "SpeedExample" .. string.format("%d", index)
        local enabled = not character:GetAttribute(key)
        MovementStats.set(character, key, enabled and option or nil)
        character:SetAttribute(key, enabled)
    end)
    toggle.Parent = storage
end

RunService.Heartbeat:Connect(function(dt)
    for _, player in Players:GetPlayers() do
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            landings[player] = nil
            requests[player] = nil
            continue
        end

        -- Keep the takeoff speed cap until ground control resumes.
        local state = humanoid:GetState()
        local tracker = landings[player]
        if not tracker or tracker.humanoid ~= humanoid then
            tracker = { humanoid = humanoid }
            landings[player] = tracker
        end
        local root = humanoid.RootPart
        if not root then
            continue
        end
        local impact, progress = Landing.step(tracker, humanoid, root, os.clock())
        if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
            continue
        end

        local sprint = requests[player] == character
            and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
            and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 0.5
        local speed = humanoid.WalkSpeed
        local walk = character:GetAttribute("WalkTarget") or movement.WalkSpeed
        local run = character:GetAttribute("SprintTarget") or movement.SprintSpeed
        local range = run - walk
        local target = sprint and run or walk
        if impact and impact.speed < 1 then
            target *= Landing.speedFactor(impact, progress)
            -- Enforce the limit on contact, then let the ramp follow recovery.
            if speed > target then
                humanoid.WalkSpeed = target
                speed = target
            end
        end
        if impact and progress == 0 and RunService:IsStudio() then
            print(string.format("[Landing/server] %s %s speed %.1f, recovery %.2fs",
                player.Name, impact.name, speed, impact.duration))
        end
        if speed ~= target then
            local duration = sprint and movement.AccelerationTime or movement.DecelerationTime
            local step = range * dt / duration
            humanoid.WalkSpeed = speed + math.clamp(target - speed, -step, step)
        end
    end
end)
