-- Derive the same choices for drag targets, keyboard selection and context menus.
return function(state, registry, rules, config, slots)
    local actions = {}
    local ids = {}
    for id in pairs(state.Available) do table.insert(ids, id) end
    table.sort(ids, function(a, b) return registry.Get(a).Name < registry.Get(b).Name end)
    actions.ids = ids

    function actions.source(id)
        for _, entry in ipairs(slots) do
            if state.Assignments[entry.Slot] == id then return entry end
        end
    end

    function actions.drop(id, source, target)
        if not id or not target or not state.Available[id] then return end
        if not rules.compatible(target, registry.Get(id)) then return end
        local other = state.Assignments[target.Slot]
        if id == other then return end
        if not source and not config.AllowDuplicates then source = actions.source(id) end
        if not source then return { "Equip", target.Slot, id } end
        if not other then return { "Move", source.Slot, target.Slot } end
        if state.Available[other] and rules.compatible(source, registry.Get(other)) then
            return { "Swap", source.Slot, target.Slot }
        end
    end

    return actions
end
