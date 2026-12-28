-- A portable profile contains data only. File names, destinations and Lua
-- writers are always supplied locally, never by the selected JSON document.
local P=require('palettes')
local fs=require('configfiles')
local json=require('json')
local M={}
local limit=8*1024*1024
local known,managed={},{['settings.lua']=true,['bindings\\globals.lua']=true}
for _,abbr in ipairs(P.jobs) do
    known[abbr]=true
    managed['bindings\\'..abbr:lower()..'.lua']=true
end

function M.root()
    return AshitaCore:GetInstallPath():gsub('/','\\'):gsub('\\+$','')..'\\config\\addons\\'..addon.name
end

function M.target()
    local name,id,job,abbr=gBindings:ProfileTarget()
    if not name or not name:match('^%a+$') or not known[abbr] then return end
    local folder=name..'_'..id
    local path=M.root()..'\\'..folder
    local current=settings.settings_path():gsub('/','\\'):gsub('\\+','\\'):gsub('\\$','')
    if path:lower()~=current:lower() then return end
    return {folder=folder,path=path,name=name,id=id,job=job,abbr=abbr,revision=gBindings.revision}
end

local function checkTarget(target)
    local now=M.target()
    assert(now and now.path==target.path and now.revision==target.revision,
        'Character or bindings changed. Open the profile again.')
end

local function array(t)
    assert(type(t)=='table','Expected a list.')
    local n=0
    for k in pairs(t) do
        assert(type(k)=='number' and k>=1 and k<=#t and k%1==0,'Invalid list index.')
        n=n+1
    end
    assert(n==#t,'Incomplete list.')
    return n
end

local function number(v,min,max)
    return type(v)=='number' and v>=min and v<=max
end

local function stringValue(v)
    return type(v)=='string' and not v:find('%z')
end

local function checkSettings(s,defaults)
    assert(type(s)=='table' and s.Version==2.21,'Unsupported VanaCrossBar settings.')
    for k,v in pairs(defaults) do
        -- UpdateSettings removes this legacy flag on first login.
        if k~='SwapToSingleDisplay' then
            assert(type(s[k])==type(v),'Missing or invalid setting: '..k)
        end
    end
    for k,v in pairs(s) do
        if k=='SinglePosition' or k=='DoublePosition' then
            assert(array(v)==2 and number(v[1],-100000,100000) and number(v[2],-100000,100000),'Invalid HUD position.')
        elseif k=='Controls' then
            for layout,map in pairs(v) do
                assert(type(layout)=='string' and type(map)=='table','Invalid button map.')
                for action,key in pairs(map) do
                    assert(type(action)=='string' and stringValue(key),'Invalid controller button.')
                end
            end
        else
            assert(type(k)=='string' and k:match('^%u%w*$') and
                (type(v)=='boolean' or number(v,-100000,100000) or stringValue(v)),'Invalid setting.')
        end
    end
    assert(type(s.Controls)=='table' and type(s.Controls[s.Controller])=='table'
        and number(s.MaxTapLayers,1,99) and number(s.MaxComboLayers,1,99)
        and number(s.SingleScale,0.5,3) and number(s.DoubleScale,0.5,3),'Invalid controls, layers or scale.')
    for _,key in ipairs({'SingleLayout','DoubleLayout','Controller'}) do
        local name=s[key]
        local folder=key=='Controller' and 'controllers/' or 'layouts/'
        assert(stringValue(name) and name:match('^[%w_ %-]+$') and GetResourcePath(folder..name),
            'Missing or invalid '..key..'. Install the matching resource first.')
    end
end

local resources={Item=true,Ability=true,['Pet command']=true,Spell=true,Trust=true,Weaponskill=true}
local function action(b,nested)
    assert(type(b)=='table','Invalid action.')
    local kind=b.ActionType
    b.Scope=nil
    if kind=='Adaptive' then
        assert(not nested and array(b.Entries)>0 and (b.FixedDisplay==nil or type(b.FixedDisplay)=='boolean'),
            'Invalid adaptive binding.')
        for _,child in ipairs(b.Entries) do action(child,true) end
        return
    end
    assert(kind=='Command' or kind=='Macro' or kind=='Empty' or kind=='Emote' or kind=='Outfit' or resources[kind],'Unsupported action type.')
    if kind=='Pet command' then
        local Pet=require('petcommands')
        assert(number(b.Id,0,0x600) and b.Id%1==0 and Pet.jobFor(b.Id),
            'Invalid pet command.')
    end
    if kind=='Emote' then assert(require('vcbemotes').index[b.Emote], 'Unknown emote.') end
    if resources[kind] then assert(number(b.Id,0,65535) and b.Id%1==0,'Invalid action ID.') end
    assert(stringValue(b.Label) and stringValue(b.Image),'Invalid label or icon.')
    assert(not b.Image:find('^[/\\]') and not b.Image:find('%.%.[/\\]') and
        (not b.Image:find(':') or b.Image:match('^ITEM:%d+$') or b.Image:match('^STATUS:%d+$')),
        'Use a relative icon path before transferring bindings.')
    array(b.Macro)
    if kind=='Outfit' or b.Outfit~=nil then
        assert(kind=='Outfit' and require('wardrobe').valid(b.Outfit) and #b.Macro==0
            and not b.CostOverride and not b.EquipFirst,'Invalid outfit binding.')
    end
    if b.JugId ~= nil then
        local Beast = require('callbeast')
        assert(kind=='Ability' and b.Id==Beast.ability and Beast.byId[b.JugId]
            and #b.Macro==0 and not b.CostOverride, 'Invalid Call Beast binding.')
    end
    for _,line in ipairs(b.Macro) do assert(stringValue(line),'Invalid macro text.') end
    if b.RewardFood ~= nil then
        local Ammo = require('petammo')
        assert(kind=='Ability' and b.Id==Ammo.reward and Ammo.valid(b.Id,b.RewardFood)
            and #b.Macro==0 and not b.CostOverride, 'Invalid Reward binding.')
    end
    if b.CostOverride then
        array(b.CostOverride)
        for _,id in ipairs(b.CostOverride) do assert(number(id,0,65535) and id%1==0,'Invalid item cost.') end
    end
    for k,v in pairs(b) do
        if type(k)=='string' and (k:match('^Show') or k=='EquipFirst') then
            assert(type(v)=='boolean','Invalid binding option.')
        end
    end
    if b.Fallback then
        for _,flag in pairs(b.Fallback) do assert(type(flag)=='boolean','Invalid fallback option.') end
    end
end

local prefixes={LT=true,RT=true,LTRT=true,RTLT=true}
local function bindings(list)
    local count=0
    for key,b in pairs(list) do
        local prefix,taps=key:match('^(%u+)(%d*):[1-8]$')
        assert(prefixes[prefix] and (taps=='' or number(tonumber(taps),2,99)),'Unknown button combination.')
        action(b,false)
        count=count+1
    end
    return count
end

local function validate(data)
    assert(type(data)=='table' and data.format=='VanaCrossBar' and data.version==1,
        'Choose a VanaCrossBar profile in .vcb.json format.')
    checkSettings(data.settings,gInitializer.SettingsDefaults)
    local summary={jobs={},palettes=0,bindings=bindings(data.globals)}
    for abbr,job in pairs(data.jobs) do
        assert(known[abbr] and array(job.Palettes)>0,'Invalid job or missing palette.')
        summary.bindings=summary.bindings+bindings(job.Default)
        local names={}
        for _,page in ipairs(job.Palettes) do
            assert(stringValue(page.Name) and page.Name~='' and not names[page.Name:lower()],'Invalid palette name.')
            names[page.Name:lower()]=true
            page.original=nil
            summary.palettes=summary.palettes+1
            summary.bindings=summary.bindings+bindings(page.Bindings)
        end
        local cfg=job.Switching
        assert(type(cfg)=='table' and P.find(job,cfg.Home) and number(cfg.Delay,0,2),'Invalid starting palette or delay.')
        array(cfg.Rules)
        for _,rule in ipairs(cfg.Rules) do array(rule.Conditions) end
        local issue=P.validate(job)
        assert(not issue,issue)
        table.insert(summary.jobs,abbr)
    end
    table.sort(summary.jobs)
    assert(#summary.jobs>0,'The file has no jobs.')
    return summary
end

local function snapshot(target)
    local _,_,_,globals=gBindings:Current()
    local data={format='VanaCrossBar',version=1,settings=P.copy(gSettings),globals=P.copy(globals),jobs={}}
    for _,abbr in ipairs(P.jobs) do
        if ashita.fs.exists(target.path..'\\bindings\\'..abbr..'.lua') then
            data.jobs[abbr]=assert(gBindings:Draft(abbr),'Cannot export invalid job file: '..abbr)
        end
    end
    return data
end

local function unique(folder,stem,suffix)
    local path=folder..'\\'..stem
    for i=0,999 do
        local candidate=path..(i>0 and '-'..i or '')..suffix
        if not ashita.fs.exists(candidate) and not ashita.fs.exists(candidate..'.pending') then return candidate end
    end
    error('Choose another folder.')
end

function M.export(target,folder)
    checkTarget(target)
    local data=snapshot(target)
    local info=validate(data)
    local bytes=json.encode(data)
    assert(#bytes<=limit,'Profile exceeds 8 MiB.')
    local path=unique(folder,os.date('VanaCrossBar-%Y%m%d-%H%M%S'),'.vcb.json')
    fs.writeNew(path,bytes)
    assert(fs.read(path,limit)==bytes,'Export verification failed.')
    return path,info
end

local function preview(target,data)
    local info=validate(data)
    info.target,info.data,info.cleared=target,data,{}
    for _,abbr in ipairs(P.jobs) do
        if not data.jobs[abbr] and ashita.fs.exists(target.path..'\\bindings\\'..abbr..'.lua') then
            table.insert(info.cleared,abbr)
        end
    end
    return info
end

function M.review(target,path)
    checkTarget(target)
    assert(path:lower():match('%.vcb%.json$'),'Select a .vcb.json file.')
    local info=preview(target,json.decode(fs.read(path,limit)))
    info.path=path
    return info
end

-- Enumerate only complete character folders. Keep the name and server ID
-- together because remaking a character leaves its old profile on disk.
local function inventory(path)
    local settingsFile,dir
    for _,entry in ipairs(fs.list(path)) do
        local name=entry.name:lower()
        if name=='settings.lua' then settingsFile=not entry.dir and not entry.link
        elseif name=='bindings' then dir=entry.dir and not entry.link end
    end
    if not settingsFile or not dir then return end
    local jobs,globals={}
    for _,entry in ipairs(fs.list(path..'\\bindings')) do
        local name=entry.name:lower()
        if managed['bindings\\'..name] then
            assert(not entry.dir and not entry.link,'Invalid binding file: '..name)
            if name=='globals.lua' then globals=true
            else jobs[#jobs+1]=name:sub(1,3):upper() end
        end
    end
    if globals and #jobs>0 then table.sort(jobs);return jobs end
end

function M.characters(target)
    checkTarget(target)
    local list={}
    for _,entry in ipairs(fs.list(M.root())) do
        local name,id=entry.name:match('^(%a+)_(%d+)$')
        if entry.dir and not entry.link and name and tonumber(id)>0 and tonumber(id)~=target.id then
            local ok,jobs=pcall(inventory,M.root()..'\\'..entry.name)
            if ok and jobs then
                list[#list+1]={folder=entry.name,name=name,id=id,jobs=jobs}
            end
        end
    end
    table.sort(list,function(a,b)
        if a.name==b.name then return tonumber(a.id)>tonumber(b.id) end
        return a.name<b.name
    end)
    return list
end

function M.reviewCharacter(target,folder)
    -- Resolve a fresh, enumerated folder rather than accepting a path from the UI.
    local source
    for _,candidate in ipairs(M.characters(target)) do
        if candidate.folder==folder then source=candidate;break end
    end
    assert(source,'Source unavailable. Refresh the character list.')
    local parse=require('profiledata')
    local remaining=limit
    local function read(file)
        local bytes=fs.read(M.root()..'\\'..source.folder..'\\'..file,remaining)
        remaining=remaining-#bytes
        local ok,data=pcall(parse,bytes)
        assert(ok,'Cannot read '..file..'. Only saved settings and binding data are supported.')
        return data
    end
    local s=read('settings.lua')
    assert(number(s.Version,2,2.21),'Unsupported character settings. Load the source character first.')
    for key,default in pairs(gInitializer.SettingsDefaults) do
        if s[key]==nil then s[key]=P.copy(default) end
    end
    require('settingsschema')(s,gInitializer.SettingsDefaults)
    local data={format='VanaCrossBar',version=1,settings=s,globals=read('bindings\\globals.lua'),jobs={}}
    for _,abbr in ipairs(source.jobs) do
        local job=read('bindings\\'..abbr..'.lua')
        if not job.Switching then P.init(job) end
        data.jobs[abbr]=job
    end
    local info=preview(target,data)
    info.source=source
    return info
end

local function settingsFile(s)
    local parents,values=settings.process(s,'settings')
    local lines={"require('common');","local settings = T{};"}
    for _,name in ipairs(parents) do table.insert(lines,name..' = T{};') end
    table.insert(lines,values)
    table.insert(lines,'return settings;\n')
    return table.concat(lines,'\n')
end

-- Ashita can fall back to defaults even when reload itself reports success.
-- Compare the imported fields while allowing defaults added by the host.
local function matches(expected,actual)
    if type(expected)~='table' then return expected==actual end
    if type(actual)~='table' then return false end
    for key,value in pairs(expected) do
        if not matches(value,actual[key]) then return false end
    end
    return true
end

function M.install(info)
    local t=info.target
    checkTarget(t)
    -- Install the reviewed in-memory snapshot, even if the file changed meanwhile.
    validate(info.data)
    local files=gBindings:ProfileFiles(info.data,t.abbr)
    files['settings.lua']=settingsFile(info.data.settings)
    local folder=M.root()..'\\backups'
    if not ashita.fs.exists(folder) then assert(ashita.fs.create_directory(folder),'Cannot create backup folder.') end
    local backup=unique(folder,t.folder..os.date('-%Y%m%d-%H%M%S'),'')
    fs.install(t.path,backup,managed,files,function(restoring)
        assert(settings.reload(),'Cannot reload settings.')
        if not restoring then
            assert(matches(info.data.settings,gSettings),'Ashita did not apply all settings.')
        end
        assert(gSingleDisplay.Valid and gDoubleDisplay.Valid and gController.Layout
            and gController.Layout.Name==gSettings.Controller,'Cannot load controller or layout.')
        gBindings:LoadDefaults(t.name,t.id,t.job,true)
        assert(gBindings:ProfileTarget(),'Cannot reload bindings.')
        gBindings.copiedBinding=nil
    end)
    return backup
end
return M
