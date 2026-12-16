-- Pure profile operations. No client-supplied prices, grants, rewards or point amounts.
local P = require(game.ReplicatedStorage.Shared.Progression)
local State = {}

function State.new()
    local data = {level=1,xp=0,points=0,items={},serial=0,nodes={},active={},contracts={},permanent={},disabled={}}
    for tree in pairs(P.trees) do data.nodes[tree]={} end
    for id in pairs(P.contracts) do data.contracts[id]={level=1,xp=0,points=0,uses=0} end
    return data
end

function State.give(data,id,rarity,count)
    local def = assert(P.items[id])
    count = count or 1
    rarity = rarity or "Common"
    assert(P.rarities[rarity] and count>0 and count%1==0 and (count==1 or def.stack))
    if def.stack or def.permanent then
        for key,item in pairs(data.items) do
            if item.id==id and (def.permanent or item.rarity==rarity) then
                if def.stack then item.count+=count end
                return key
            end
        end
    end
    data.serial+=1
    local key = "item"..data.serial
    data.items[key]={id=id,rarity=rarity,count=count,level=0,enchants={}}
    return key
end

function State.enchant(item,name,level)
    if not P.items[item.id].slot or not P.enchants[name] or item.enchants[name] then return false end
    local count=0
    for _ in pairs(item.enchants) do count+=1 end
    if count>=P.rarities[item.rarity].slots or level<1 or level%1~=0 then return false end
    item.enchants[name]=level
    return true
end

function State.upgrade(item)
    if not P.items[item.id].upgrades or item.level>=P.rarities[item.rarity].cap then return false end
    item.level+=1
    return true
end

local function mastery(data,id)
    local def,progress=P.contracts[id],data.contracts[id]
    if data.permanent[id] or progress.level<def.masteryLevel or not data.nodes[id][def.masteryNode] then return end
    data.permanent[id]=true
    State.give(data,def.reward,"Unique")
end

function State.contractXP(data,id,amount)
    if not data.active[id] then return end
    local def,progress=P.contracts[id],data.contracts[id]
    local stats=P.calculate(data)
    progress.xp+=math.floor(amount*(1+stats.Charisma*.02))
    while progress.xp>=def.levelXP do
        progress.xp-=def.levelXP
        progress.level+=1
        if progress.level%def.localEvery==0 then progress.points+=1 end
    end
    mastery(data,id)
end

function State.award(data,amount)
    assert(amount>0 and amount<math.huge and amount%1==0)
    data.xp+=amount
    while data.xp>=P.levelXP do
        data.xp-=P.levelXP
        data.level+=1
        data.points+=1+(P.milestones[data.level] or 0)
    end
    for id in pairs(data.active) do State.contractXP(data,id,amount) end
end

local function refund(data,tree,id)
    local payment=data.nodes[tree][id]
    if payment=="local" then data.contracts[tree].points+=1 else data.points+=1 end
    data.nodes[tree][id]=nil
end

local function reset(data,tree)
    for id in pairs(data.nodes[tree]) do refund(data,tree,id) end
end

local function treeAction(data,action,tree,id)
    if not P.trees[tree] or not P.access(data,tree) then return "Tree unavailable" end
    if action=="Cancel" then
        if not data.active[tree] then return "Contract inactive" end
        reset(data,tree)
        data.active[tree]=nil
        return
    end
    if tree=="Basic" then
        for branch,root in pairs(P.specializations) do
            if next(data.nodes[branch]) and (action=="Reset" or (action=="Refund" and id==root)) then
                return "Reset "..branch.." first"
            end
        end
    end
    if action=="Reset" then reset(data,tree) return end
    local owned=data.nodes[tree]
    local node
    for _,candidate in P.trees[tree] do
        if candidate.id==id then node=candidate end
        if action=="Refund" and candidate.requires==id and owned[candidate.id] then
            return "Refund the dependent node first"
        end
    end
    if not node then return "Unknown node" end
    if action=="Refund" then
        if not owned[id] then return "Node not owned" end
        refund(data,tree,id)
        return
    end
    if owned[id] then return "Already unlocked" end
    if node.requires and not owned[node.requires] then return "Requires "..node.requires end
    local contract=data.contracts[tree]
    if contract and contract.points>0 then
        contract.points-=1
        owned[id]="local"
    elseif data.points>0 then
        data.points-=1
        owned[id]="global"
    else return "No skill points" end
    if contract then mastery(data,tree) end
end

local function equip(data,item,def,slot)
    if not def.slot then return "Not equipment" end
    if item.slot then item.slot=nil return end
    local slots=P.slots[def.slot]
    if slot and not table.find(slots,slot) then return "Wrong slot" end
    local stats=P.calculate(data)
    if data.level<(def.requiredLevel or 1) then return "Level too low" end
    for key,min in pairs(def.requires or {}) do
        if (stats[key] or 0)<min then return "Requires "..min.." "..key end
    end
    local used={}
    for _,other in pairs(data.items) do
        if other.slot then
            if other.id==item.id and P.allowDuplicates[def.slot]==false then return "Duplicate accessory" end
            used[other.slot]=true
            if P.items[other.id].twoHanded then used["Off hand"]=true end
        end
    end
    if def.twoHanded then
        if used["Main hand"] or used["Off hand"] then return "Free both hands first" end
        item.slot="Main hand"
        return
    end
    for _,candidate in slots do
        if not used[candidate] and (not slot or candidate==slot) then item.slot=candidate return end
    end
    return "Unequip the occupied slot first"
end

-- Returns a reason on rejection. Callers handle combat locks and resource changes.
function State.act(data,action,key,arg)
    if action=="Passive" then
        local passive=P.contracts[key] and P.contracts[key].passive
        if not passive or not data.active[key] or data.contracts[key].level<passive.level then
            return "Passive unavailable"
        end
        data.disabled[key]=not data.disabled[key]
        return
    end
    if action=="Buy" or action=="Refund" or action=="Reset" or action=="Cancel" then
        return treeAction(data,action,key,arg)
    end
    local item=data.items[key]
    if not item then return "Unknown item" end
    local def=P.items[item.id]
    if action=="Favorite" then item.favorite=not item.favorite return end
    if action=="Lock" then item.locked=not item.locked return end
    if action=="Equip" then return equip(data,item,def,arg) end
    if action~="Use" then return "Unknown operation" end
    if item.locked and not def.permanent then return "Unlock this item before using it" end
    if def.contract then
        local id=def.contract
        if data.active[id] then return "Contract already active" end
        local _,_,cap,used=P.calculate(data)
        if used+P.contracts[id].cost>cap then return "Insufficient capacity" end
        data.active[id]=true
    elseif not def.restore then return "Cannot use this item" end
    if not def.permanent then
        item.count-=1
        if item.count==0 then data.items[key]=nil end
    end
end
return State
