local styles = require(game.ReplicatedStorage.Shared:WaitForChild("AmberStyles"))
local art = {}

function art.meter(parent,ratio)
    parent.Track.BackgroundColor3 = styles.theme().Background
    parent.Track.Fill.Size = UDim2.fromScale(math.clamp(ratio,0,1),1)
end

local colors = {Common="CDD0DA",Uncommon="7AD9AC",Rare="85C7FF",Epic="C7A0FF",
    Legendary="FFBD59",Mythic="FF8795",Unique="73ECEB"}
function art.tint(rarity)
    return Color3.fromHex(colors[rarity] or colors.Common)
end

-- Nine-pixel silhouettes drawn in horizontal runs so they scale with the window.
local glyphs = {
    Feet={"..#####..","..#####..","..#####..","..####...","..#####..","..######.",".########",".##.#####"},
    Back={"...###...","..##.##..",".#######.",".##.#.##.",".##.#.##.","###.#.###","###.#.###","##.###.##"},
    Ring={"...###...","..#####..","...###...","..##.##..",".##...##.",".##...##.","..##.##..","...###..."},
    Consumable={"..#####..","...#.#...","...#.#...","..#...#..",".#######.","#########","#########",".#######.","..#####.."},
    Contract={".#######.","##.....##",".#####.#.",".#.....#.",".####..#.",".#.....#.",".#####.#.",".#....###",".#######."},
}
function art.glyph(parent,kind,color)
    local tile = parent.Emblem
    for _,child in tile:GetChildren() do
        if child.Name == "Ink" then child:Destroy() end
    end
    tile.BackgroundColor3 = styles.theme().Background:Lerp(color,.14)
    for y,row in glyphs[kind] or glyphs.Contract do
        for start,run in row:gmatch("()(#+)") do
            local ink = Instance.new("Frame")
            ink.Name = "Ink"
            ink.BorderSizePixel = 0
            ink.BackgroundColor3 = color
            local pixel = tile.Size.X.Offset / 18
            ink.Position = UDim2.fromOffset((3.5+start)*pixel,(3.5+y)*pixel)
            ink.Size = UDim2.fromOffset(#run*pixel,pixel)
            ink.Parent = tile
        end
    end
end
return art
