-- Two controller diamonds sharing one set of slot data with the list view.
local im=require('imgui')
local combos=require('combos')
local Slot=require('bindingslot')
local pad={}
local colors={
    {0.72,0.78,1,1}, {1,0.79,0.48,1}, {0.43,0.92,0.83,1},
}
local ink={0.95,0.97,1,1}
local muted={0.63,0.71,0.79,1}
local face={
    Triangle={0.38,0.92,0.76,1}, Circle={1,0.50,0.52,1},
    Cross={0.50,0.75,1,1}, Square={1,0.62,0.86,1},
}
local directions={['D-pad Up']={0,-1},['D-pad Right']={1,0},['D-pad Down']={0,1},['D-pad Left']={-1,0}}
local function glyph(draw,name,x,y,r)
    local c=im.GetColorU32(face[name] or ink)
    local dir=directions[name]
    if dir then
        local dx,dy=dir[1]*r,dir[2]*r
        local head={x+dx,y+dy}
        draw:AddLine({x-dx,y-dy},head,c,2)
        draw:AddLine({x-dy,y+dx},head,c,2)
        draw:AddLine({x+dy,y-dx},head,c,2)
    elseif name=='Triangle' then
        draw:AddTriangle({x,y-r},{x+r,y+r},{x-r,y+r},c,1.6)
    elseif name=='Circle' then
        draw:AddCircle({x,y},r,c,16,1.6)
    elseif name=='Cross' then
        draw:AddLine({x-r,y-r},{x+r,y+r},c,1.8)
        draw:AddLine({x+r,y-r},{x-r,y+r},c,1.8)
    elseif name=='Square' then
        draw:AddRect({x-r,y-r},{x+r,y+r},c,1,0,1.6)
    end
end

local function centered(draw,label,x,y,w,color)
    draw:PushClipRect({x,y},{x+w,y+im.GetTextLineHeight()+2},true)
    draw:AddText({x+math.max(0,math.floor((w-im.CalcTextSize(label))*0.5)),y},im.GetColorU32(color),label)
    draw:PopClipRect()
end

local function tile(draw,id,x,y,w,h,line,name,scope,label)
    local col=colors[scope] or muted
    im.SetCursorScreenPos({x,y})
    im.PushStyleColor(ImGuiCol_Button,scope and {0.10,0.16,0.21,1} or {0.15,0.18,0.22,1})
    im.PushStyleColor(ImGuiCol_ButtonHovered,{0.17,0.34,0.38,1})
    im.PushStyleColor(ImGuiCol_ButtonActive,{0.16,0.42,0.43,1})
    local clicked=im.Button('##slot'..id,{w,h})
    im.PopStyleColor(3)
    local hover=im.IsItemHovered()
    draw:AddRect({x,y},{x+w,y+h},im.GetColorU32(hover and ink or col),4,0,1)
    local mark=face[name] or directions[name]
    local gap=mark and line+4 or 0
    if mark then
        local start=x+(w-im.CalcTextSize(name)-gap)*0.5
        glyph(draw,name,start+line/2,y+4+line/2,math.floor(line*0.38))
    end
    centered(draw,name,x+4+gap,y+4,w-8-gap,ink)
    centered(draw,label,x+4,y+line+6,w-8,scope and ink or muted)
    if scope then centered(draw,Slot.names[scope],x+4,y+2*line+7,w-8,col) end
    return clicked,hover
end

function pad.render(job,page,globals,layer,editable,open)
    local visual=gSettings.PaletteView~='List'
    local draw,x,y,w,h,line,positions
    if visual then
        draw=im.GetWindowDrawList()
        x,y=im.GetCursorScreenPos()
        w=math.floor((im.GetContentRegionAvail()-28)/4)
        line=im.GetTextLineHeight()
        h=3*line+11
        positions=combos.ButtonPositions()
    else
        im.TextColored(muted,string.format('%-20s %-10s %s','Button','Set by','Action'))
    end
    for i=1,8 do
        local key=combos.GetButtonAlias(layer,i)
        local binding,scope=Slot.resolve(job,page,globals,key)
        local name=combos.GetButtonLabel(i)
        local entry=binding and (binding.Entries and binding.Entries[1] or binding)
        local label=entry and (entry.Label~='' and entry.Label or entry.ActionType) or 'Empty'
        local adaptive=binding and binding.ActionType=='Adaptive'
        local full=adaptive and 'Adaptive / '..label or label
        local clicked,hover
        if visual then
            local pos=positions[i]
            local side=(pos-1)%4
            local middle=x+(pos>4 and 3*w+21 or w+3)
            local left=middle-w/2+(side==1 and w/2+3 or side==3 and -w/2-3 or 0)
            local top=y+(side==0 and 0 or side==2 and 2 or 1)*(h+5)
            clicked,hover=tile(draw,i,math.floor(left),top,w,h,line,name,scope,adaptive and label..' *' or label)
        else
            local row=string.format('%-20s %-10s %s',name,Slot.names[scope] or '-',full)
            if editable then clicked=im.Selectable(row..'###slot'..i,false)
            else im.TextUnformatted(row) end
            hover=im.IsItemHovered()
        end
        if hover then
            im.BeginTooltip()
            im.TextUnformatted(combos.GetLayerLabel(layer)..' + '..name..'    ('..key..')')
            im.TextUnformatted(full)
            if scope then im.TextUnformatted('Set by '..Slot.names[scope]) end
            if adaptive then
                for n,item in ipairs(binding.Entries) do
                    im.TextUnformatted(n..'. '..(item.Label or item.ActionType))
                end
            end
            im.EndTooltip()
        end
        if editable and clicked then open(i,Slot.new(job,page,globals,key)) end
    end
    if visual then
        im.SetCursorScreenPos({x,y})
        im.Dummy({4*w+28,3*h+10})
    end
end
return pad
