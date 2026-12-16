local art=require(script.Parent:WaitForChild("MenuArt"))
local storage = game:GetService("ReplicatedStorage")
local P = require(storage.Shared.Progression)
local registry = require(storage.Shared.Abilities)
local styles = require(storage.Shared.AmberStyles)
local createTreeView = require(script.Parent.SkillTreeView)
local player = game.Players.LocalPlayer
local remote = storage:WaitForChild("ProgressionRequest")

local function sorted(map)
    local keys={}
    for key in pairs(map) do table.insert(keys,key) end
    table.sort(keys)
    return keys
end

return function(page,openTree)
    local templates=page:FindFirstAncestor("AbilityHUD").Templates
    local left,right=page.Entries,page.Inspection
    local graph,cards=page.Graph,page.Cards
    local toolbar,header,feedback=page.ItemControls,page.InventoryStats,page.Feedback
    local controls=page.MapControls
    local drawTree=createTreeView(graph,controls)
    local pickerOpen=false
    controls.Picker.Activated:Connect(function()
        pickerOpen=not pickerOpen
        page.Trees.Visible=pickerOpen
    end)
    local columns={page.Entries,page.Inspection,page.Attributes,page.Equipment,page.Trees,graph,page.TreeDetails,cards}
    local generated={}
    local function clone(parent,template,name,y,callback)
        local obj=templates[template]:Clone()
        obj.Visible=true
        obj.Name=name or template
        if y then obj.Position+=UDim2.fromOffset(0,y) end
        if callback then obj.Activated:Connect(callback) end
        table.insert(generated,obj)
        obj.Parent=parent
        return obj
    end

    local data,section,selection,confirm

    local render
    local function request(action,key,arg)
        if action=="Cancel" or action=="Reset" then
            local token=action=="Cancel" and key or action
            if confirm~=token then
                confirm=token
                render()
                return
            end
        end
        confirm=nil
        remote:FireServer(action,key,arg)
    end

    local y
    local treeDetails=page.TreeDetails
    local windowScale=page:FindFirstAncestor("MenuWindow").DisplayScale
    local treeDetailsHeight=0
    local function fitTreeDetails()
        local maxHeight=math.max(1,math.floor(page.AbsoluteSize.Y/windowScale.Scale/2-43))
        treeDetails.Size=UDim2.fromOffset(treeDetails.Size.X.Offset,math.min(treeDetailsHeight,maxHeight))
    end
    page:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTreeDetails)
    windowScale:GetPropertyChangedSignal("Scale"):Connect(fitTreeDetails)
    local function line(caption,style,height)
        local label=clone(right,style or "SlotLabel","Detail",y)
        label.Text=caption
        if height then label.Size=UDim2.new(label.Size.X.Scale,label.Size.X.Offset,0,height) end
        y+=label.Size.Y.Offset
        return label
    end
    local function action(caption,kind,key,arg)
        local minor=kind=="Favorite" or kind=="Lock"
        local button=clone(right,minor and kind or "Action",kind,y,function() request(kind,key,arg) end)
        button.Text=caption
        if kind=="Favorite" then return end
        if kind=="Buy" or kind=="Use" or kind=="Equip" then
            button.BackgroundColor3=styles.theme().Accent
            button.TextColor3=styles.theme().Background
        end
        y+=button.Size.Y.Offset+8
    end
    local content=page.Inspection.Content
    local panel=content.Attributes
    local expandedKey
    local function updateBreakdown()
        local expanded=selection~=nil and expandedKey==selection
        panel.Breakdown.Visible=expanded
        panel.ToggleButton.Text=expanded and "Attributes   −" or "Attributes   +"
    end
    panel.ToggleButton.Activated:Connect(function()
        if expandedKey==selection then expandedKey=nil else expandedKey=selection end
        updateBreakdown()
    end)
    content.PrimaryButton.Activated:Connect(function()
        local item=selection and data.items[selection]
        if item then request(P.items[item.id].slot and "Equip" or "Use",selection) end
    end)
    content.Actions.FavoriteButton.Activated:Connect(function()
        if selection then request("Favorite",selection) end
    end)
    content.Actions.LockButton.Activated:Connect(function()
        if selection then request("Lock",selection) end
    end)

    local function showStats(item)
        local grid=panel.StatGrid
        local breakdown=P.breakdown(item)
        local details={}
        for i,stat in sorted(breakdown) do
            local row=breakdown[stat]
            local unit=stat=="Speed" and "%" or ""
            local label=grid.StatTemplate:Clone()
            label.Name=stat
            label.LayoutOrder=i
            label.Text=string.format("%s +%g%s",stat,row.total,unit)
            label.Visible=true
            label.Parent=grid
            table.insert(generated,label)
            local parts={string.format("Base +%g%s",row.base,unit)}
            for _,source in sorted(row.sources) do
                table.insert(parts,string.format("%s +%g%s",source,row.sources[source],unit))
            end
            table.insert(details,stat.."  ·  "..table.concat(parts,"  /  "))
        end
        panel.Breakdown.Text=table.concat(details,"\n")
        updateBreakdown()
    end

    local function inspectItem(key)
        local item=data.items[key]
        local def=P.items[item.id]
        local rarity=P.rarities[item.rarity]
        local tint=art.tint(item.rarity)
        local overview,info,primary=content.Overview,content.Info,content.PrimaryButton
        local kind=def.slot or (def.contract and "Contract" or "Consumable")
        content.Header.ItemName.Text=def.name
        content.Header.Rarity.Text=item.rarity:upper()
        content.Header.Rarity.TextColor3=tint
        art.glyph(overview,kind,tint)
        overview.Emblem.Outline.Color=tint
        overview.Type.Value.Text=kind
        info.Description.Text=def.description
        content.SetBonus.Visible=def.set~=nil
        panel.Visible=def.slot~=nil
        primary.Visible=true
        primary.BackgroundColor3=styles.theme().Accent
        primary.TextColor3=styles.theme().Background
        local function metadata(a,b,c,d)
            overview.Upgrade.Caption.Text=a
            overview.Upgrade.Value.Text=tostring(b)
            overview.Enchants.Caption.Text=c
            overview.Enchants.Value.Text=tostring(d)
        end
        if def.slot then
            metadata("Upgrade",item.level.." / "..rarity.cap,"Enchants",#sorted(item.enchants).." / "..rarity.slots)
            showStats(item)
            info.Heading.Text="Equipment Info"
            info.Effects.Text=def.ability and "Grants  ·  "..registry.Get(def.ability).Name or ""
            if def.set then
                local count=0
                for _,other in pairs(data.items) do
                    if other.slot and P.items[other.id].set==def.set then count+=1 end
                end
                content.SetBonus.Text=def.set.." set  ·  "..count.." / 2   ·   +5% speed and Second Wind"
            end
            primary.Text=item.slot and "Unequip" or "Equip"
        elseif def.contract then
            local contract=P.contracts[def.contract]
            metadata("Capacity cost",contract.cost,"Status",data.active[def.contract] and "Active" or "Inactive")
            info.Heading.Text="Contract Info"
            info.Effects.Text=contract.description.."\n"..(def.permanent and "Permanent player-bound item. Reusable."
                or "Consumed on use. Cancelling does not return this item.")
            primary.Visible=not data.active[def.contract]
            primary.Text="Acquire Contract"
        else
            metadata("Quantity",item.count,"Stamina","+"..def.restore)
            info.Heading.Text="Item Info"
            info.Effects.Text=""
            primary.Text="Restore "..def.restore.." stamina"
        end
        info.Effects.Visible=info.Effects.Text~=""
        content.Actions.FavoriteButton.Text=item.favorite and "Remove favorite" or "Favorite"
        content.Actions.LockButton.Text=item.locked and "Unlock" or "Lock"
    end

    local function inspectTree(tree,node)
        local owned=data.nodes[tree]
        local contract=data.contracts[tree]
        local def=P.contracts[tree]
        line(def and def.name or tree,"AbilityTitle",32)
        if def then
            line(string.format("Level %d   ·   XP %d / %d   ·   %d local points",contract.level,contract.xp,def.levelXP,contract.points))
            line(def.drawback.." penalty  ·  "..math.max(0,def.penalty-(contract.level-1)*def.relief),"SessionHint")
        end
        if not node then
            if def then
                line(string.format("Starts at −%d max %s. Each contract level reduces the penalty by %d.",def.penalty,def.drawback,def.relief),"Hint",64)
            elseif P.specializations[tree] then
                line("Requires "..P.specializations[tree].." in Basic.","Hint",48)
            else
                line("Spend skill points on the five base attributes.","Hint",48)
            end
            return
        end
        if def then
            line(data.permanent[tree] and "Mastered  ·  reusable Contract unlocked" or
                "Mastery requires level "..def.masteryLevel.." and "..def.masteryNode,"Hint",34)
        end
        if not P.access(data,tree) then
            line(node.id.."   /   "..node.label,"Hint",40)
            line(def and "Use a Contract item to activate this tree." or "Unlock "..P.specializations[tree].." in Basic first.","SessionHint",40)
            return
        end
        local payment=owned[node.id]
        line(node.id.."   /   "..node.label,"Hint",40)
        local dependent,resetBlock
        for _,child in P.trees[tree] do
            if child.requires==node.id and owned[child.id] then dependent=child.id end
        end
        if tree=="Basic" then
            for branch,root in P.specializations do
                if next(data.nodes[branch]) then resetBlock=branch end
                if root==node.id then
                    line("Opens "..branch,"SessionHint")
                    if next(data.nodes[branch]) then dependent=branch end
                end
            end
        end
        if dependent then
            line("Refund "..dependent.." first.","SessionHint")
        elseif payment then
            action("Refund  ·  1 "..payment.." point","Refund",tree,node.id)
        elseif node.requires and not owned[node.requires] then
            line("Unlock "..node.requires.." first.","SessionHint")
        elseif contract and contract.points>0 or data.points>0 then
            action(contract and contract.points>0 and "Buy  ·  1 local point" or "Buy  ·  1 global point","Buy",tree,node.id)
        else
            line("Requires 1 skill point.","SessionHint")
        end
        if resetBlock then
            line("Reset "..resetBlock.." before resetting Basic.","SessionHint",36)
        elseif next(owned) then
            action(confirm=="Reset" and "Confirm reset and refund" or "Reset "..tree,"Reset",tree)
        end
        if def then
            if def.passive and contract.level>=def.passive.level then
                action((data.disabled[tree] and "Enable " or "Disable ")..def.passive.label,"Passive",tree)
            end
        end
    end

    local tree,focused="Basic",nil
    local sorts={"Name","Rarity","Level","Newest"}
    local order=1
    local filters={}
    local expanded=false

    local function matches(item,def)
        local anyType=not (filters.Equipment or filters.Consumables or filters.Contracts)
        return (anyType or filters.Equipment and def.slot or filters.Consumables and def.restore
                or filters.Contracts and def.contract)
            and (not filters.Favorites or item.favorite)
            and (not filters.Equipped or item.slot)
            and (not filters.Locked or item.locked)
    end

    local panel=toolbar.Filters
    local function change()
        selection=nil
        left.CanvasPosition=Vector2.zero
        right.CanvasPosition=Vector2.zero
        feedback.Text=""
        render()
    end
    toolbar.Filter.Activated:Connect(function()
        expanded=not expanded
        render()
    end)
    page.Dismiss.Activated:Connect(function()
        expanded=false
        render()
    end)
    panel.Reset.Activated:Connect(function()
        table.clear(filters)
        change()
    end)
    toolbar.Sort.Activated:Connect(function()
        expanded=false
        order=order%#sorts+1
        change()
    end)
    local switches={}
    for _,row in panel:GetChildren() do
        if row:FindFirstChild("Track") then
            table.insert(switches,row)
            row.Activated:Connect(function()
                filters[row.Name]=not filters[row.Name] or nil
                change()
            end)
        end
    end

    local function dropdown()
        local theme=styles.theme()
        local count=#sorted(filters)
        local caption=count>0 and "Filter  ("..count..")" or "Filter"
        toolbar.Filter.Text=caption..(expanded and "   ▴" or "   ▾")
        toolbar.Filter.BackgroundColor3=(count>0 or expanded) and theme.Action or theme.Control
        toolbar.Sort.Text="Sort · "..sorts[order]
        panel.Visible=expanded
        page.Dismiss.Visible=expanded
        if not expanded then return end
        panel.BackgroundColor3=theme.Tab
        panel.Outline.Color=theme.Outline
        for _,row in switches do
            local on=filters[row.Name]
            local track=row.Track
            track.BackgroundColor3=on and theme.Accent or theme.Background
            track.Knob.BackgroundColor3=on and theme.Background or theme.Muted
            track.Knob.Position=UDim2.fromOffset(on and 19 or 3,3)
        end
    end

    local function tab(key,title,index,selected,callback)
        local button=clone(left,"TreeTab",key,index*(templates.TreeTab.Size.Y.Offset+6),callback)
        button.Text=title
        local theme=styles.theme()
        button.TextColor3=selected and theme.Accent or theme.Text
        button.BackgroundColor3=selected and theme.Action or theme.Control
    end

    local function trees()
        if P.contracts[tree] and not data.active[tree] then tree,focused="Basic",nil end
        local ids={"Basic"}
        for _,id in sorted(P.specializations) do table.insert(ids,id) end
        for _,id in sorted(P.contracts) do
            if data.active[id] then table.insert(ids,id) end
        end
        for i,id in ids do
            local title=P.contracts[id] and P.contracts[id].name or id
            tab(id,title..(P.access(data,id) and "" or "\nLocked"),i-1,id==tree,function()
                pickerOpen=false
                tree,focused,confirm=id,nil,nil
                graph.CanvasPosition=Vector2.zero
                right.CanvasPosition=Vector2.zero
                feedback.Text=""
                render()
            end)
        end
        controls.Picker.Text=(P.contracts[tree] and P.contracts[tree].name or tree).." ▾"
        left.Visible=pickerOpen
        local node=drawTree(clone,data,tree,focused,function(key)
            focused,confirm=key,nil
            feedback.Text=""
            right.CanvasPosition=Vector2.zero
            render()
        end)
        inspectTree(tree,node)
        treeDetailsHeight=y+8
        fitTreeDetails()
    end

    local function contracts()
        local count=0
        for _,id in sorted(P.contracts) do
            if not data.active[id] then continue end
            count+=1
            local def,progress=P.contracts[id],data.contracts[id]
            local card=clone(cards,"ContractCard",id)
            card.LayoutOrder=count
            card.Level.Text="LEVEL "..progress.level.."    /    "..progress.xp.." OF "..def.levelXP.." XP"
            card.Title.Text=def.name
            art.meter(card,progress.xp/def.levelXP)
            card.Description.Text=def.description
            local penalty=math.max(0,def.penalty-(progress.level-1)*def.relief)
            card.Cost.Text=def.cost.." capacity   ·   −"..penalty.." "..def.drawback
            card.Points.Text=progress.points..(progress.points==1 and " local point" or " local points")
            card.Tree.Text="Open skill tree"
            card.Tree.Activated:Connect(function() openTree(id) end)
            card.Cancel.Text=confirm==id and "Confirm cancellation & refund" or "Cancel Contract"
            card.Cancel.Activated:Connect(function()
                request("Cancel",id)
            end)
        end
        if count==0 then clone(cards,"EmptyContracts") end
    end

    local function items()
        dropdown()
        local entries={}
        for key,item in data.items do
            local def=P.items[item.id]
            if matches(item,def) then
                table.insert(entries,key)
            end
        end
        toolbar.Count.Text=#entries==1 and "1 item" or #entries.." items"
        table.sort(entries,function(a,b)
            local x,z=data.items[a],data.items[b]
            if order==2 and x.rarity~=z.rarity then return P.rarities[x.rarity].bonus>P.rarities[z.rarity].bonus end
            if order==3 and x.level~=z.level then return x.level>z.level end
            local first,second=P.items[x.id].name,P.items[z.id].name
            if order~=4 and first~=second then return first<second end
            return tonumber(a:sub(5))>tonumber(b:sub(5))
        end)
        if not table.find(entries,selection) then selection=entries[1] end
        local theme=styles.theme()
        for i,key in entries do
            local item=data.items[key]
            local def=P.items[item.id]
            local kind=def.slot or (def.contract and "Contract" or "Consumable")
            local tint=art.tint(item.rarity)
            local active=key==selection
            local row=clone(left,"ItemRow",key,(i-1)*(templates.ItemRow.Size.Y.Offset+6),function()
                selection=key
                feedback.Text=""
                right.CanvasPosition=Vector2.zero
                render()
            end)
            row.BackgroundColor3=active and theme.Action or theme.Control
            row:FindFirstChild("Selected").Visible=active
            art.glyph(row,kind,tint)
            local title=(item.favorite and "★  " or "")..def.name..(item.count>1 and " ×"..item.count or "")
            row.Title.Text=title
            row.Title.TextColor3=active and theme.Accent or theme.Text
            local meta=item.rarity.."   /   "..kind..(def.slot and item.level>0 and "  +"..item.level or "")
                ..(item.slot and "   ·   Equipped" or "")..(item.locked and "   ·   Locked" or "")
            row.Metadata.Text=meta
            row.Metadata.TextColor3=tint
        end
        if #entries==0 then clone(left,"EmptyItems") end
        content.Visible=selection~=nil
        if expandedKey~=selection then expandedKey=nil end
        if selection then inspectItem(selection) end
    end

    local function attributes(stats)
        left.BackgroundColor3=styles.theme().Tab
        local function stat(name,value)
            local row=clone(left,"Stat",nil,y)
            row.Text=name
            row.Value.Text=tostring(value)
            y+=row.Size.Y.Offset
        end
        clone(left,"AbilityTitle","Title",y).Text="Attributes"
        y+=34
        for _,attr in sorted(P.base) do stat(attr,stats[attr]) end
        clone(left,"SectionTitle","Resources",y).Text="RESOURCES"
        y+=26
        stat("Maximum health",stats.Health)
        stat("Maximum stamina",stats.Stamina)
        stat("Equipment speed bonus",(stats.Speed or 0).."%")
        y=12
        line("Equipped","AbilityTitle",34)
        local equipped={}
        for _,item in data.items do
            if item.slot then equipped[item.slot]=P.items[item.id].name end
        end
        for _,slot in sorted(equipped) do
            line(slot,"SectionTitle",24)
            line(equipped[slot],"SlotLabel",30)
        end
        if not next(equipped) then line("No items equipped.","SessionHint") end
    end

    render=function()
        if not data or not section then return end
        local stats,_,cap,used=P.calculate(data)
        local theme=styles.theme()
        for _,chip in header:GetChildren() do
            if chip:IsA("TextLabel") then chip.Visible=false end
        end
        local function stat(name,caption,ratio)
            local chip=header[name]
            chip.Visible=true
            chip.Text=caption
            chip.BackgroundColor3=theme.Tab
            if ratio then art.meter(chip,ratio) end
        end
        header.Visible=section~="All items"
        if section=="Attributes" then
            stat("Level","LEVEL  "..data.level)
            stat("XP","XP   "..data.xp.." / "..P.levelXP,data.xp/P.levelXP)
        elseif section=="Skill trees" then
            stat("SkillPoints","SKILL POINTS   "..data.points)
        elseif section=="Contracts" then
            stat("Capacity","CAPACITY   "..used.." / "..cap,used/cap)
        end
        for _,obj in generated do obj:Destroy() end
        table.clear(generated)
        if section=="Skill trees" then
            left,right=page.Trees,page.TreeDetails
        elseif section=="Attributes" then
            left,right=page.Attributes,page.Equipment
        else
            left,right=page.Entries,page.Inspection
        end
        for _,column in columns do
            column.Visible=false
            column.ScrollBarImageColor3=theme.Accent
        end
        right.BackgroundColor3=theme.Tab
        y=12
        cards.Visible=section=="Contracts"
        left.Visible=not cards.Visible
        right.Visible=not cards.Visible
        graph.Visible=section=="Skill trees"
        controls.Visible=graph.Visible
        toolbar.Visible=section=="All items"
        page.Dismiss.Visible=false
        if cards.Visible then contracts()
        elseif graph.Visible then trees()
        elseif section=="Attributes" then attributes(stats)
        else items() end
    end

    remote.OnClientEvent:Connect(function(profile,reason)
        data=profile
        feedback.Text=reason or ""
        if page.Visible then render() end
    end)
    remote:FireServer("Sync")
    return function(name,target)
        expanded=false
        pickerOpen=false
        if target then tree=target end
        if name~=section or target then
            for _,column in columns do column.CanvasPosition=Vector2.zero end
            feedback.Text=""
            section,selection,confirm=name,nil,nil
            focused=nil
        end
        render()
    end
end
