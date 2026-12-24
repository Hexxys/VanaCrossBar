-- Two controller diamonds sharing one set of slot data with the list view.
local im=require('imgui')
local combos=require('combos')
local Slot=require('bindingslot')
local P=require('palettes')
local pad={}
local colors={
    {0.72,0.78,1,1}, {1,0.79,0.48,1}, {0.43,0.92,0.83,1},
}
local ink={0.95,0.97,1,1}
local muted={0.63,0.71,0.79,1}
local icons=require('buttonglyphs')
local gap,between=10,24

local function centered(draw,label,x,y,w,color)
    draw:PushClipRect({x,y},{x+w,y+im.GetTextLineHeight()+2},true)
    draw:AddText({x+math.max(0,math.floor((w-im.CalcTextSize(label))*0.5)),y},im.GetColorU32(color),label)
    draw:PopClipRect()
end

local function tile(draw,style,id,x,y,w,h,line,name,scope,label)
    local col=colors[scope] or muted
    im.SetCursorScreenPos({x,y})
    im.PushStyleColor(ImGuiCol_Button,scope and {0.10,0.16,0.21,1} or {0.15,0.18,0.22,1})
    im.PushStyleColor(ImGuiCol_ButtonHovered,{0.17,0.34,0.38,1})
    im.PushStyleColor(ImGuiCol_ButtonActive,{0.16,0.42,0.43,1})
    local clicked=im.Button('##slot'..id,{w,h})
    im.PopStyleColor(3)
    local hover=im.IsItemHovered()
    draw:AddRect({x,y},{x+w,y+h},im.GetColorU32(hover and ink or col),4,0,1)
    local cy=y+math.floor(line*0.5)+12
    draw:PushClipRect({x+4,y},{x+w-4,y+h},true)
    local caption,inset=icons.header(draw,style,name,math.floor(x+w*0.5),cy,line,w-16)
    if caption then centered(draw,caption,x+8+inset,y+12,w-16-inset,ink) end
    centered(draw,label,x+8,y+line+(scope and 20 or 24),w-16,scope and ink or muted)
    if scope then centered(draw,Slot.names[scope],x+8,y+2*line+23,w-16,col) end
    draw:PopClipRect()
    return clicked,hover
end

local function describe(binding)
    local entry=binding and (binding.Entries and binding.Entries[1] or binding)
    local label=entry and (entry.Label~='' and entry.Label or entry.ActionType) or 'Empty'
    local adaptive=binding and binding.ActionType=='Adaptive'
    return adaptive and 'Adaptive / '..label or label,label,adaptive
end

local function afterRemoval(slot)
    for level=slot.source-1,1,-1 do
        local inherited=slot.layers[level][slot.key]
        if inherited then return describe(inherited)..' ('..Slot.names[level]..')' end
    end
    return 'Empty'
end

-- Capture by value and clone again on each paste. Scope is display
-- metadata populated by the live bar, never part of the copied action.
local function copy(slot,origin,full,cut)
    local value=P.copy(slot.binding)
    value.Scope=nil
    gBindings.copiedBinding={value=value,origin=origin,label=full,cut=cut,when=os.clock()}
end

local function paste(slot,changed)
    local clip=gBindings.copiedBinding
    if not clip then
        im.BeginDisabled(true)
        im.MenuItem('Paste')
        im.EndDisabled()
        return
    end

    local apply
    if slot.source==3 then
        if im.BeginMenu('Paste',true) then
            im.PushTextWrapPos(320)
            im.TextUnformatted('Current    '..describe(slot.binding))
            im.TextUnformatted('New    '..clip.label)
            im.PopTextWrapPos()
            apply=im.MenuItem('Replace binding')
            im.EndMenu()
        end
    else
        apply=im.MenuItem('Paste')
    end
    im.PushTextWrapPos(320)
    im.TextUnformatted((clip.cut and 'Cut    ' or 'Copied    ')..clip.label)
    im.TextUnformatted(clip.origin)
    if slot.source and slot.source~=3 then
        im.TextColored(muted,'Overrides '..Slot.names[slot.source]..' on this palette only')
    end
    im.PopTextWrapPos()

    if apply then
        -- Keep the inherited layer even if the destination currently
        -- resolves to a shared Job or Global action.
        local ok,global=Slot.apply(slot,3,P.copy(clip.value),true)
        if ok then changed(global) end
    end
end

local function actions(slot,combo,full,changed,origin)
    local source=slot.source
    im.TextUnformatted(combo..(source and '    '..Slot.names[source] or ''))
    if source then
        im.PushTextWrapPos(320)
        im.TextUnformatted(full)
        im.PopTextWrapPos()
    end
    im.Separator()
    local edit=im.MenuItem(source and 'Edit...' or 'Bind...')
    local cut=source and im.MenuItem('Cut from '..Slot.names[source])
    local copyOnly=source and im.MenuItem('Copy')
    if cut or copyOnly then copy(slot,origin..' / '..combo,full,cut) end
    paste(slot,changed)
    if not source then return edit end

    im.Separator()
    -- Cut uses the same draft removal and scope tracking as Remove.
    local remove=im.MenuItem('Remove from '..Slot.names[source])
    if cut or remove then
        local ok,global=Slot.apply(slot,source,nil)
        if ok then changed(global) end
    end
    im.PushTextWrapPos(320)
    if slot.binding.ActionType=='Adaptive' then
        im.TextColored(colors[2],'Removes the entire adaptive stack')
    end
    if source==1 then im.TextColored(colors[2],'Shared across all jobs')
    elseif source==2 then im.TextColored(colors[2],'Shared by palettes on this job')
    else im.TextColored(muted,'This palette only') end
    im.TextUnformatted('After removal    '..afterRemoval(slot))
    im.PopTextWrapPos()
    return edit
end

function pad.render(draft,page,editable,open,changed)
    local job,globals,layer=draft.job,draft.globals,draft.layer
    local visual=gSettings.PaletteView~='List'
    local draw,x,y,w,h,line,positions,style,padHeight
    if visual then
        draw=im.GetWindowDrawList()
        x,y=im.GetCursorScreenPos()
        local width,remaining=im.GetContentRegionAvail()
        w=math.floor((width-2*gap-between)/4)
        line=im.GetTextLineHeight()
        h=3*line+30
        -- Center both diamonds together, keeping the first row below the controls
        -- when a short window or a long palette list requires scrolling.
        padHeight=3*h+2*gap
        y=y+math.max(0,math.floor((remaining-padHeight)/2))
        style=icons.style()
        positions=combos.ButtonPositions()
    else
        im.TextColored(muted,string.format('%-20s %-10s %s','Button','Set by','Action'))
    end
    for i=1,8 do
        local key=combos.GetButtonAlias(layer,i)
        local binding,scope=Slot.resolve(job,page,globals,key)
        local name=combos.GetButtonLabel(i)
        local full,label,adaptive=describe(binding)
        local clicked,hover
        if visual then
            local pos=positions[i]
            local side=(pos-1)%4
            local group=x+(pos>4 and 2*w+gap+between or 0)
            local left=group+(side==1 and w+gap or side==3 and 0 or (w+gap)/2)
            local top=y+(side==0 and 0 or side==2 and 2 or 1)*(h+gap)
            clicked,hover=tile(draw,style,i,math.floor(left),top,w,h,line,name,scope,adaptive and label..' *' or label)
        else
            local row=string.format('%-20s %-10s %s',name,Slot.names[scope] or '-',full)
            if editable then clicked=im.Selectable(row..'###slot'..i,false)
            else im.TextUnformatted(row) end
            hover=im.IsItemHovered()
        end
        if editable and im.BeginPopupContextItem('actions##'..key..'/'..page.Name) then
            local slot=Slot.new(job,page,globals,key)
            clicked=actions(slot,combos.GetLayerLabel(layer)..' + '..name,full,changed,
                draft.abbr..' / '..page.Name)
            im.EndPopup()
        elseif hover then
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
        im.Dummy({4*w+2*gap+between,padHeight})
    end
end
return pad
