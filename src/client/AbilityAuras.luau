local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local assets = shared:WaitForChild("AbilityAuras")
local presets = require(assets:WaitForChild("Presets"))

-- Compile each preset once. Multiple abilities can request the same visible aura.
local function compile(name)
    local parts = {}
    for _,layer in ipairs(presets[name]) do
        local template = assets:WaitForChild(layer.Template, 5)
        if not template or not (template:IsA("ParticleEmitter") or template:IsA("Attachment")) then
            warn("Expected a particle emitter or attachment for aura", name, layer.Template)
            continue
        end
        for part,offset in pairs(layer.Parts) do
            parts[part] = parts[part] or {}
            table.insert(parts[part], {template = template, offset = offset, burst = layer.InitialBurst})
        end
    end
    return parts
end

local function bind(character, name, parts, effects, windups)
    local cache = {}
    local active = false
    local function attach(part)
        local layers = parts[part.Name]
        if not active or not layers or not part:IsA("BasePart") then return end
        local group = cache[part]
        if not group then
            group = {roots = {}, emitters = {}}
            cache[part] = group
            for _,layer in ipairs(layers) do
                local root = layer.template:Clone()
                root.Name = name.."_"..layer.template.Name
                local items = root:IsA("Attachment") and root:GetDescendants() or {root}
                for _,item in ipairs(items) do
                    if item:IsA("ParticleEmitter") then
                        if type(layer.offset) == "number" then item.ZOffset = layer.offset end
                        group.emitters[item] = layer.burst or 0
                    end
                end
                root.Parent = part
                table.insert(group.roots,root)
            end
        end
        for emitter,burst in pairs(group.emitters) do
            emitter.Enabled = true
            if burst > 0 then emitter:Emit(burst) end
        end
    end

    local function update()
        local now = workspace:GetServerTimeNow()
        local wanted = character:GetAttribute("CastStage") == "Windup"
            and windups[character:GetAttribute("Casting")] == true
            and (character:GetAttribute("CastUntil") or 0) > now
        for _,attribute in ipairs(effects) do
            if (character:GetAttribute(attribute) or 0) > now then
                wanted = true
                break
            end
        end
        if active == wanted then return end
        active = wanted
        if active then
            for _,part in character:GetChildren() do attach(part) end
        else
            for _,group in pairs(cache) do
                for emitter in pairs(group.emitters) do
                    emitter.Enabled = false
                    emitter:Clear()
                end
            end
        end
    end

    character.ChildAdded:Connect(attach)
    character.ChildRemoved:Connect(function(part)
        if not cache[part] then return end
        for _,root in ipairs(cache[part].roots) do root:Destroy() end
        cache[part] = nil
    end)
    for _,attribute in ipairs(effects) do
        character:GetAttributeChangedSignal(attribute):Connect(update)
    end
    if next(windups) then
        for _,attribute in ipairs({"Casting", "CastStage", "CastUntil"}) do
            character:GetAttributeChangedSignal(attribute):Connect(update)
        end
    end
    update()
end

return function(definitions)
    local bindings = {}
    for _,d in ipairs(definitions) do
        for phase,name in pairs({Aura = d.Aura, WindupAura = d.WindupAura}) do
            if not presets[name] then
                warn("Unknown aura", name, "on ability", d.Id)
                continue
            end
            local binding = bindings[name]
            if not binding then
                binding = {parts = compile(name), effects = {}, windups = {}}
                bindings[name] = binding
            end
            if phase == "Aura" then
                table.insert(binding.effects, "Effect_"..d.Id)
            else
                binding.windups[d.Id] = true
            end
        end
    end
    return function(character)
        for name,binding in pairs(bindings) do
            bind(character, name, binding.parts, binding.effects, binding.windups)
        end
    end
end
