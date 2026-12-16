-- Pure operations. Only commit the returned table after all destinations pass.
local Rules = {}

function Rules.index(config)
    local slots = {}
    for _, entry in ipairs(config.Slots) do
        assert(not slots[entry.Slot], "Duplicate slot " .. entry.Slot)
        slots[entry.Slot] = entry
    end
    return slots
end

function Rules.compatible(entry, definition)
    return entry and entry.Enabled ~= false and definition
        and table.find(definition.AllowedSlots, entry.Type) ~= nil
end

function Rules.plan(c, action, slot, value)
    local result = table.clone(c.slots)
    local function put(key, id)
        local entry = c.slotIndex[key]
        if not entry or entry.Enabled == false then return false, "Invalid slot" end
        if id ~= nil then
            if not c.grants[id] or not c.behaviors[id] then return false, "Not learned" end
            if not Rules.compatible(entry, c.registry.Get(id)) then return false, "Incompatible slot" end
            if not c.config.AllowDuplicates then
                for other, assigned in pairs(result) do
                    if other ~= key and assigned == id then return false, "Already equipped" end
                end
            end
        end
        result[key] = id
        return true
    end
    local ok, reason
    if action == "Reset" then
        table.clear(result)
        for key, id in pairs(c.config.Defaults) do
            if c.grants[id] and Rules.compatible(c.slotIndex[key], c.registry.Get(id)) then
                ok, reason = put(key, id)
                if not ok then return nil, reason end
            end
        end
        return result
    elseif action == "Unequip" then
        ok, reason = put(slot, nil)
    elseif action == "Equip" and type(value) == "string" then
        ok, reason = put(slot, value)
    elseif action == "Move" or action == "Swap" then
        if type(value) ~= "string" then return nil, "Invalid destination" end
        local source, destination = result[slot], result[value]
        if not source or slot == value then return nil, "Invalid source" end
        if action == "Move" and destination then return nil, "Slot occupied" end
        if action == "Swap" and not destination then return nil, "Empty slot" end
        result[slot], result[value] = nil, nil
        ok, reason = put(value, source)
        if ok then ok, reason = put(slot, destination) end
    else
        return nil, "Invalid operation"
    end
    if not ok then return nil, reason end
    return result
end

-- A saved assignment can outlive its grant. It never grants access by itself.
function Rules.restore(c, saved)
    local restored = {}
    local used = {}
    for _, entry in ipairs(c.config.Slots) do
        local id = saved[entry.Slot]
        if id and Rules.compatible(entry, c.registry.Get(id)) and (c.config.AllowDuplicates or not used[id]) then
            restored[entry.Slot], used[id] = id, true
        end
    end
    return restored
end

return Rules
