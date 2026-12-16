-- Provisional balance. Percent bonuses use fractions.
local P = {}
P.base = {Strength=5, Dexterity=5, Charisma=5, Vitality=5, Endurance=5}
P.resources = {Health=100, Stamina=100}
P.perLevel = {Health=2, Stamina=1}
P.staminaRegen = 8
P.levelXP = 100
P.milestones = {[5]=1, [10]=2}
P.rarities = {
    Common={bonus=0, cap=3, slots=0}, Uncommon={bonus=.1, cap=5, slots=1},
    Rare={bonus=.2, cap=7, slots=1}, Epic={bonus=.35, cap=10, slots=2},
    Legendary={bonus=.5, cap=12, slots=3}, Mythic={bonus=.75, cap=15, slots=4},
    Unique={bonus=1, cap=20, slots=5},
}
P.enchants = {Vitality={Health=5}, Swiftness={Speed=1}}
P.slots = {
    Head={"Head"}, Chest={"Chest"}, Legs={"Legs"}, Hands={"Hands"}, Feet={"Feet"}, Back={"Back"},
    Hand={"Main hand","Off hand"}, Tool={"Tool 1","Tool 2"}, Necklace={"Necklace"},
    Ring={"Ring 1","Ring 2"}, Trinket={"Trinket 1","Trinket 2"},
}
P.allowDuplicates = {Ring=false, Trinket=false}
P.items = {
    boots={description="Soft leather soles cushion each step on long stretches of broken road.",
        name="Traveler's Boots", slot="Feet", set="Traveler", stats={Health=10,Speed=5},
        upgrades={{Health=2},{Speed=1}}, ability="stride"},
    cloak={description="A wool cloak lined with a second layer across the shoulders to keep out the mountain wind.",
        name="Traveler's Cloak", slot="Back", set="Traveler", stats={Vitality=2}, upgrades={{Health=3}}},
    ring={description="A tiny silver vane spins inside the band whenever the wearer moves.",
        name="Wind Ring", slot="Ring", stats={Dexterity=2}, upgrades={{Dexterity=1}}, ability="stride"},
    tonic={description="A sharp, minty brew that puts the spring back in tired legs.",
        name="Stamina tonic", stack=true, restore=30},
    fox={description="A rust-red paw print seals this pact with the Fox Devil.",
        name="Contract of the Fox Devil", stack=true, contract="Fox"},
    eternalFox={description="The seal of the Fox Devil resurfaces on the parchment each time the pact ends.",
        name="Eternal Fox Contract", contract="Fox", permanent=true, soulbound=true,
        tradeable=false, droppable=false, removable=false},
    brook={description="Water beads along the ink of this pact, even in the driest heat.",
        name="Contract of the Brook", stack=true, contract="Brook"},
    eternalBrook={description="The words of this pact flow back into place like water filling a streambed.",
        name="Eternal Brook Contract", contract="Brook", permanent=true, soulbound=true,
        tradeable=false, droppable=false, removable=false},
}
P.sets = {Traveler={[2]={stats={Speed=5},ability="secondWind"}}}
P.contracts = {
    Fox={name="Fox Devil", cost=3, reward="eternalFox", levelXP=50, localEvery=2,
        description="Trade stamina for Fox Step. Follow the path to Fox Spirit to gain Charisma.",
        drawback="Stamina", penalty=15, relief=2, masteryLevel=4, masteryNode="Spirit",
        passive={level=2,label="+10% stamina",resource="Stamina",bonus=.1}},
    Brook={name="Brook", cost=2, reward="eternalBrook", levelXP=50, localEvery=2,
        description="Trade health for a path to recovery. Spring raises Vitality and Current grants Second Wind.",
        drawback="Health", penalty=10, relief=1, masteryLevel=4, masteryNode="Current"},
}
P.trees = {
    Basic={
        {id="Strength",x=0,y=-112,label="+1 Strength",stats={Strength=1}},
        {id="Dexterity",x=142,y=-42,label="+1 Dexterity",stats={Dexterity=1}},
        {id="Charisma",x=90,y=108,label="+1 Charisma",stats={Charisma=1}},
        {id="Vitality",x=-90,y=108,label="+1 Vitality",stats={Vitality=1}},
        {id="Endurance",x=-142,y=-42,label="+1 Endurance",stats={Endurance=1}},
        {id="Might",x=0,y=-226,requires="Strength",label="+1 Strength",stats={Strength=1}},
        {id="Finesse",x=296,y=-94,requires="Dexterity",label="+1 Dexterity",stats={Dexterity=1}},
        {id="Presence",x=208,y=210,requires="Charisma",label="+1 Charisma",stats={Charisma=1}},
        {id="Vigor",x=-208,y=210,requires="Vitality",label="+1 Vitality",stats={Vitality=1}},
        {id="Stamina",x=-296,y=-94,requires="Endurance",label="+1 Endurance",stats={Endurance=1}},
    },
    Power={
        {id="Grit",x=-158,y=72,label="+1 Endurance",stats={Endurance=1}},
        {id="Force",x=158,y=-72,label="+2 Strength",stats={Strength=2}},
        {id="Fortitude",x=-306,y=158,requires="Grit",label="+1 Vitality",stats={Vitality=1}},
        {id="Impact",x=306,y=-158,requires="Force",label="+1 Strength",stats={Strength=1}},
        {id="Drive",x=306,y=30,requires="Force",label="+1 Endurance",stats={Endurance=1}},
    },
    Agility={
        {id="Balance",x=-158,y=72,label="+1 Vitality",stats={Vitality=1}},
        {id="Precision",x=158,y=-72,label="+2 Dexterity",stats={Dexterity=2}},
        {id="Footwork",x=-306,y=158,requires="Balance",label="+1 Dexterity",stats={Dexterity=1}},
        {id="Reflex",x=306,y=-158,requires="Precision",label="+1 Dexterity",stats={Dexterity=1}},
        {id="Composure",x=306,y=30,requires="Precision",label="+1 Charisma",stats={Charisma=1}},
    },
    Brook={
        {id="Patience",x=112,y=80,label="+1 Endurance",stats={Endurance=1}},
        {id="Stillness",x=272,y=156,requires="Patience",label="+1 Vitality",stats={Vitality=1}},
        {id="Flow",x=272,y=-8,requires="Patience",label="+1 Dexterity",stats={Dexterity=1}},
        {id="Spring",x=-88,y=-90,label="+1 Vitality",stats={Vitality=1}},
        {id="Current",x=-170,y=-178,requires="Spring",label="Second Wind  ·  Skill",ability="secondWind"},
    },
    Fox={
        {id="Instinct",x=85,y=-80,label="+1 Dexterity",stats={Dexterity=1}},
        {id="Resolve",x=-110,y=82,label="+1 Endurance",stats={Endurance=1}},
        {id="Tenacity",x=-274,y=160,requires="Resolve",label="+1 Vitality",stats={Vitality=1}},
        {id="Cunning",x=-274,y=-14,requires="Resolve",label="+1 Charisma",stats={Charisma=1}},
        {id="Step",requires="Instinct",x=140,y=-160,label="Fox Step  ·  Utility",ability="foxStep"},
        {id="Spirit",x=252,y=-240,requires="Step",label="Fox Spirit  ·  +2 Charisma",stats={Charisma=2}},
    },
}
P.specializations = {Power="Strength", Agility="Dexterity"}

function P.breakdown(item)
    local def, tier = P.items[item.id], P.rarities[item.rarity]
    local result = {}
    local function add(stat, source, value)
        local row = result[stat] or {total=0,base=0,sources={}}
        result[stat] = row
        row.total += value
        if source == "Base" then row.base = value
        elseif value ~= 0 then row.sources[source] = (row.sources[source] or 0) + value end
    end
    for stat,value in pairs(def.stats or {}) do
        add(stat,"Base",value)
        add(stat,item.rarity,math.round(value*tier.bonus))
    end
    for level=1,item.level do
        local path = def.upgrades
        for stat,value in pairs(path[(level-1)%#path+1]) do add(stat,"Upgrade +"..item.level,value) end
    end
    for name,level in pairs(item.enchants) do
        for stat,value in pairs(P.enchants[name]) do add(stat,name.." "..level,value*level) end
    end
    return result
end

function P.access(data, tree)
    if tree == "Basic" then return true end
    if P.specializations[tree] then return data.nodes.Basic[P.specializations[tree]] ~= nil end
    return data.active[tree] == true
end

function P.calculate(data)
    local stats, grants, sets = table.clone(P.base), {}, {}
    local function apply(source, def)
        for k,v in pairs(def.stats or {}) do stats[k] = (stats[k] or 0)+v end
        if def.ability then grants[source] = def.ability end
    end
    for tree,nodes in pairs(P.trees) do
        if P.access(data,tree) then
            for _,node in nodes do
                if data.nodes[tree][node.id] then apply(tree.."/"..node.id,node) end
            end
        end
    end
    -- Temporary equipment cannot be used to acquire extra Contracts.
    local capacity = 3 + math.floor((data.level-1)/5) + math.floor(stats.Charisma/5)
    local used,passives = 0,{}
    for key,item in pairs(data.items) do
        if item.slot then
            local def = P.items[item.id]
            for stat,row in pairs(P.breakdown(item)) do stats[stat] = (stats[stat] or 0)+row.total end
            if def.ability then grants[key]=def.ability end
            if def.set then sets[def.set]=(sets[def.set] or 0)+1 end
        end
    end
    for set,count in pairs(sets) do
        for pieces,bonus in pairs(P.sets[set]) do
            if count >= pieces then apply(set..pieces,bonus) end
        end
    end
    for id in pairs(data.active) do
        local def, progress = P.contracts[id], data.contracts[id]
        used += def.cost
        local key = def.drawback
        stats[key] = (stats[key] or 0)-math.max(0,def.penalty-(progress.level-1)*def.relief)
        local passive=def.passive
        if passive and progress.level>=passive.level and not data.disabled[id] then
            passives[passive.resource]=(passives[passive.resource] or 0)+passive.bonus
        end
    end
    for resource,base in pairs(P.resources) do
        local bonus = stats[resource] or 0
        if resource=="Health" then bonus += (stats.Vitality-P.base.Vitality)*5 end
        if resource=="Stamina" then bonus += (stats.Endurance-P.base.Endurance)*5 end
        local total=base+bonus+(data.level-1)*(P.perLevel[resource] or 0)
        stats[resource] = math.max(1,math.round(total*(1+(passives[resource] or 0))))
    end
    return stats, grants, capacity, used
end
return P
