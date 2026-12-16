-- One leased profile per user. Studio runs entirely in memory.
local Store = {}
local studio = game:GetService("RunService"):IsStudio()
local db = not studio and game:GetService("DataStoreService"):GetDataStore("CharacterProgression_v1")
local leases = {}
local leaseTime = 180

local function copy(t)
    local result={}
    for k,v in pairs(t) do result[k]=if type(v)=="table" then copy(v) else v end
    return result
end

local function write(record,release,initial)
    local snapshot=copy(record.data)
    for attempt=1,3 do
        local ok,result=pcall(function()
            return db:UpdateAsync(record.key,function(old)
                local now=os.time()
                if old and (old.schema~=1 or type(old.profile)~="table") then return nil end
                if initial then
                    if old and old.owner and old.owner~=record.token and old.expires>now then return nil end
                elseif not old or old.owner~=record.token then return nil end
                return {
                    schema=1, owner=if release then nil else record.token, expires=now+leaseTime,
                    profile=if initial and old then old.profile else snapshot,
                }
            end)
        end)
        if ok and result then
            record.expires=result.expires
            return result.profile
        end
        if not ok then warn("Progression save service unavailable",result) end
        task.wait(attempt)
    end
end

function Store.load(player,defaults)
    if studio then return defaults end
    local record={key="user_"..player.UserId,token=game:GetService("HttpService"):GenerateGUID(false),data=defaults}
    local data=write(record,false,true)
    if not data then return nil end
    record.data=data
    if not player.Parent then write(record,true,false) return nil end
    leases[player]=record
    task.spawn(function()
        while leases[player]==record do
            task.wait(45)
            if leases[player]~=record or record.closing then break end
            record.saving=true
            local ok=write(record,false,false)
            record.saving=false
            if not ok and os.time()+60>=record.expires then
                player:Kick("Could not renew your save session. Please rejoin.")
            end
        end
    end)
    return data
end

function Store.close(player)
    local record=leases[player]
    if not record or record.closing then return end
    record.closing=true
    while record.saving do task.wait() end
    if not write(record,true,false) then warn("Final progression save failed",player.UserId) end
    leases[player]=nil
end

if not studio then
    game:BindToClose(function()
        for player in pairs(leases) do task.spawn(Store.close,player) end
        while next(leases) do task.wait() end
    end)
end
return Store
