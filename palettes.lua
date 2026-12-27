-- Pure palette selection. The live controller and the simulator use the same rules.
local Beast = require('callbeast')
local P = {}
P.fields = {'Subjob','Level','SubLevel','Engaged','Party','Alliance','Zone','Pet','Avatar'}
P.labels = {Subjob='Subjob',Level='Effective level',SubLevel='Subjob level',Engaged='Engaged',
    Party='Party size',Alliance='Alliance size',Zone='Zone',Pet='Pet present',Avatar='Pet name'}
P.numeric = {Level=true,SubLevel=true,Party=true,Alliance=true}
P.avatars = {'Carbuncle','Ifrit','Shiva','Garuda','Titan','Ramuh','Leviathan','Fenrir','Diabolos',
    'Fire Spirit','Ice Spirit','Air Spirit','Earth Spirit','Thunder Spirit','Water Spirit','Light Spirit','Dark Spirit','Cait Sith','Siren'}
P.jobs = {'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH','GEO','RUN'}
P.templates = {'Match active avatar','Match subjob','Combat','Level sync','Party','Current zone','Pet present','Town and field',
    'Match active familiar','Match familiar family'}

function P.copy(t)
    if type(t)~='table' then return t end
    local result={}
    for k,v in pairs(t) do result[k]=P.copy(v) end
    return setmetatable(result,getmetatable(t))
end

function P.find(job,name)
    for i,p in ipairs(job.Palettes) do
        if name and p.Name:lower()==name:lower() then return p,i end
    end
end

function P.init(job)
    local cfg=job.Switching or {}
    job.Switching=cfg
    cfg.Rules=cfg.Rules or {}
    cfg.Home=P.find(job,cfg.Home) and cfg.Home or job.Palettes[1].Name
    cfg.Delay=math.max(0,math.min(2,tonumber(cfg.Delay) or 0.25))
    return job
end

function P.empty()
    return P.init({Default={},Palettes={{Name='Base',Bindings={}}}})
end

function P.validName(job,name)
    return type(name)=='string' and #name>0 and #name<=40 and not name:find('[%c#"]')
        and not name:match('^%s') and not name:match('%s$') and not P.find(job,name)
end

function P.rename(job,page,name)
    if not P.validName(job,name) then return false end
    local cfg=job.Switching
    if cfg.Home==page.Name then cfg.Home=name end
    for _,rule in ipairs(cfg.Rules) do
        if rule.Target==page.Name then rule.Target=name end
    end
    page.Name=name
    return true
end

function P.inUse(job,page)
    if #job.Palettes==1 or job.Switching.Home==page.Name then return 'Choose another starting palette first.' end
    for i,r in ipairs(job.Switching.Rules) do
        if r.Target==page.Name then return 'Used by rule '..i..'. Change the rule first.' end
    end
end

local function normalize(name)
    return name:lower():gsub('[%s_%-]','')
end

function P.test(c,ctx)
    local a,b=ctx[c.Field],c.Value
    if a==nil or b==nil then return nil end
    if c.Field=='Avatar' then a,b=normalize(a),normalize(b) end
    if c.Op=='<' then return a<b end
    if c.Op=='>' then return a>b end
    if c.Op=='<=' then return a<=b end
    if c.Op=='>=' then return a>=b end
    if c.Op=='is not' then return a~=b end
    return a==b
end

function P.match(r,ctx)
    local unknown=false
    if #r.Conditions==0 then return false end
    for _,c in ipairs(r.Conditions) do
        local v=P.test(c,ctx)
        if v==nil then unknown=true
        elseif r.Any and v then return true
        elseif not r.Any and not v then return false end
    end
    if not unknown then return not r.Any end
end

function P.evaluate(job,ctx)
    local cfg=job.Switching
    for i,r in ipairs(cfg.Rules) do
        if r.Enabled~=false then
            local match=P.match(r,ctx)
            if match==nil then return nil,i end
            if match then
                if not P.find(job,r.Target) then return nil,i end
                return r.Target,i
            end
        end
    end
    return cfg.Home,0
end

function P.validate(job)
    local cfg=job.Switching
    if not P.find(job,cfg.Home) then return 'Choose a starting palette.' end
    for i,r in ipairs(cfg.Rules) do
        if not P.find(job,r.Target) or type(r.Conditions)~='table' or #r.Conditions==0 then
            return 'Rule '..i..' needs a palette and condition.'
        end
        for _,c in ipairs(r.Conditions) do
            local numeric=P.numeric[c.Field]
            local boolean=c.Field=='Engaged' or c.Field=='Pet'
            local valueType=(numeric or c.Field=='Zone') and 'number' or boolean and 'boolean' or 'string'
            local op=c.Op
            if not P.labels[c.Field] or type(c.Value)~=valueType or c.Value==''
                or not (op=='is' or op=='is not' or (numeric and (op=='<' or op=='>' or op=='<=' or op=='>='))) then
                return 'Check the condition in rule '..i..'.'
            end
        end
    end
end

function P.rule(field,value,target,op)
    return {Target=target,Conditions={{Field=field,Value=value,Op=op or 'is'}}}
end

-- Suggestions stay in the editor until explicitly applied.
local towns={
    "Southern San d'Oria","Northern San d'Oria","Port San d'Oria","Chateau d'Oraguille",
    'Bastok Mines','Bastok Markets','Port Bastok','Metalworks',
    'Windurst Waters','Windurst Walls','Port Windurst','Windurst Woods',"Heavens Tower",
    "Ru'Lude Gardens",'Upper Jeuno','Lower Jeuno','Port Jeuno','Selbina','Mhaura','Norg','Kazham',
}

function P.suggest(job,template,ctx,zoneName)
    local rules={}
    if template==9 or template==10 then
        local grouped=template==10
        for _,key in ipairs(grouped and Beast.families or Beast.names) do
            local r={Suggested=key,Conditions={}}
            for _,name in ipairs(grouped and Beast.members[key] or {key}) do
                table.insert(r.Conditions,{Field='Avatar',Op='is',Value=name})
            end
            if #r.Conditions>1 then r.Any=true end
            for _,page in ipairs(job.Palettes) do
                if normalize(page.Name)==normalize(key) then r.Target=page.Name; break end
            end
            table.insert(rules,r)
        end
    elseif template==1 or template==2 then
        local avatar=template==1
        for _,key in ipairs(avatar and P.avatars or P.jobs) do
            local r=P.rule(avatar and 'Avatar' or 'Subjob',key,nil)
            r.Suggested=avatar and key or '/'..key
            for _,p in ipairs(job.Palettes) do
                if normalize(p.Name)==normalize(r.Suggested) or (not avatar and p.Name:upper()==key) then
                    r.Target=p.Name
                    break
                end
            end
            table.insert(rules,r)
        end
    else
        if template==8 then
            local page=P.find(job,'Town')
            local r={Target=page and page.Name,Suggested='Town',Conditions={},Any=true}
            local city={}
            for _,name in ipairs(towns) do city[name:lower()]=true end
            for id=1,511 do
                if city[zoneName(id):lower()] then
                    table.insert(r.Conditions,{Field='Zone',Op='is',Value=id})
                end
            end
            if #r.Conditions>0 then rules[1]=r end
            return rules
        end
        local defaults={{'Engaged',true,'Combat'},{'Level',50,'Low Level','<'},{'Party',1,'Party','>'},
            {'Zone',ctx.Zone or 1,'Town'},{'Pet',true,'Pet'}}
        local d=defaults[template-2]
        local page=P.find(job,d[3])
        local rule=P.rule(d[1],d[2],page and page.Name,d[4])
        rule.Suggested=d[3]
        rules[1]=rule
    end
    return rules
end

function P.new(job)
    return {active=job.Switching.Home, home=job.Switching.Home, mode='Auto'}
end

function P.set(s,name,mode)
    local changed=s.active~=name
    if changed then s.last=s.active end
    s.active,s.mode=name,mode
    return changed
end

-- The editor shows the same route the controller follows.
function P.cycleList(job,home)
    local names={}
    if job.Switching.On then names[1]=home end
    for _,page in ipairs(job.Palettes) do
        if page.Cycle~=false and page.Name~=names[1] then table.insert(names,page.Name) end
    end
    return names
end

function P.cycle(job,s,direction)
    local names=P.cycleList(job,s.home)
    if #names==0 then return end
    for i,name in ipairs(names) do
        if name==s.active then return names[(i-1+direction)%#names+1] end
    end
    return names[direction==1 and 1 or #names]
end

-- The previous Home stays committed through gestures and transient data gaps.
function P.tick(job,s,ctx,now,busy)
    local cfg=job.Switching
    if not cfg.On then return false end
    local name,rule
    if ctx then name,rule=P.evaluate(job,ctx) end
    s.waiting,s.rule=not name,rule
    if not name or name==s.home then s.pending=nil; return false end
    if s.pending~=name then s.pending,s.since=name,now end
    if busy or now-s.since<cfg.Delay then return false end
    s.home,s.pending=name,nil
    if s.mode=='Pinned' then return false end
    return P.set(s,name,'Auto')
end

return P
