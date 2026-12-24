-- Shared vector artwork for the palette preview and the live crossbar.
local im=require('imgui')
local icons={}
local ink={0.95,0.97,1,1}
local black={0.045,0.055,0.075,1}
local silver={0.70,0.75,0.82,1}
local xboxLetters={
    A={0.55,0.96,0.32,1}, B={1,0.35,0.33,1},
    X={0.18,0.76,1,1}, Y={1,0.86,0.14,1},
}
local styles={
    dualsense={cap={0.18,0.19,0.23,1},rim=silver},
    xbox={cap=black,rim=silver,weight=2.25,disc=true,gloss=true},
    switchpro={cap={0.23,0.25,0.28,1},rim=silver,letter=ink,weight=1.5,round=1},
    stadia={cap=black,rim=ink,letter=ink,weight=1.7,pill=true},
    steam={cap=black,rim=silver,letter=silver,weight=2.3,round=1.8,gloss=true},
}
function icons.style()
    local layout=gController and gController.Layout
    local name=(layout and layout.Name or gSettings.Controller or ''):lower()
    if name=='xbox' and gSettings.SteamButtonArt then return styles.steam end
    return styles[name]
end

local function cap(draw,style,x,y,r,pressed)
    if pressed then
        -- Keep adjacent held buttons separate even at half HUD scale.
        draw:AddCircleFilled({x,y},r+math.min(1,r*0.15),im.GetColorU32(ink),24)
        return
    end
    draw:AddCircleFilled({x,y},r,im.GetColorU32(style.cap),24)
    draw:AddCircle({x,y},r,im.GetColorU32(style.rim),24,1.25)
    if style.gloss and r>=10 then
        draw:AddLine({x-r*0.58,y-r*0.63},{x-r*0.26,y-r*0.78},im.GetColorU32(silver),1.4)
    end
end

local function letter(draw,style,name,x,y,r,pressed)
    local c=im.GetColorU32(pressed and black or style.letter or xboxLetters[name])
    local t=math.max(1,style.weight*math.min(1,r/11))
    local w,h=r*0.39,r*0.49
    local l,b=x-w,y+h
    local right,top=x+w,y-h
    if name=='A' then
        draw:AddLine({l,b},{x,top},c,t)
        draw:AddLine({x,top},{right,b},c,t)
        draw:AddLine({x-w*0.66,y+h*0.32},{x+w*0.66,y+h*0.32},c,t)
    elseif name=='B' then
        l=x-w*0.76
        draw:AddLine({l,top},{l,b},c,t)
        draw:AddLine({l,top},{x,top},c,t)
        draw:AddLine({l,y},{x,y},c,t)
        draw:AddLine({l,b},{x,b},c,t)
        draw:AddBezierCubic({x,top},{x+w,top},{x+w,y},{x,y},c,t,10)
        draw:AddBezierCubic({x,y},{x+w*1.16,y},{x+w*1.16,b},{x,b},c,t,10)
    elseif name=='X' then
        draw:AddLine({l,top},{right,b},c,t)
        draw:AddLine({right,top},{l,b},c,t)
    else
        draw:AddLine({l,top},{x,y},c,t)
        draw:AddLine({right,top},{x,y},c,t)
        draw:AddLine({x,y},{x,b},c,t)
    end
end

local axes={{0,-1,'Dpad_Up'},{1,0,'Dpad_Right'},{0,1,'Dpad_Down'},{-1,0,'Dpad_Left'}}
local directions={['D-pad Up']=axes[1],['D-pad Right']=axes[2],['D-pad Down']=axes[3],['D-pad Left']=axes[4]}

-- One PlayStation key, clockwise from its wide outer edge to the
-- inward-facing tip. Rotate the same silhouette around the open center.
local keyShape={
    {-0.22,-1},{0.22,-1},{0.31,-0.96},{0.35,-0.87},{0.33,-0.50},
    {0.06,-0.19},{0,-0.16},{-0.06,-0.19},{-0.33,-0.50},{-0.35,-0.87},{-0.31,-0.96},
}
local previewInactive={0.43,0.47,0.54,1}
local hudInactive={0.28,0.29,0.31,1}
local function splitPad(draw,active,x,y,r,held)
    local bright,dim=im.GetColorU32(ink),im.GetColorU32(active and previewInactive or hudInactive)
    for _,dir in ipairs(axes) do
        local dx,dy=dir[1]*r,dir[2]*r
        for _,p in ipairs(keyShape) do
            draw:PathLineTo({x-dy*p[1]-dx*p[2],y+dx*p[1]-dy*p[2]})
        end
        local lit=dir==active or (held and held[dir[3]])
        draw:PathFillConvex(lit and bright or dim)
    end
end

local function dpad(draw,style,dir,x,y,r,held)
    if style==styles.dualsense then return splitPad(draw,dir,x,y,r,held) end
    local a=r*0.36
    local edge=im.GetColorU32(style.rim)
    local fill=im.GetColorU32(style.cap)
    if style.disc then
        draw:AddCircleFilled({x,y},r,fill,24)
        draw:AddCircle({x,y},r,edge,24,1.2)
        r=r*0.89
        fill=im.GetColorU32({0.26,0.29,0.33,1})
    end
    -- A single continuous outline around the two arms of the plus.
    local curve=style.pill and a or style.round or 0
    if not style.disc then
        draw:AddRectFilled({x-r-1,y-a-1},{x+r+1,y+a+1},edge,curve+1,0)
        draw:AddRectFilled({x-a-1,y-r-1},{x+a+1,y+r+1},edge,curve+1,0)
    end
    draw:AddRectFilled({x-r,y-a},{x+r,y+a},fill,curve,0)
    draw:AddRectFilled({x-a,y-r},{x+a,y+r},fill,curve,0)
    -- The editor uses an arrow. The HUD lights the whole held arm.
    if dir then
        local dx,dy=dir[1],dir[2]
        local u,v=x+dx*r*0.3,y+dy*r*0.3
        draw:AddTriangleFilled({x+dx*r*0.87,y+dy*r*0.87},
            {u-dy*a*0.73,v+dx*a*0.73},{u+dy*a*0.73,v-dx*a*0.73},im.GetColorU32(ink))
    elseif held then
        for _,axis in ipairs(axes) do
            if held[axis[3]] then
                local dx,dy=axis[1],axis[2]
                local cx,cy=x+dx*(r+a)/2,y+dy*(r+a)/2
                local w=dx==0 and a or (r-a)/2
                local h=dy==0 and a or (r-a)/2
                draw:AddRectFilled({cx-w,cy-h},{cx+w,cy+h},im.GetColorU32(ink),curve,0)
            end
        end
    end
end

local face={
    Triangle={0.38,0.92,0.76,1}, Circle={1,0.50,0.52,1},
    Cross={0.50,0.75,1,1}, Square={1,0.62,0.86,1},
}
local function symbol(draw,name,x,y,r,pressed)
    local c=im.GetColorU32(pressed and black or face[name] or ink)
    local t=math.max(1,math.min(1.6,r*0.32))
    local dir=directions[name]
    if dir then
        local dx,dy=dir[1]*r,dir[2]*r
        local head={x+dx,y+dy}
        draw:AddLine({x-dx,y-dy},head,c,2)
        draw:AddLine({x-dy,y+dx},head,c,2)
        draw:AddLine({x+dy,y-dx},head,c,2)
    elseif name=='Triangle' then
        draw:AddTriangle({x,y-r*1.16},{x+r,y+r*0.62},{x-r,y+r*0.62},c,t)
    elseif name=='Circle' then
        draw:AddCircle({x,y},r,c,24,t)
    elseif name=='Cross' then
        draw:AddLine({x-r,y-r},{x+r,y+r},c,t+0.2)
        draw:AddLine({x+r,y-r},{x-r,y+r},c,t+0.2)
    elseif name=='Square' then
        draw:AddRect({x-r,y-r},{x+r,y+r},c,1,0,t)
    end
end

local function faceButton(draw,style,name,x,y,r,pressed)
    cap(draw,style,x,y,r,pressed)
    if style==styles.dualsense then
        local size=(name=='Square' or name=='Cross') and 0.48 or 0.61
        symbol(draw,name,x,y,r*size,pressed)
    else
        letter(draw,style,name,x,y,r,pressed)
    end
end

-- Apply pixel adjustments after layout scaling. Both the controller feedback
-- and the original sprite use this position, independent of macro hitboxes.
function icons.hudPosition(object,origin,pos)
    local x,y=origin[1]+object.OffsetX,origin[2]+object.OffsetY
    if object.ControllerGraphic then
        if object.Texture=='Dpad' then
            x,y=x+(gSettings.DpadOffsetX or 0),y+(gSettings.DpadOffsetY or 0)
        elseif object.Texture=='Buttons' then
            x,y=x+(gSettings.ButtonsOffsetX or 0),y+(gSettings.ButtonsOffsetY or 0)
        end
    end
    pos.x,pos.y=x,y
end

-- Only replace centers explicitly marked by a layout. Use the prepared
-- sprite dimensions so scaling and dragging match the surrounding slots.
local faceSlots={'Macro5','Macro6','Macro7','Macro8'}
function icons.hud(object,component,pos,held)
    if not object.ControllerGraphic or not gSettings.ShowControllerFeedback then return false end
    local style=icons.style()
    local defaults=gController.Layout and gController.Layout.Defaults
    if not style or not defaults then return false end
    local draw=im.GetBackgroundDrawList()
    local width=component.Rect.right*component.Scale.x
    local height=component.Rect.bottom*component.Scale.y
    local x,y=pos.x+width/2,pos.y+height/2
    local size=math.min(width,height)
    if object.Texture=='Dpad' then
        dpad(draw,style,nil,x,y,size*0.44,held)
    elseif object.Texture=='Buttons' then
        -- Physical positions come from the hardware layout, even when a
        -- player has assigned a different macro slot to that button.
        local glyphs=style==styles.dualsense and face or xboxLetters
        for _,slot in ipairs(faceSlots) do
            if not glyphs[defaults[slot]] then return false end
        end
        for i,slot in ipairs(faceSlots) do
            local name=defaults[slot]
            local cx=x+axes[i][1]*size*0.315
            local cy=y+axes[i][2]*size*0.315
            faceButton(draw,style,name,cx,cy,size*0.189,held and held[name])
        end
    else
        return false
    end
    return true
end

-- Return the caption and the space reserved for its icon. Lettered caps
-- already name the button. All four directions use the same caption format.
function icons.header(draw,style,name,x,y,line,width)
    local r=math.floor(line*0.5)+6
    if style and style~=styles.dualsense and xboxLetters[name] then
        faceButton(draw,style,name,x,y,r)
        return nil
    end
    if not directions[name] and not face[name] then return name,0 end
    local pad=style and directions[name]
    local fullSize=pad or style==styles.dualsense
    local gap=fullSize and 2*r+7 or line+6
    local caption=name
    if directions[name] and im.CalcTextSize('D-pad Right')+gap>width then
        caption=name:sub(7)
    end
    local cx=math.floor(x-(im.CalcTextSize(caption)+gap)*0.5+(fullSize and r or line/2))
    if pad then
        dpad(draw,style,pad,cx,y,r)
    elseif style==styles.dualsense then
        faceButton(draw,style,name,cx,y,r)
    else
        symbol(draw,name,cx,y,math.floor(line*0.38))
    end
    return caption,gap
end
return icons
