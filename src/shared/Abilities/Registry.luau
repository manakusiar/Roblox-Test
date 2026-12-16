local function freeze(value)
    if type(value) == "table" and not table.isfrozen(value) then
        for _, child in pairs(value) do
            freeze(child)
        end
        table.freeze(value)
    end
    return value
end

local function number(n)
    return type(n) == "number" and n >= 0 and n < math.huge
end

return function(modules)
    local byId, all = {}, {}
    for path, definition in pairs(modules) do
        local d = table.clone(definition)
        local function check(ok, field)
            assert(ok, path .. ": invalid " .. field)
        end
        check(type(d.Id) == "string" and d.Id:match("^[%a][%w_]*$") and #d.Id <= 60, "Id")
        assert(not byId[d.Id], path .. ": duplicate ability " .. d.Id)
        check(type(d.Name) == "string" and #d.Name > 0, "Name")
        check(d.Kind == "Active" or d.Kind == "Passive", "Kind")
        d.Tags = d.Tags or {}
        d.Stats = d.Stats or {}
        d.Cost = d.Cost or {}
        d.Windup = d.Windup or 0
        d.Cooldown = d.Cooldown or 0
        check(type(d.AllowedSlots) == "table" and #d.AllowedSlots > 0, "AllowedSlots")
        for _, list in ipairs({ d.Tags, d.AllowedSlots }) do
            check(type(list) == "table", "tags/slots")
            for _, item in ipairs(list) do
                check(type(item) == "string" and #item > 0, "tag/slot")
            end
        end
        for _, map in ipairs({ d.Stats, d.Cost }) do
            check(type(map) == "table", "stats/cost")
            for key, amount in pairs(map) do
                check(type(key) == "string" and number(amount), "stat/resource")
            end
        end
        check(number(d.Windup) and number(d.Cooldown), "timings")
        if d.Aura ~= nil then
            check(type(d.Aura) == "string" and #d.Aura > 0
                and (d.SpellType == "Timed" or d.SpellType == "Concentration"), "Aura")
        end
        if d.WindupAura ~= nil then
            check(type(d.WindupAura) == "string" and #d.WindupAura > 0
                and d.Kind == "Active" and (d.Windup > 0 or d.Combo), "WindupAura")
        end
        if d.Combo then
            local combo = d.Combo
            check(d.SpellType == "Active" and type(combo.Steps) == "table" and #combo.Steps > 0, "Combo")
            check(number(combo.Reset) and combo.Reset > 0 and number(combo.Buffer), "combo timing")
            for _, step in ipairs(combo.Steps) do
                check(number(step.Damage) and number(step.Impact) and number(step.Interval)
                    and step.Interval > step.Impact, "combo step")
            end
        end
        if d.Kind == "Active" then
            local sustained = d.SpellType == "Timed" or d.SpellType == "Concentration"
            check(sustained or d.SpellType == "Active", "SpellType")
            if sustained then
                check(number(d.Duration) and d.Duration > 0, "Duration")
            end
        else
            check(d.SpellType == nil, "passive SpellType")
        end
        byId[d.Id] = freeze(d)
        table.insert(all, d)
    end
    table.sort(all, function(a, b) return a.Id < b.Id end)
    table.freeze(all)
    local function filter(field, value)
        local matches = {}
        for _, d in ipairs(all) do
            if table.find(d[field], value) then
                table.insert(matches, d)
            end
        end
        return matches
    end
    return table.freeze({
        Get = function(id) return byId[id] end,
        Exists = function(id) return byId[id] ~= nil end,
        GetAll = function() return all end,
        GetBySlot = function(slot) return filter("AllowedSlots", slot) end,
        GetByTag = function(tag) return filter("Tags", tag) end,
    })
end
