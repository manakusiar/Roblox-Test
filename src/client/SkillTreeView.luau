local input=game:GetService("UserInputService")
local shared=game.ReplicatedStorage.Shared
local P=require(shared.Progression)
local styles=require(shared.AmberStyles)
local icons=require(script.Parent.NavigationIcons)

local function drawHexagon(parent,width,color,zIndex)
    -- Three centered rectangles overlap to form a regular hexagon.
    for angle=0,120,60 do
        local face=Instance.new("Frame")
        face.Name="HexagonFace"
        face.AnchorPoint=Vector2.new(.5,.5)
        face.Position=UDim2.fromScale(.5,.5)
        face.Size=UDim2.fromOffset(width/2,width*math.sqrt(3)/2)
        face.Rotation=angle
        face.BackgroundColor3=color
        face.BorderSizePixel=0
        face.ZIndex=zIndex
        face.Parent=parent
    end
end

local function styleHexNode(button,accent)
    button.Size=UDim2.fromOffset(92,80)
    button.BackgroundTransparency=1
    button.AutoButtonColor=false
    button.Marker.Visible=false
    button.Cost.Visible=false

    if button.Outline.Enabled then
        drawHexagon(button,92,accent,2)
        button.Outline.Enabled=false
    end
    drawHexagon(button,88,button.BackgroundColor3,3)

    local title=button.Title
    title.AnchorPoint=Vector2.new(.5,.5)
    title.Position=UDim2.fromScale(.5,.5)
    title.Size=UDim2.fromOffset(60,38)
    title.ZIndex=4
    title.TextXAlignment=Enum.TextXAlignment.Center
    title.TextYAlignment=Enum.TextYAlignment.Center
    title.TextWrapped=true
    title.TextScaled=true

    local textSize=Instance.new("UITextSizeConstraint")
    textSize.MaxTextSize=15
    textSize.Parent=title
end

local function styleStatNode(button,attribute,amount,color)
    button.Size=UDim2.fromOffset(60,60)
    button.BackgroundTransparency=1
    button.AutoButtonColor=false
    button.Title.Visible=false

    local diamond=button.Marker
    diamond.AnchorPoint=Vector2.new(.5,.5)
    diamond.Position=UDim2.fromScale(.5,.5)
    diamond.Size=UDim2.fromOffset(42,42)
    diamond.BackgroundColor3=button.BackgroundColor3
    button.Outline.Parent=diamond

    local icon=Instance.new("Frame")
    icon.Name="AttributeIcon"
    icon.AnchorPoint=Vector2.new(.5,.5)
    icon.Position=UDim2.fromScale(.5,.5)
    icon.Size=UDim2.fromOffset(22,22)
    icon.BackgroundTransparency=1
    icon.ZIndex=diamond.ZIndex+1
    icons.badge(icon,attribute,color,0)
    icon.Parent=button

    local label=button.Cost
    label.Position=UDim2.new(0,0,1,2)
    label.Size=UDim2.new(1,0,0,20)
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.TextColor3=color
    label.Text=string.format("%+g",amount)
end

return function(graph,controls)
    local world=graph.World
    local zoom=world.Zoom
    local details=graph.Parent.TreeDetails
    local windowScale=graph:FindFirstAncestor("MenuWindow").DisplayScale
    local pan=Vector2.zero
    local currentTree
    local cameraZoom=1
    local contacts={}
    local dragged=false
    local suppressUntil=0
    local function apply()
        world.Position=UDim2.new(.5,pan.X,.5,pan.Y)
        zoom.Scale=cameraZoom
    end
    local function center()
        cameraZoom=.9
        pan=Vector2.zero
        apply()
    end
    local function zoomAt(factor,from,to)
        local old=cameraZoom
        cameraZoom=math.clamp(old*factor,.45,1.8)
        pan=to-(from-pan)*(cameraZoom/old)
        apply()
    end
    controls.Center.Activated:Connect(center)
    controls.Plus.Activated:Connect(function() zoomAt(1.2,Vector2.zero,Vector2.zero) end)
    controls.Minus.Activated:Connect(function() zoomAt(1/1.2,Vector2.zero,Vector2.zero) end)
    local function point(event)
        return (Vector2.new(event.Position.X,event.Position.Y)-graph.AbsolutePosition-graph.AbsoluteSize/2)/windowScale.Scale
    end
    local function overGraph(event)
        if not graph.Visible or not graph.Parent.Visible or not graph:FindFirstAncestor("MenuBackdrop").Visible or graph.Parent.Trees.Visible then return false end
        local detailPoint=Vector2.new(event.Position.X,event.Position.Y)-details.AbsolutePosition
        if details.Visible and detailPoint.X>=0 and detailPoint.X<details.AbsoluteSize.X
            and detailPoint.Y>=0 and detailPoint.Y<details.AbsoluteSize.Y then
            return false
        end
        local p=point(event)*windowScale.Scale
        return math.abs(p.X)<graph.AbsoluteSize.X/2 and math.abs(p.Y)<graph.AbsoluteSize.Y/2
    end
    input.InputBegan:Connect(function(event)
        if overGraph(event) and (event.UserInputType==Enum.UserInputType.Touch or event.UserInputType==Enum.UserInputType.MouseButton1) then
            if not next(contacts) then dragged=false end
            contacts[event]={position=point(event),origin=point(event)}
        end
    end)
    input.InputChanged:Connect(function(event)
        if event.UserInputType==Enum.UserInputType.MouseWheel and overGraph(event) then
            local p=point(event)
            zoomAt(1.18^event.Position.Z,p,p)
            return
        end
        local key=event
        if event.UserInputType==Enum.UserInputType.MouseMovement then key=next(contacts) end
        local contact=contacts[key]
        if not contact or (key~=event and key.UserInputType~=Enum.UserInputType.MouseButton1) then return end
        local p=point(event)
        local previous=contact.position
        local other
        for id,touch in contacts do if id~=key then other=touch.position break end end
        if other then
            dragged=true
            zoomAt((p-other).Magnitude/math.max(1,(previous-other).Magnitude),(other+previous)/2,(other+p)/2)
        elseif dragged or (p-contact.origin).Magnitude>5 then
            dragged=true
            pan+=p-previous
            apply()
        else
            return
        end
        contact.position=p
    end)
    input.InputEnded:Connect(function(event)
        if contacts[event] and dragged then suppressUntil=os.clock()+.12 end
        contacts[event]=nil
    end)

    return function(clone,data,tree,focus,selectNode)
        if tree~=currentTree then center() currentTree=tree end
        local theme=styles.theme()
        local owned=data.nodes[tree]
        local nodes=P.trees[tree]
        local positions={Root=Vector2.zero}
        local selected
        local function addButton(id,name,position,color,isRoot)
            local button=clone(world,isRoot and "TreeRoot" or "SkillNode",id,nil,function()
                if not (next(contacts) and dragged) and os.clock()>suppressUntil then selectNode(id) end
            end)
            button.Position=UDim2.fromOffset(position.X,position.Y)
            button.Title.Text=name
            button.Marker.BackgroundColor3=color
            button.Connector.Visible=false
            button.Title.TextColor3=color
            button.Outline.Enabled=id==(focus or "Root")
            button.BackgroundColor3=button.Outline.Enabled and theme.Action or theme.Control
            button.ZIndex=2
            return button
        end
        local contract=P.contracts[tree]
        local root=addButton("Root",contract and contract.name or tree,Vector2.zero,theme.Accent,true)
        styleHexNode(root,theme.Accent)
        for _,node in nodes do
            local pos=Vector2.new(node.x,node.y)
            positions[node.id]=pos
            local start=positions[node.requires or "Root"]
            local delta=pos-start
            local wire=clone(world,"Branch")
            wire.AnchorPoint=Vector2.new(.5,.5)
            wire.Position=UDim2.fromOffset((pos.X+start.X)/2,(pos.Y+start.Y)/2)
            wire.Size=UDim2.fromOffset(delta.Magnitude,2)
            wire.Rotation=math.deg(math.atan2(delta.Y,delta.X))
            local ready=P.access(data,tree) and (not node.requires or owned[node.requires])
            wire.BackgroundColor3=owned[node.id] and theme.Accent or theme.Divider
            local color=owned[node.id] and theme.Accent or ready and theme.Text or theme.Muted
            local button=addButton(node.id,node.ability and require(shared.Abilities).Get(node.ability).Name or node.id,
                pos,color,false)
            local attribute,amount=next(node.stats or {})
            if not node.ability and attribute and P.base[attribute] and not next(node.stats,attribute) then
                styleStatNode(button,attribute,amount,color)
            else
                styleHexNode(button,theme.Accent)
            end
            if focus==node.id then selected=node end
        end
        return selected
    end
end
