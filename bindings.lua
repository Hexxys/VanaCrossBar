local P=require('palettes')
local Slot=require('bindingslot')
local context=require('palettecontext')
local bindings={GlobalBindings=T{},JobBindings=P.empty(),blocked=true}
local selection=P.new(bindings.JobBindings)
local exposed={revision=0}
local function sync()
    bindings.ActivePalette,bindings.ActivePaletteIndex=P.find(bindings.JobBindings,selection.active)
end
sync()

-- Serialize only our simple rule data. Binding entries keep their v2 serializer.
local function literal(t)
    if type(t)=='string' then return string.format('%q',t) end
    if type(t)~='table' then return tostring(t) end
    local parts={}
    for k,v in pairs(t) do table.insert(parts,'['..literal(k)..']='..literal(v)) end
    table.sort(parts)
    return '{'..table.concat(parts,',')..'}'
end

local function WriteBinding(writer, depth, hotkey, binding)
    local pad1 = string.rep(' ', depth);
    local pad2 = string.rep(' ', depth + 4);
    local pad3 = string.rep(' ', depth + 8);
    if hotkey then
        writer:write(string.format('%s[%q] = {\n', pad1, hotkey));
    else
        writer:write(pad1 .. '{\n');
    end
    depth = depth + 4;
    writer:write(string.format('%sActionType              = \'%s\',\n', pad2, binding.ActionType));
    if binding.ActionType == 'Adaptive' then
        if binding.FixedDisplay then writer:write(pad2 .. 'FixedDisplay = true,\n'); end
        writer:write(pad2 .. 'Entries = {\n');
        for _,entry in ipairs(binding.Entries) do
            WriteBinding(writer, depth + 4, nil, entry);
        end
        writer:write(pad2 .. '},\n' .. pad1 .. '},\n');
        return;
    end
    if binding.Fallback then
        writer:write(pad2 .. 'Fallback = { ');
        for _,key in ipairs({'Job','Level','Unknown','Missing','Cost','Recast','Buff'}) do
            if binding.Fallback[key] ~= nil then
                writer:write(key .. ' = ' .. (binding.Fallback[key] and 'true' or 'false') .. ', ');
            end
        end
        writer:write('},\n');
    end
    if T{'Ability', 'Pet command', 'Item', 'Spell', 'Trust', 'Weaponskill'}:contains(binding.ActionType) then
        writer:write(string.format('%sId                      = %u,\n', pad2, binding.Id));
    end
    if binding.ActionType == 'Outfit' then
        writer:write(string.format('%sOutfit                  = %q,\n', pad2, binding.Outfit));
    end
    if binding.ActionType == 'Emote' then
        writer:write(string.format('%sEmote                   = %q,\n', pad2, binding.Emote));
    end
    if binding.ActionType == 'Ability' and binding.JugId then
        writer:write(string.format('%sJugId                   = %u,\n', pad2, binding.JugId));
    end
    if binding.ActionType == 'Ability' and binding.RewardFood then
        writer:write(string.format('%sRewardFood              = %s,\n', pad2, literal(binding.RewardFood)));
    end
    if binding.ActionType == 'Item' and binding.EquipFirst then
        writer:write(string.format('%sEquipFirst              = true,\n', pad2));
    end
    writer:write(string.format('%sMacro                   = T{\n', pad2));
    for _,line in ipairs(binding.Macro) do
        writer:write(string.format('%s%q,\n', pad3, line));
    end
    writer:write(string.format('%s},\n', pad2));
    if (binding.CostOverride ~= nil) then
        writer:write(string.format('%sCostOverride            = T{ ', pad2));
        local first = true;
        for _,id in ipairs(binding.CostOverride) do
            if not first then
                writer:write(', ');
            end
            writer:write(tostring(id));
            first = false;
        end
        writer:write(' },\n');
    end
    writer:write(string.format('%sLabel                   = %q,\n', pad2, binding.Label));
    writer:write(string.format('%sImage                   = %q,\n', pad2, binding.Image));
    writer:write(string.format('%sShowCost                = %s,\n', pad2, binding.ShowCost and 'true' or 'false'));
    writer:write(string.format('%sShowCross               = %s,\n', pad2, binding.ShowCross and 'true' or 'false'));
    writer:write(string.format('%sShowFade                = %s,\n', pad2, binding.ShowFade and 'true' or 'false'));
    writer:write(string.format('%sShowRecast              = %s,\n', pad2, binding.ShowRecast and 'true' or 'false'));
    writer:write(string.format('%sShowName                = %s,\n', pad2, binding.ShowName and 'true' or 'false'));
    writer:write(string.format('%sShowTrigger             = %s,\n', pad2, binding.ShowTrigger and 'true' or 'false'));
    writer:write(string.format('%sShowReadyPulse          = %s,\n', pad2, binding.ShowReadyPulse and 'true' or 'false'));
    writer:write(string.format('%sShowSkillchainIcon      = %s,\n', pad2, binding.ShowSkillchainIcon and 'true' or 'false'));
    writer:write(string.format('%sShowSkillchainAnimation = %s,\n', pad2, binding.ShowSkillchainAnimation and 'true' or 'false'));
    writer:write(string.format('%sShowHotkey              = %s,\n', pad2, binding.ShowHotkey and 'true' or 'false'));
    writer:write(string.format('%s},\n', pad1));
end

local function writeGlobals(writer,globals)
    writer:write('return T{\n')
    for hotkey,binding in pairs(globals) do WriteBinding(writer,4,hotkey,binding) end
    writer:write('};')
end

local function writeJob(writer,job)
    writer:write('return T{\n    Switching = '..literal(job.Switching)..',\n    Default = T{\n')
    for hotkey,binding in pairs(job.Default) do WriteBinding(writer,8,hotkey,binding) end
    writer:write('    },\n    Palettes = T{\n')
    for _,palette in ipairs(job.Palettes) do
        writer:write(string.format('        { Name=%q, Cycle=%s, Bindings = T{\n',palette.Name,tostring(palette.Cycle~=false)))
        for hotkey,binding in pairs(palette.Bindings) do WriteBinding(writer,12,hotkey,binding) end
        writer:write('        } },\n')
    end
    writer:write('    },\n};')
end

local function serialize(write,data)
    local chunks={}
    write({write=function(_,s) chunks[#chunks+1]=s end},data)
    return table.concat(chunks)
end

local function save(path,job,globals)
    if bindings.blocked then return false end
    local ok,err=pcall(function()
        local files=require('configfiles')
        assert(path,'No character loaded')
        if job and globals then
            files.replacePair(bindings.GlobalPath,serialize(writeGlobals,globals),path,serialize(writeJob,job))
        elseif job then files.replace(path,serialize(writeJob,job))
        else files.replace(path,serialize(writeGlobals,bindings.GlobalBindings)) end
    end)
    if not ok then Error('Could not save bindings: '..tostring(err)); return false end
    exposed.revision=exposed.revision+1
    return true
end

local function FormatBindings()
    local output = {};
    for hotkey,binding in pairs(bindings.ActivePalette.Bindings) do
        output[hotkey] = binding;
        binding.Scope = 3;
    end

    for hotkey,binding in pairs(bindings.JobBindings.Default) do
        if (output[hotkey] == nil) then
            output[hotkey] = binding;
            binding.Scope = 2;
        end
    end

    for hotkey,binding in pairs(bindings.GlobalBindings) do
        if  (output[hotkey] == nil) then
            output[hotkey] = binding;
            binding.Scope = 1;
        end
    end

    return output;
end

local function ApplyBindings()
    local bindings = FormatBindings();
    if (gSingleDisplay) then
        gSingleDisplay:UpdateBindings(bindings);
    end

    if (gDoubleDisplay) then
        gDoubleDisplay:UpdateBindings(bindings);
    end
end

local function refresh()
    sync()
    ApplyBindings()
end

local function readJob(path)
    if not ashita.fs.exists(path) then return P.empty() end
    local job=LoadFile_s(path)
    if type(job)~='table' or type(job.Default)~='table' or type(job.Palettes)~='table' or #job.Palettes==0 then return end
    for _,page in ipairs(job.Palettes) do
        if type(page.Name)~='string' or type(page.Bindings)~='table' then return end
    end
    P.init(job)
    if not P.validate(job) then return job end
end

function exposed:LoadDefaults(name,id,job,force)
    if not force and bindings.name==name and bindings.id==id and bindings.job==job and not bindings.blocked then
        self.nextRead,self.nextTick=nil,nil
        selection.pending=nil
        return
    end
    if gBindingGUI and gBindingGUI:GetActive() then gBindingGUI:Close() end
    -- The clipboard belongs to the character, independent of job and draft.
    if bindings.id~=id or bindings.name~=name then self.copiedBinding=nil end
    self.revision=self.revision+1
    self.nextRead,self.nextTick,self.ctx=nil,nil,nil
    bindings={JobBindings=P.empty(),GlobalBindings={},blocked=true}
    if name~='' and id>0 and job and job>0 then
        local dir=string.format('%sconfig/addons/%s/%s_%u/bindings/',AshitaCore:GetInstallPath(),addon.name,name,id)
        if not ashita.fs.exists(dir) then ashita.fs.create_directory(dir) end
        local abbr=AshitaCore:GetResourceManager():GetString('jobs.names_abbr',job)
        bindings.dir,bindings.job,bindings.name,bindings.id,bindings.abbr=dir,job,name,id,abbr
        bindings.GlobalPath,bindings.JobPath=dir..'globals.lua',dir..abbr..'.lua'
        local globals={}
        if ashita.fs.exists(bindings.GlobalPath) then globals=LoadFile_s(bindings.GlobalPath) end
        local data=readJob(bindings.JobPath)
        if data and type(globals)=='table' then
            bindings.GlobalBindings,bindings.JobBindings,bindings.blocked=globals,data,false
            if not ashita.fs.exists(bindings.JobPath) then save(bindings.JobPath,data) end
            if not ashita.fs.exists(bindings.GlobalPath) then save(bindings.GlobalPath) end
        else Error('Invalid binding file. Saving disabled until reloaded.') end
    end
    selection=P.new(bindings.JobBindings)
    refresh()
end

local function bind(list,key,value,global)
    local old=list[key]
    list[key]=value
    local ok
    if global then ok=save(bindings.GlobalPath) else ok=save(bindings.JobPath,bindings.JobBindings) end
    if not ok then list[key]=old; return false end
    ApplyBindings()
    return true
end
function exposed:BindGlobal(k,v) return bind(bindings.GlobalBindings,k,v,true) end
function exposed:BindJob(k,v) return bind(bindings.JobBindings.Default,k,v) end
function exposed:BindPalette(k,v) return bind(bindings.ActivePalette.Bindings,k,v) end
function exposed:ProfileTarget()
    if bindings.dir and not bindings.blocked then
        return bindings.name,bindings.id,bindings.job,bindings.abbr
    end
end

function exposed:ProfileFiles(data,active)
    local files={['bindings\\globals.lua']=serialize(writeGlobals,data.globals)}
    for _,abbr in ipairs(P.jobs) do
        -- Stage an empty current job if the destination job is absent.
        local job=data.jobs[abbr] or (abbr==active and P.empty())
        if job then files['bindings\\'..abbr..'.lua']=serialize(writeJob,job) end
    end
    return files
end

function exposed:GetFormattedBindings() return FormatBindings() end
function exposed:Update() ApplyBindings() end
function exposed:Current() return bindings.abbr,selection,bindings.JobBindings,bindings.GlobalBindings end

-- Work on a detached draft. Revision guards protect live edits and job swaps.
function exposed:Draft(abbr)
    if not bindings.dir or bindings.blocked then return end
    local job
    if abbr==bindings.abbr then job=P.copy(bindings.JobBindings)
    elseif abbr:match('^%u%u%u$') then job=readJob(bindings.dir..abbr..'.lua') end
    if job then
        for _,p in ipairs(job.Palettes) do p.original=p.Name end
        return job
    end
end

function exposed:Commit(abbr,draft,revision,globals)
    if not bindings.dir or bindings.blocked or revision~=self.revision or not abbr:match('^%u%u%u$') then return false end
    local job=P.copy(draft)
    local renamed={}
    for _,page in ipairs(job.Palettes) do
        if page.original then renamed[page.original]=page.Name end
        page.original=nil
    end
    local issue=P.validate(job)
    if issue then Error(issue); return false end
    if not save(bindings.dir..abbr..'.lua',job,globals) then return false end
    if globals then bindings.GlobalBindings=globals end
    if abbr==bindings.abbr then
        local old=bindings.JobBindings.Switching
        bindings.JobBindings=job
        local cfg=job.Switching
        local active=renamed[selection.active]
        if active and old.On==cfg.On and (cfg.On or old.Home==cfg.Home) then
            selection.active=active
            selection.last=renamed[selection.last]
            selection.home=renamed[selection.home] or cfg.Home
            selection.pending=nil
        else selection=P.new(job) end
        self.nextRead=nil
        refresh()
    elseif globals then ApplyBindings() end
    return true
end

function exposed:ActiveSlot(key)
    local slot=Slot.new(bindings.JobBindings,bindings.ActivePalette,bindings.GlobalBindings,key)
    slot.revision,slot.page=self.revision,bindings.ActivePalette
    return slot
end

-- Regular Bind Mode saves immediately. A move needs one combined edit so a
-- failed write cannot change either in-memory layer or the active display.
function exposed:SaveSlot(slot,target,value,keep,replace)
    if slot.revision~=self.revision or slot.page~=bindings.ActivePalette then
        Error('Bindings changed. Reopen this button before saving.')
        return false
    end
    if Slot.occupied(slot,target) and not replace then return false end
    if not value or not slot.source or slot.source==target or keep then
        local bindAt=({self.BindGlobal,self.BindJob,self.BindPalette})[target]
        return bindAt(self,slot.key,value)~=false
    end
    local job=self:Draft(bindings.abbr)
    if not job then return false end
    local globals=(slot.source==1 or target==1) and P.copy(bindings.GlobalBindings) or bindings.GlobalBindings
    local draft=Slot.new(job,job.Palettes[bindings.ActivePaletteIndex],globals,slot.key)
    local ok,changed=Slot.apply(draft,target,value,keep,replace)
    return ok and self:Commit(bindings.abbr,job,slot.revision,changed and globals or nil)
end

function exposed:Sample(now)
    if not self.nextRead or now>=self.nextRead then
        self.nextRead=now+0.1
        self.ctx=context.read(bindings.job,bindings.id)
    end
    return self.ctx
end

function exposed:Tick(now,busy)
    if not bindings.JobBindings.Switching.On then return end
    -- Do not commit a cached result just as the player releases a gesture.
    if self.busy and not busy then self.nextRead,self.nextTick=nil,nil end
    self.busy=busy
    if self.nextTick and now<self.nextTick then return end
    self.nextTick=now+0.05
    local ctx=self:Sample(now)
    if P.tick(bindings.JobBindings,selection,ctx,now,busy) then
        refresh()
        if bindings.JobBindings.Switching.Notify then Message('Switched to '..selection.home) end
    end
end

function exposed:GetDisplayText()
    local job=bindings.JobBindings
    local count=#job.Palettes
    local indicator=job.Switching.On and job.Switching.Indicator~=false
    if count==1 and not indicator then return end
    return string.format('%s (%d/%d)%s',selection.active,bindings.ActivePaletteIndex,count,
        indicator and ('  '..selection.mode:upper()) or '')
end

function exposed:Select(name,mode)
    local page=P.find(bindings.JobBindings,name)
    if not page then Error('Unknown palette: '..tostring(name)); return end
    if gBindingGUI and gBindingGUI:GetActive() then Error('Finish editing the binding first.'); return end
    mode=mode or (page.Name==selection.home and 'Auto' or 'Manual')
    if P.set(selection,page.Name,mode) then refresh() end
    if gController then gController:ResetTapChains() end
end

local function cycle(direction)
    local name=P.cycle(bindings.JobBindings,selection,direction)
    if name then exposed:Select(name) end
end
function exposed:NextPalette() cycle(1) end
function exposed:PreviousPalette() cycle(-1) end

function exposed:Control(cmd,arg)
    local cfg=bindings.JobBindings.Switching
    if gBindingGUI and gBindingGUI:GetActive() and cmd~='why' then return Error('Finish editing the binding first.') end
    if cmd=='home' or cmd=='unpin' then self:Select(selection.home,'Auto')
    elseif cmd=='pin' then self:Select(arg or selection.active,'Pinned')
    elseif cmd=='auto' then
        if arg~='on' and arg~='off' then return Error('Use /vcb auto on or off.') end
        local draft=self:Draft(bindings.abbr)
        if draft then draft.Switching.On=arg=='on'; self:Commit(bindings.abbr,draft,self.revision) end
    elseif cmd=='why' then
        if not cfg.On then
            Message('Active palette: '..selection.active..' | Automatic switching is off. Starting palette: '..cfg.Home)
            return
        end
        local info=selection.waiting and 'waiting for context' or 'no matching rule, automatic choice is the starting palette'
        local r=cfg.Rules[selection.rule]
        if r then
            local parts={}
            for _,c in ipairs(r.Conditions) do
                table.insert(parts,P.labels[c.Field]..' '..c.Op..' '..tostring(c.Value))
            end
            info='rule '..selection.rule..' ('..table.concat(parts,r.Any and ' or ' or ' and ')..')'..(selection.waiting and ' waiting' or '')
        end
        local mode=selection.mode=='Pinned' and 'pinned' or selection.mode=='Manual' and 'chosen manually' or 'automatic'
        Message('Active palette: '..selection.active..' ('..mode..') | Automatic choice: '..selection.home..' | '..info..
            (selection.pending and (' | Pending: '..selection.pending) or ''))
    end
end

function exposed:HandleCommand(args)
    local cmd=(args[3] or ''):lower()
    if cmd=='next' then return cycle(1) end
    if cmd=='previous' then return cycle(-1) end
    if cmd=='last' then return self:Select(selection.last) end
    if cmd=='change' then return self:Select(args[4]) end
    if cmd=='list' or cmd=='' then
        for i,p in ipairs(bindings.JobBindings.Palettes) do
            Message(string.format('[%d] %s%s',i,p.Name,p.Name==selection.active and ' - ACTIVE' or ''))
        end
        return
    end
    if cmd~='add' and cmd~='remove' and cmd~='rename' then return self:Select(args[3]) end
    if gBindingGUI:GetActive() then return Error('Finish editing the binding first.') end
    local draft=self:Draft(bindings.abbr)
    if not draft then return end
    local page,i=P.find(draft,args[4])
    if cmd=='add' then
        if not P.validName(draft,args[4]) then return Error('Enter a unique palette name.') end
        table.insert(draft.Palettes,{Name=args[4],Bindings={}})
    elseif not page then return Error('Palette not found.')
    elseif cmd=='rename' then
        if not P.rename(draft,page,args[5]) then return Error('Enter a unique palette name.') end
    else
        local problem=P.inUse(draft,page)
        if problem then return Error(problem) end
        table.remove(draft.Palettes,i)
    end
    if self:Commit(bindings.abbr,draft,self.revision) and cmd=='add' then self:Select(args[4]) end
end

return exposed
