local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local P = require(storage.Shared.Progression)
local State = require(script.Parent.ProgressionState)
local Store = require(script.Parent.ProgressionStore)
local Movement = require(script.Parent.MovementStats)
local sessions = {}
local service = {}
local event = Instance.new("RemoteEvent")
event.Name = "ProgressionRequest"

local function send(s,reason)
    event:FireClient(s.player,s.data,reason)
end

local function apply(s,spawned)
    local c = s.controller
    if not c or c.destroyed then return end
    local character = c.character
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health<=0 then return end
    local stats,grants,capacity,used=P.calculate(s.data)
    character:SetAttribute("Level",s.data.level)
    character:SetAttribute("ContractCapacity",capacity)
    character:SetAttribute("ContractUsage",used)
    for attribute in pairs(P.base) do character:SetAttribute(attribute,stats[attribute]) end
    for resource in pairs(P.resources) do
        local max=stats[resource]
        character:SetAttribute("Max"..resource,max)
        if resource=="Health" then
            local health=humanoid.Health
            humanoid.MaxHealth=max
            humanoid.Health=if spawned then max else math.min(health,max)
        else
            local current=character:GetAttribute(resource) or max
            character:SetAttribute(resource,if spawned then max else math.min(current,max))
        end
    end
    Movement.set(character,"Progression",{percent=(stats.Speed or 0)/100})
    -- Install all new sources first so swaps cannot erase a retained assignment.
    for source,id in pairs(grants) do c:Grant(id,"Progression/"..source) end
    for source,id in pairs(s.grants) do
        if grants[source]~=id then c:Revoke(id,"Progression/"..source,true) end
    end
    s.grants=grants
end

function service.load(player)
    local data=Store.load(player,State.new())
    if not data then
        if player.Parent then player:Kick("Could not open your save safely. Please rejoin.") end
        return nil
    end
    for tree in pairs(P.trees) do data.nodes[tree]=data.nodes[tree] or {} end
    for id in pairs(P.contracts) do
        data.contracts[id]=data.contracts[id] or {level=1,xp=0,points=0,uses=0}
    end
    sessions[player]={player=player,data=data,tokens=12,last=os.clock()}
    if RunService:IsStudio() then
        local boots=State.give(data,"boots","Epic")
        State.enchant(data.items[boots],"Vitality",1)
        State.upgrade(data.items[boots])
        State.give(data,"cloak","Rare")
        State.give(data,"ring","Uncommon")
        State.give(data,"tonic","Common",5)
        State.give(data,"fox","Rare",2)
        State.give(data,"brook","Rare")
        State.award(data,300)
    end
    return data
end

function service.bind(player,controller)
    local s=sessions[player]
    s.controller=controller
    s.grants={}
    apply(s,true)
    send(s)
end

function service.award(player,xp)
    local s=assert(sessions[player])
    State.award(s.data,xp)
    apply(s,false)
    send(s)
end

function service.give(player,id,rarity,count)
    local s=assert(sessions[player])
    local key=State.give(s.data,id,rarity,count)
    send(s)
    return key
end

function service.cast(player,id)
    local s=sessions[player]
    if not s then return end
    local changed=false
    for contract in pairs(s.data.active) do
        for _,node in P.trees[contract] do
            if node.ability==id and s.data.nodes[contract][node.id] then
                s.data.contracts[contract].uses+=1
                State.contractXP(s.data,contract,15)
                changed=true
                break
            end
        end
    end
    if not changed then return end
    apply(s,false)
    send(s)
end

Players.PlayerRemoving:Connect(function(player)
    sessions[player]=nil
    Store.close(player)
end)
event.OnServerEvent:Connect(function(player,action,key,arg)
    local s=sessions[player]
    if not s or type(action)~="string" or #action>24 then return end
    local now=os.clock()
    s.tokens=math.min(12,s.tokens+(now-s.last)*6)
    s.last=now
    if s.tokens<1 then return end
    s.tokens-=1
    if action=="Sync" then send(s) return end
    if type(key)~="string" or #key>64 or (arg~=nil and (type(arg)~="string" or #arg>64)) then return end
    local c=s.controller
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not c or not humanoid or humanoid.Health<=0 or c.character~=character or c.destroyed then return end
    if action=="Equip" then
        local allowed,reason=c:CanEdit()
        if not allowed then send(s,reason) return end
    end
    local item=s.data.items[key]
    local restore=action=="Use" and item and P.items[item.id].restore
    if restore and character:GetAttribute("Stamina")>=character:GetAttribute("MaxStamina") then
        send(s,"Stamina is full") return
    end
    local reason=State.act(s.data,action,key,arg)
    if not reason then
        if restore then
            character:SetAttribute("Stamina",math.min(character:GetAttribute("MaxStamina"),character:GetAttribute("Stamina")+restore))
        end
        apply(s,false)
    end
    send(s,reason)
end)
event.Parent=storage

local elapsed=0
RunService.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed<0.2 then return end
    for player,s in pairs(sessions) do
        local character=player.Character
        if character and s.controller and character==s.controller.character and not s.controller.destroyed then
            local max,current=character:GetAttribute("MaxStamina"),character:GetAttribute("Stamina")
            if max and current and current<max then
                character:SetAttribute("Stamina",math.min(max,current+P.staminaRegen*elapsed))
            end
        end
    end
    elapsed=0
end)
return service
