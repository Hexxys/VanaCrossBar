-- Small vector icons for the palette preview. The layout owns the bindings.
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

local function cap(draw,style,x,y,r)
    draw:AddCircleFilled({x,y},r,im.GetColorU32(style.cap),24)
    draw:AddCircle({x,y},r,im.GetColorU32(style.rim),24,1.25)
    if style.gloss then
        draw:AddLine({x-r*0.58,y-r*0.63},{x-r*0.26,y-r*0.78},im.GetColorU32(silver),1.4)
    end
end

local function letter(draw,style,name,x,y,r)
    local c=im.GetColorU32(style.letter or xboxLetters[name])
    local t=style.weight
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

local directions={['D-pad Up']={0,-1},['D-pad Right']={1,0},['D-pad Down']={0,1},['D-pad Left']={-1,0}}

-- One PlayStation key, clockwise from its wide outer edge to the
-- inward-facing tip. Rotate the same silhouette around the open center.
local keyShape={
    {-0.22,-1},{0.22,-1},{0.31,-0.96},{0.35,-0.87},{0.33,-0.50},
    {0.06,-0.19},{0,-0.16},{-0.06,-0.19},{-0.33,-0.50},{-0.35,-0.87},{-0.31,-0.96},
}
local inactive={0.43,0.47,0.54,1}
local function splitPad(draw,active,x,y,r)
    local bright,dim=im.GetColorU32(ink),im.GetColorU32(inactive)
    for _,dir in pairs(directions) do
        local dx,dy=dir[1]*r,dir[2]*r
        for _,p in ipairs(keyShape) do
            draw:PathLineTo({x-dy*p[1]-dx*p[2],y+dx*p[1]-dy*p[2]})
        end
        draw:PathFillConvex(dir==active and bright or dim)
    end
end

local function dpad(draw,style,dir,x,y,r)
    if style==styles.dualsense then return splitPad(draw,dir,x,y,r) end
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
    local dx,dy=dir[1],dir[2]
    local u,v=x+dx*r*0.3,y+dy*r*0.3
    draw:AddTriangleFilled({x+dx*r*0.87,y+dy*r*0.87},
        {u-dy*a*0.73,v+dx*a*0.73},{u+dy*a*0.73,v-dx*a*0.73},im.GetColorU32(ink))
end

local face={
    Triangle={0.38,0.92,0.76,1}, Circle={1,0.50,0.52,1},
    Cross={0.50,0.75,1,1}, Square={1,0.62,0.86,1},
}
local function symbol(draw,name,x,y,r)
    local c=im.GetColorU32(face[name] or ink)
    local dir=directions[name]
    if dir then
        local dx,dy=dir[1]*r,dir[2]*r
        local head={x+dx,y+dy}
        draw:AddLine({x-dx,y-dy},head,c,2)
        draw:AddLine({x-dy,y+dx},head,c,2)
        draw:AddLine({x+dy,y-dx},head,c,2)
    elseif name=='Triangle' then
        draw:AddTriangle({x,y-r*1.16},{x+r,y+r*0.62},{x-r,y+r*0.62},c,1.6)
    elseif name=='Circle' then
        draw:AddCircle({x,y},r,c,24,1.6)
    elseif name=='Cross' then
        draw:AddLine({x-r,y-r},{x+r,y+r},c,1.8)
        draw:AddLine({x+r,y-r},{x-r,y+r},c,1.8)
    elseif name=='Square' then
        draw:AddRect({x-r,y-r},{x+r,y+r},c,1,0,1.6)
    end
end

-- Return the caption and the space reserved for its icon. Lettered caps
-- already name the button. All four directions use the same caption format.
function icons.header(draw,style,name,x,y,line,width)
    local r=math.floor(line*0.5)+6
    if style and style~=styles.dualsense and xboxLetters[name] then
        cap(draw,style,x,y,r)
        letter(draw,style,name,x,y,r)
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
        cap(draw,style,cx,y,r)
        local size=(name=='Square' or name=='Cross') and 0.48 or 0.61
        symbol(draw,name,cx,y,r*size)
    else
        symbol(draw,name,cx,y,math.floor(line*0.38))
    end
    return caption,gap
end
return icons
