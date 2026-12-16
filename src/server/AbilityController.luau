-- One instance per character. All behavior callbacks run synchronously on the server.
local Controller = {}
Controller.__index = Controller

function Controller.new(character, registry, behaviors, clock, stats, config, rules)
    return setmetatable({
        config = config, rules = rules, slotIndex = rules.index(config), revision = 0,
        character = character, registry = registry, behaviors = behaviors,
        clock = clock, stats = stats, grants = {}, slots = {}, effects = {},
        cooldowns = {}, modifiers = {}, missingEquipment = {}, destroyed = false,
    }, Controller)
end

function Controller:_changed()
    self.revision += 1
    if self.onChanged then self.onChanged(self) end
end

function Controller:Snapshot()
    local available, blocked = {}, {}
    for id in pairs(self.grants) do available[id] = true end
    for _, id in pairs(self.slots) do
        if not available[id] then blocked[id] = "No access"
        elseif self.missingEquipment[id] then blocked[id] = "Missing equipment" end
    end
    return { Revision = self.revision, Assignments = table.clone(self.slots),
        Available = available, Blocked = blocked }
end

function Controller:Grant(id, source)
    assert(self.registry.Exists(id), "Unknown ability " .. id)
    if self.grants[id] and self.grants[id][source] then return end
    self.grants[id] = self.grants[id] or {}
    self.grants[id][source] = true
    self:_updateAccess(id)
end

function Controller:_updateAccess(id)
    local available = self.grants[id] ~= nil and not self.missingEquipment[id]
    self.character:SetAttribute("Unavailable_" .. id, not available)
    if not available and self.effects[id] then
        self:_endEffect(self.effects[id], self.clock())
    end
    self:_changed()
end

-- A learned spell may still require an equipped item.
function Controller:SetEquipmentReady(id, ready)
    assert(self.registry.Exists(id), "Unknown ability " .. id)
    self.missingEquipment[id] = not ready
    self:_updateAccess(id)
end

function Controller:ChangeLoadout(action, slot, value, revision)
    if revision ~= nil and revision ~= self.revision then return false, "Loadout changed" end
    local allowed, blocked = self:CanEdit()
    if not allowed then return false, blocked end
    local result, reason = self.rules.plan(self, action, slot, value)
    if not result then return false, reason end
    self.slots = result
    self:_changed()
    return true
end

function Controller:CanEdit()
    if self.destroyed then return false, "Unavailable" end
    if self.character:GetAttribute("Stunned") then return false, "Stunned" end
    if self.cast then return false, "Already casting" end
    if self.buffered or (self.combo and self.clock() < self.combo.expires) then return false, "Combo active" end
    local lastHit = self.character:GetAttribute("LastCombatHit")
    if lastHit and self.clock() - lastHit < self.config.CombatLockDuration then return false, "In combat" end
    return true
end

function Controller:Assign(slot, id)
    return self:ChangeLoadout("Equip", slot, id)
end

-- Perk/equipment keys are unique per source. Use "*" for character-wide modifiers.
function Controller:SetModifier(id, stat, source, bonus)
    self.modifiers[id] = self.modifiers[id] or {}
    local group = self.modifiers[id]
    group[stat] = group[stat] or {}
    group[stat][source] = bonus
end

function Controller:_value(id, stat, base)
    local scaling = self.registry.Get(id).Scaling
    for attribute, coefficient in pairs(scaling and scaling[stat] or {}) do
        base += (self.character:GetAttribute(attribute) or 0) * coefficient
    end
    local function bonuses(key)
        local group = self.modifiers[key]
        return self.stats.combine(group and group[stat] or {})
    end
    local f, p, m = bonuses("*")
    local flat, percent, multiplier = bonuses(id)
    return self.stats.apply(base, f + flat, p + percent, m * multiplier)
end

function Controller:_cooldown(cast, now)
    local id = cast.id
    self.cooldowns[id] = now + cast.cooldown
    self.character:SetAttribute("Cooldown_" .. id, self.cooldowns[id])
end

function Controller:_casting(cast)
    self.cast = cast
    self.character:SetAttribute("Casting", cast and cast.id)
    self.character:SetAttribute("CastStage", cast and cast.stage)
    self.character:SetAttribute("CastUntil", cast and cast.endsAt)
end

function Controller:_endEffect(effect, now, replacing)
    if self.effects[effect.id] ~= effect then return end
    self.effects[effect.id] = nil
    if self.cast == effect then self:_casting(nil) end
    self.character:SetAttribute("Effect_" .. effect.id, nil)
    if not replacing and not effect.cooldownStarted then
        self:_cooldown(effect, now)
    end
    if effect.cleanup then effect.cleanup() end
end

function Controller:Revoke(id, source, clearAssignments)
    local grants = self.grants[id]
    if not grants then return end
    grants[source] = nil
    if next(grants) then return end
    if clearAssignments then
        if self.cast and self.cast.id == id then self:Cancel(self.cast.slot) end
        if self.buffered and self.buffered.id == id then self.buffered = nil end
        for slot,assigned in pairs(self.slots) do
            if assigned == id then self.slots[slot] = nil end
        end
    end
    self.grants[id] = nil
    self:_updateAccess(id)
end

function Controller:GetCooldown(id)
    return math.max(0, (self.cooldowns[id] or 0) - self.clock())
end

function Controller:CanActivate(slot, aim)
    if self.destroyed then return false, "Unavailable" end
    if self.cast then return false, "Already casting" end
    local id = self.slots[slot]
    local d = self.registry.Get(id)
    if not d or not self.grants[id] or d.Kind ~= "Active" then return false, "Unavailable" end
    if self.missingEquipment[id] then return false, "Missing equipment" end
    if self.character:GetAttribute("Stunned") then return false, "Stunned" end
    if self:GetCooldown(id) > 0 then return false, "Cooling down" end
    local behavior = self.behaviors[id]
    if type(behavior) == "table" and behavior.validate then
        local valid, reason = behavior.validate(self.character, aim)
        if not valid then return false, reason end
    end
    for resource, amount in pairs(d.Cost) do
        if (self.character:GetAttribute(resource) or 0) < amount then
            return false, "Insufficient " .. resource
        end
    end
    return true
end

function Controller:_start(slot, aim)
    local ok, reason = self:CanActivate(slot, aim)
    if not ok then return false, reason end
    local id = self.slots[slot]
    local d = self.registry.Get(id)
    local behavior = self.behaviors[id]
    assert(behavior, "Missing behavior for " .. id)
    local values = {}
    for stat, base in pairs(d.Stats) do
        values[stat] = self:_value(id, stat, base)
    end
    local speed = math.max(0.01, self:_value(id, "CastingSpeed", 1))
    local cast = {
        id = id, slot = slot, definition = d, character = self.character,
        stats = values, aim = aim, stage = "Windup",
        behavior = if type(behavior) == "table" then behavior.resolve else behavior,
        endsAt = self.clock() + d.Windup / speed,
        duration = d.Duration and math.max(0, self:_value(id, "Duration", d.Duration)),
        cooldown = math.max(0, self:_value(id, "Cooldown", d.Cooldown)),
    }
    self.buffered = nil
    if d.Combo then
        local previous = self.combo
        local now = self.clock()
        local index = 1
        if previous and previous.id == id and now < previous.expires then
            index = previous.nextIndex
        end
        local step = d.Combo.Steps[index]
        cast.index, cast.started = index, now
        cast.speed = math.max(0.1, values.AttackSpeed or self:_value(id, "AttackSpeed", 1))
        cast.stats.Damage = math.max(0, self:_value(id, "Damage", step.Damage))
        cast.endsAt = now + step.Impact / cast.speed
        cast.cooldown = (step.Interval - step.Impact) / cast.speed
    end
    self.combo = nil
    for resource, amount in pairs(d.Cost) do
        self.character:SetAttribute(resource, (self.character:GetAttribute(resource) or 0) - amount)
    end
    self:_casting(cast)
    if type(behavior) == "table" and behavior.begin then cast.finish = behavior.begin(cast) end
    if cast.endsAt <= self.clock() then self:_resolve(cast, self.clock()) end
    return true
end

function Controller:Activate(slot, aim)
    self:Step()
    local id = self.slots[slot]
    local d = self.registry.Get(id)
    if d and d.Combo and not self.destroyed then
        local cast = self.cast
        local ready = self.cooldowns[id] or 0
        if cast and cast.id == id then ready = cast.endsAt + cast.cooldown end
        local remaining = ready - self.clock()
        if (not cast or cast.id == id) and remaining > 0 and remaining <= d.Combo.Buffer then
            self.buffered = { id = id, slot = slot, aim = aim }
            return true
        end
    end
    return self:_start(slot, aim)
end

function Controller:_resolve(cast, now)
    local id = cast.id
    if cast.finish then cast.finish(false) end
    local combo = cast.definition.Combo
    if combo and cast.index < #combo.Steps then
        self.combo = { id = id, nextIndex = cast.index + 1,
            expires = cast.started + combo.Reset / math.min(1, cast.speed) }
    end
    local kind = cast.definition.SpellType
    if kind == "Active" or not self.grants[id] or self.missingEquipment[id] then
        self:_casting(nil)
        -- Anchor combo recovery to the strike timeline, even on a late heartbeat.
        self:_cooldown(cast, combo and cast.endsAt or now)
        if kind == "Active" then cast.behavior(cast) end
        return
    end

    local previous = self.effects[id]
    if previous then self:_endEffect(previous, now, true) end
    cast.stage = kind
    cast.endsAt = now + cast.duration
    cast.lastTick = now
    self.effects[id] = cast
    self.character:SetAttribute("Effect_" .. id, cast.endsAt)
    self:_casting(if kind == "Concentration" then cast else nil)
    cast.cleanup, cast.tick = cast.behavior(cast)
end

function Controller:Step()
    if self.destroyed then return end
    local now = self.clock()
    local cast = self.cast
    for id, effect in pairs(self.effects) do
        local untilTime = math.min(now, effect.endsAt)
        if effect.tick and untilTime > effect.lastTick then
            effect.tick(untilTime - effect.lastTick)
            effect.lastTick = untilTime
        end
        if now >= effect.endsAt then
            -- A refresh already accepted during the old effect owns the next cooldown.
            self:_endEffect(effect, effect.endsAt, cast and cast.id == id and cast ~= effect)
        end
    end
    if cast and cast.stage == "Windup" and now >= cast.endsAt then
        self:_resolve(cast, now)
    end
    local queued = self.buffered
    if queued and not self.cast and self:GetCooldown(queued.id) == 0 then
        self.buffered = nil
        if self.slots[queued.slot] == queued.id then self:_start(queued.slot, queued.aim) end
    end
end

function Controller:Cancel(slot, windupOnly)
    self:Step()
    local cast = self.cast
    if not cast or cast.slot ~= slot or (windupOnly and cast.stage ~= "Windup") then return false end
    local now = self.clock()
    if cast.stage == "Windup" then
        self.buffered = nil
        if cast.finish then cast.finish(true) end
        self:_casting(nil)
        self:_cooldown(cast, now)
        local previous = self.effects[cast.id]
        if previous then previous.cooldownStarted = true end
    else
        self:_endEffect(cast, now)
    end
    return true
end

function Controller:InterruptWindup(sourceId)
    local source = self.registry.Get(sourceId)
    if source and source.InterruptsWindup == true and self.cast and self.cast.stage == "Windup" then
        return self:Cancel(self.cast.slot, true)
    end
    return false
end

function Controller:Destroy()
    if self.destroyed then return end
    self.destroyed = true
    if self.cast and self.cast.finish then self.cast.finish(true) end
    self:_casting(nil)
    for _, effect in pairs(self.effects) do
        self:_endEffect(effect, self.clock(), true)
    end
    for id in pairs(self.cooldowns) do
        self.character:SetAttribute("Cooldown_" .. id, nil)
    end
end

return Controller
