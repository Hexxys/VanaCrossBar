local P=require('palettes')
local M={}

local function sample(expected,id)
    local ctx={}
    -- Lazy require: state.player initializes the binding manager at login.
    if not require('adaptive').Context(ctx) or ctx.MainJob~=expected then return end
    local mem=AshitaCore:GetMemoryManager()
    local party,entity=mem:GetParty(),mem:GetEntity()
    local me=party:GetMemberTargetIndex(0)
    if not entity or me==0 or entity:GetServerId(me)~=id then return end
    ctx.Level,ctx.SubLevel=ctx.MainJobLevel,ctx.SubJobLevel
    ctx.Subjob=ctx.SubJob==0 and 'None' or P.jobs[ctx.SubJob]
    local zone=party:GetMemberZone(0)
    if zone and zone>0 then ctx.Zone=zone end
    local status=entity:GetStatus(me)
    if status==0 or status==1 or status==33 then ctx.Engaged=status==1 end
    local count,all=0,0
    for i=0,17 do
        if party:GetMemberIsActive(i)==1 then
            if party:GetMemberServerId(i)==0 then count=nil; break end
            all=all+1
            if i<6 then count=count+1 end
        end
    end
    if count and count>0 and party:GetMemberIsActive(0)==1 then ctx.Party,ctx.Alliance=count,all end
    local index=entity:GetPetTargetIndex(me)
    if index==0 then
        ctx.Pet,ctx.Avatar=false,''
    elseif index and index>0 and index<0x900 and (entity:GetServerId(index) or 0)>0 and (entity:GetHPPercent(index) or 0)>0 then
        ctx.Pet=true
        local name=entity:GetName(index)
        if name and name~='' then ctx.Avatar=name end
    end
    return ctx
end

function M.read(job,id)
    local ok,ctx=pcall(sample,job,id)
    if ok then return ctx end
    if not M.warned then
        M.warned=true
        Error('Waiting for palette data: '..tostring(ctx))
    end
end
return M
