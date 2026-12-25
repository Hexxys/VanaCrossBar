local im=require('imgui')
local P=require('palettes')
local combos=require('combos')
local buttons=require('palettebuttons')
local M={}
local mint={0.42,0.93,0.82,1}
local quiet={0.69,0.78,0.84,1}
local amber={1,0.76,0.42,1}
local function title(s) im.TextColored(mint,s) end
local function text(s) im.TextUnformatted(s) end
local function wrapped(s)
    im.PushTextWrapPos(0)
    text(s)
    im.PopTextWrapPos()
end
local function line() im.SameLine() end
local function sep() im.Separator() end
-- After a widget ImGui has already moved the cursor to the next row.
local function inlineIfFits(width)
    local remaining=im.GetCursorScreenPos()+im.GetContentRegionAvail()-im.GetItemRectMax()
    if remaining>=width+10 then line() end
end
local function button(name,disabled)
    im.BeginDisabled(not not disabled)
    local click=im.Button(name)
    im.EndDisabled()
    return click and not disabled
end
local function toggle(label,t,key,default)
    local checked=t[key]
    if checked==nil then checked=default end
    if im.Checkbox(label,{not not checked}) then t[key]=not checked; return true end
end
local function combo(id,value,choices,w)
    im.SetNextItemWidth(w or 140)
    if im.BeginCombo('##'..id,tostring(value or 'Choose...')) then
        local picked
        for _,v in ipairs(choices) do
            if im.Selectable(tostring(v),v==value) then picked=v end
        end
        im.EndCombo()
        return picked
    end
end
local function names(job)
    local list={}
    for _,page in ipairs(job.Palettes) do list[#list+1]=page.Name end
    return list
end
local function number(id,value,min,max,w)
    local n={value}
    im.SetNextItemWidth(w or 120)
    if im.InputInt('##'..id,n,1,5) then return math.max(min,math.min(max,n[1])) end
end
local d
local function dirty()
    d.dirty=true
    d.notice=nil
end
local function bindingChanged(globalsChanged)
    if globalsChanged then d.globalsDirty=true end
    dirty()
end
local function load(job)
    local current,s,_,globals=gBindings:Current()
    local draft=gBindings:Draft(job)
    d={abbr=job,job=draft,globals=P.copy(globals),revision=gBindings.revision,layer=1,index=1,rule=1,
        name={''},filter={''},template=job=='SMN' and 1 or job=='BST' and 10 or 2}
    if not draft then return end
    if current==job then d.index=select(2,P.find(draft,s.active)) or 1 end
end
local function move(list,from,to)
    if to<1 or to>#list or from==to then return from end
    table.insert(list,to,table.remove(list,from))
    dirty()
    return to
end

-- Hold the handle to move a row. Both the line and the final index use the
-- same remove-then-insert semantics as the adaptive binding editor.
local function ordered(id,items,selected,label,rows)
    local target,x,y,w,bottom
    local height=math.min(#items,rows)*im.GetFrameHeightWithSpacing()+22
    im.BeginChild(id,{0,height},ImGuiChildFlags_Borders)
    for i,item in ipairs(items) do
        im.PushID(id..i)
        im.Button('::')
        if im.IsItemActive() and im.IsMouseDragging(0) then d.drag={id,i} end
        local left,top=im.GetItemRectMin()
        local _,bot=im.GetItemRectMax()
        local over=im.IsItemHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem)
        line()
        if im.Selectable(i..'. '..label(item)..'###row',i==selected) then selected=i end
        if over or im.IsItemHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem) then
            target,x,y,w,bottom=i,left,top,im.GetItemRectMax(),bot
        end
        if d.scroll==id and i==selected then im.SetScrollHereY(0.5); d.scroll=nil end
        im.PopID()
    end
    if d.drag and d.drag[1]==id then
        local from=d.drag[2]
        if not im.IsMouseDown(0) then
            if target then selected=move(items,from,target); d.scroll=id end
            d.drag=nil
        elseif target and target~=from then
            local draw=im.GetWindowDrawList()
            local edge=from<target and bottom or y
            draw:AddRectFilled({x,y},{w,bottom},im.GetColorU32({1,0.75,0.35,0.22}),3)
            draw:AddLine({x,edge},{w,edge},im.GetColorU32(amber),3)
        end
    end
    im.EndChild()
    if button('Up',selected==1) then selected=move(items,selected,selected-1); d.scroll=id end
    line()
    if button('Down',selected==#items) then selected=move(items,selected,selected+1); d.scroll=id end
    return selected
end

local function preview(page,editable)
    im.AlignTextToFramePadding()
    text('Trigger layer'); line()
    im.SetNextItemWidth(140)
    if im.BeginCombo('##layer',combos.GetLayerLabel(d.layer)) then
        local function layer(n)
            if im.Selectable(combos.GetLayerLabel(n)..'##layer'..n,n==d.layer) then d.layer=n end
        end
        for i=1,combos.GetStateCount() do layer(i) end
        for i=2,combos.GetMaxComboLayers() do
            layer(combos.GetBothState(3,i)); layer(combos.GetBothState(4,i))
        end
        im.EndCombo()
    end
    for _,view in ipairs({'Visual','List'}) do
        line()
        local active=(gSettings.PaletteView or 'Visual')==view
        if active then im.PushStyleColor(ImGuiCol_Button,{0.10,0.40,0.39,1}) end
        if button(view) and not active then
            gSettings.PaletteView=view
            settings.save()
        end
        if active then im.PopStyleColor() end
    end
    local clip=editable and gBindings.copiedBinding
    local recent=clip and os.clock()-clip.when<2
    local hint=recent and (clip.cut and 'Binding cut' or 'Binding copied')
        or editable and 'Right-click for actions' or 'Preview only'
    inlineIfFits(im.CalcTextSize(hint)+36)
    im.TextColored(recent and mint or quiet,hint)
    local help='Hover for details. An asterisk marks adaptive bindings. Set by shows where a binding is saved.'
    im.ShowHelp(editable and 'Click to edit. Right-click to cut, copy, paste or remove a binding. Save a cut before switching jobs. '..help or help)
    im.Spacing()
    buttons.render(d,page,editable,function(i,slot)
        gBindingGUI:EditPalette(d.layer,i,slot,d.abbr..' / '..page.Name,bindingChanged,d.job.Palettes,
            {abbr=d.abbr,rules=d.job.Switching.Rules,page=page.Name})
    end,bindingChanged)
end

local function pageActions(job,p)
    if d.remove==p then
        im.AlignTextToFramePadding()
        text('Delete this palette and its bindings?'); line()
        if button('Confirm delete',P.inUse(job,p)) then
            table.remove(job.Palettes,d.index)
            d.index=math.min(#job.Palettes,d.index)
            d.remove=nil; dirty()
            return true
        end
        line(); if button('Cancel') then d.remove=nil end
    elseif d.operation then
        im.AlignTextToFramePadding()
        text('Name'); line()
        im.SetNextItemWidth(184)
        if d.focusName then im.SetKeyboardFocusHere(0); d.focusName=nil end
        im.InputTextWithHint('##page','New palette name',d.name,41,0)
        local name=d.name[1]
        local valid=P.validName(job,name)
        line()
        local action=d.operation=='New palette' and 'Create' or d.operation
        if button(action..'##apply',not valid) then
            if d.operation=='Rename' then P.rename(job,p,name)
            else
                local bindings=d.operation=='Duplicate' and P.copy(p.Bindings) or {}
                table.insert(job.Palettes,{Name=name,Bindings=bindings})
                d.index,d.scroll=#job.Palettes,'pages'
            end
            dirty()
            d.operation=nil
            return true
        end
        line(); if button('Cancel') then d.operation=nil end
        if name~='' and not valid and not (d.operation=='Rename' and name==p.Name) then im.TextColored(amber,'Choose a unique name without # or quotes.') end
    else
        for _,label in ipairs({'New palette','Duplicate','Rename'}) do
            if button(label) then
                d.operation,d.name,d.focusName=label,{label=='Rename' and p.Name or ''},true
            end
            line()
        end
        local reason=P.inUse(job,p)
        if button('Delete',reason) then d.remove=p end
        if reason then im.ShowHelp('Cannot delete this palette. '..reason) end
    end
end

local function pages(job)
    local list=job.Palettes
    local abbr,s,liveJob=gBindings:Current()
    local old=list[d.index]
    d.index=ordered('pages',list,d.index,function(p)
        local count=0
        for _ in pairs(p.Bindings) do count=count+1 end
        return p.Name..'    '..count..(count==1 and ' binding' or ' bindings')..
            (p.Name==job.Switching.Home and '    Starting palette' or '')
    end,4)
    local p=list[d.index]
    if old~=p then d.remove,d.operation=nil,nil end
    line()
    if button('Set as starting palette',job.Switching.Home==p.Name) then job.Switching.Home=p.Name; dirty() end
    im.ShowHelp('This palette opens when you switch to this job. Automatic switching also uses it when no rule matches.')
    if pageActions(job,p) then return end
    sep()
    im.AlignTextToFramePadding()
    title('Editing palette'); line(); text(p.Name)
    if d.abbr==abbr and not d.dirty then
        local reserve=im.CalcTextSize('Use now')+16
        if liveJob.Switching.On then
            reserve=reserve+im.CalcTextSize('Pin palette')+26+2*36
            if s.mode~='Auto' then reserve=reserve+im.CalcTextSize('Resume rules')+26 end
        elseif s.active~=s.home then
            reserve=reserve+im.CalcTextSize('Return to start')+26
        end
        inlineIfFits(reserve)
        if button('Use now',s.active==p.Name) then gBindings:Select(p.Name) end
        if liveJob.Switching.On then
            im.ShowHelp('Switch now. Rules take over again when they choose a different palette.')
            line()
            if button('Pin palette',s.mode=='Pinned' and s.active==p.Name) then gBindings:Select(p.Name,'Pinned') end
            im.ShowHelp('Keep this palette through rule changes. Choose Resume rules to follow automatic switching again.')
            if s.mode~='Auto' then
                line(); if button('Resume rules') then gBindings:Control('home') end
            end
        elseif s.active~=s.home then
            line(); if button('Return to start') then gBindings:Control('home') end
        end
    end
    if toggle('Include in Next / Previous',p,'Cycle',true) then dirty() end
    im.ShowHelp('The controller skips unchecked palettes when cycling. You can still select them directly or use them in a rule. The current automatic choice is always included.')
    local cfg=job.Switching
    local current=d.abbr==abbr and liveJob.Switching.On and not d.dirty
    local route=P.cycleList(job,current and s.home or cfg.Home)
    local label=cfg.On and not current and 'Order if no rule matches' or 'Controller order'
    local order=#route==0 and 'No palettes included' or table.concat(route,'  >  ')
    wrapped(label..'    '..order)
    if cfg.On then im.TextColored(quiet,'The automatic choice is always first in the controller order.') end
    sep()
    preview(p,true)
end

local fields={}
for _,field in ipairs(P.fields) do fields[#fields+1]=P.labels[field] end
local jobs={'None'}
for _,job in ipairs(P.jobs) do jobs[#jobs+1]=job end
local Beast=require('callbeast')
local defaults={Subjob='WAR',Level=50,SubLevel=20,Engaged=true,Party=2,Alliance=7,Zone=1,Pet=true,Avatar='Garuda'}
local zones
local function zoneName(id)
    return AshitaCore:GetResourceManager():GetString('zones.names',id) or tostring(id)
end
local function value(field,v)
    if field=='Zone' then
        im.SetNextItemWidth(185)
        if im.BeginCombo('##zone',zoneName(v)) then
            if not zones then
                zones={}
                for i=1,511 do
                    local name=zoneName(i)
                    if name~='' and name~=tostring(i) then zones[#zones+1]={id=i,name=name} end
                end
                table.sort(zones,function(a,b) return a.name<b.name end)
            end
            if im.IsWindowAppearing() then d.filter={''}; im.SetKeyboardFocusHere(0) end
            im.InputTextWithHint('##findzone','Find a zone',d.filter,64,0)
            local match
            for _,z in ipairs(zones) do
                if z.name:lower():find(d.filter[1]:lower(),1,true) and im.Selectable(z.name..' ['..z.id..']',z.id==v) then match=z.id end
            end
            im.EndCombo()
            return match
        end
    elseif P.numeric[field] then
        return number('count',v,field=='SubLevel' and 0 or 1,field=='Party' and 6 or field=='Alliance' and 18 or 99)
    elseif field=='Subjob' then return combo('subjob',v,jobs)
    elseif field=='Avatar' then
        local buf={v}
        im.SetNextItemWidth(126)
        if im.InputText('##name',buf,40) then return buf[1] end
        line()
        return combo('avatar','List',d.abbr=='BST' and Beast.names or P.avatars,100)
    else
        local pick=combo('bool',v and 'Yes' or 'No',{'Yes','No'},95)
        if pick then return pick=='Yes' end
    end
end
local function describe(c)
    local v=c.Value
    if c.Field=='Zone' then v=zoneName(v) end
    if type(v)=='boolean' then v=v and 'Yes' or 'No' end
    return P.labels[c.Field]..' '..c.Op..' '..tostring(v)
end
local function summary(r)
    local terms={}
    for _,c in ipairs(r.Conditions) do terms[#terms+1]=describe(c) end
    return (r.Enabled==false and '[Off] ' or '')..'Use '..r.Target..' when '..table.concat(terms,r.Any and ' OR ' or ' AND ')
end
local function editConditions(r)
    local remove,changed
    for i,c in ipairs(r.Conditions) do
        im.PushID('condition'..i)
        local pick=combo('field',P.labels[c.Field],fields,145)
        if pick then
            for _,k in ipairs(P.fields) do
                if P.labels[k]==pick then
                    c.Field,c.Op,c.Value=k,'is',defaults[k]
                    if k=='Avatar' and d.abbr=='BST' then c.Value='Sheep Familiar' end
                    changed=true
                end
            end
        end
        line()
        local op=combo('op',c.Op,P.numeric[c.Field] and {'is','is not','<','<=','>','>='} or {'is','is not'},85)
        if op then c.Op=op; changed=true end
        line()
        local v=value(c.Field,c.Value)
        if v~=nil then c.Value=v; changed=true end
        line(); if button('-##remove',#r.Conditions==1) then remove=i end
        im.PopID()
    end
    if remove then table.remove(r.Conditions,remove); changed=true end
    if button('+ Condition') then
        table.insert(r.Conditions,{Field='Engaged',Op='is',Value=true})
        changed=true
    end
    return changed
end

local function beginPreset(job,ctx)
    d.suggestions=P.suggest(job,d.template,ctx,zoneName)
    d.create,d.exclude=false,false
    d.presetOptions={IgnoreLegacy=job.Switching.IgnoreLegacy}
end

-- Compare the underlying conditions, independent of display text and zone names.
local function sameRule(a,b)
    if a.Target~=b.Target or a.Enabled==false or (not not a.Any)~=(not not b.Any)
        or #a.Conditions~=#b.Conditions then return false end
    for i,c in ipairs(a.Conditions) do
        local other=b.Conditions[i]
        if c.Field~=other.Field or c.Op~=other.Op or c.Value~=other.Value then return false end
    end
    return true
end

local function presetPlan(job,many)
    local cfg=job.Switching
    local additions,skip,duplicates={},{},0
    for _,r in ipairs(d.suggestions) do
        local target=r.Target or (d.create and not r.skip and r.Suggested)
        if target then
            local page=P.find(job,target)
            if many and d.exclude and page and page.Cycle~=false then skip[page]=true end
            local candidate={Target=page and page.Name or target,Conditions=r.Conditions,Any=r.Any}
            local exists=false
            for _,existing in ipairs(cfg.Rules) do
                if sameRule(existing,candidate) then exists=true; break end
            end
            if exists then duplicates=duplicates+1 else table.insert(additions,candidate) end
        end
    end
    return additions,skip,duplicates
end

local function templates(job,ctx)
    title('Preset preview'); line()
    local pick=combo('template',P.templates[d.template],P.templates,218)
    if pick then
        for i,name in ipairs(P.templates) do if name==pick then d.template=i end end
        beginPreset(job,ctx)
    end
    local cfg=job.Switching
    local rules=cfg.Rules
    im.TextWrapped('New rules go at the bottom of your list. Existing rules keep their priority.')
    if #d.suggestions==0 then
        im.TextWrapped('No town names matched the client. Add a Zone rule manually.')
        if button('Cancel preset') then d.suggestions=nil end
        return
    end
    local heading=({[1]='Avatar',[2]='Subjob',[9]='Familiar',[10]='Pet family'})[d.template]
    local many=heading~=nil
    local choices=names(job)
    table.insert(choices,1,'(Skip)')
    if many then
        toggle('Create missing palettes',d,'create')
        text(heading); im.SameLine(190,0); text('Switch to palette')
        im.BeginChild('mappings',{0,175},ImGuiChildFlags_Borders)
    end
    for i,r in ipairs(d.suggestions) do
        im.PushID('map'..i)
        local c=r.Conditions[1]
        if many then
            if d.template==10 then
                text(r.Suggested)
                im.ShowHelp(table.concat(Beast.members[r.Suggested],', '))
            else
                text(c.Value)
            end
        elseif d.template==8 then
            text('Match any of '..#r.Conditions..' towns. Edit zones after adding.')
        else
            editConditions(r)
        end
        if many then im.SameLine(190,0) else text('Switch to palette'); line() end
        local name=combo('dest',r.Target or (d.create and not r.skip and ('New: '..r.Suggested) or '(Skip)'),choices,220)
        if name then
            r.skip=name=='(Skip)'
            r.Target=nil
            if not r.skip then r.Target=name end
        end
        if not many then toggle('Create '..r.Suggested,d,'create') end
        im.PopID()
    end
    if many then im.EndChild() end
    if many then toggle('Skip mapped palettes in Next / Previous',d,'exclude') end
    if d.template==9 or d.template==10 then
        im.TextWrapped('Matches the listed jug pets by name. Other pets and no pet continue to the next rule.')
    elseif d.template==1 then
        im.TextWrapped('Without a pet, other rules still apply before the starting palette.')
        toggle('Ignore /tc palette change during automatic switching',d.presetOptions,'IgnoreLegacy')
        im.ShowHelp('Use this if a gear script also changes palettes. This affects the whole job.')
    end
    local additions,skip,duplicates=presetPlan(job,many)
    local n=#additions
    local options=next(skip)~=nil or not cfg.On or d.presetOptions.IgnoreLegacy~=cfg.IgnoreLegacy
    local disabled=n==0 and (duplicates==0 or not options)
    if n+duplicates==0 then
        im.TextWrapped('Choose a palette or create one to add a rule.')
    else
        text(n..(n==1 and ' new rule' or ' new rules')..'    '..duplicates..' already in your list')
        if not cfg.On then im.TextColored(amber,'This will turn on automatic switching when you save.') end
    end
    if button(n==0 and duplicates>0 and 'Apply settings' or 'Add to list',disabled) then
        if n>0 then d.rule,d.scroll=#rules+1,'rules' end
        for _,r in ipairs(additions) do
            if not P.find(job,r.Target) then
                table.insert(job.Palettes,{Name=r.Target,Bindings={},Cycle=not many})
            end
            table.insert(rules,r)
        end
        for page in pairs(skip) do page.Cycle=false end
        cfg.IgnoreLegacy=d.presetOptions.IgnoreLegacy
        cfg.On=true
        d.suggestions=nil
        dirty()
    end
    line()
    if button('Cancel preset') then d.suggestions=nil end
end

local function rules(job,ctx)
    local cfg=job.Switching
    if d.suggestions then templates(job,ctx); return end
    if toggle('Switch palettes automatically',cfg,'On') then dirty() end
    if cfg.On then
        im.TextWrapped('The first matching rule picks the palette. If none match, the starting palette is used.')
    else
        im.TextWrapped('You choose when to switch palettes. Your rules stay off. The starting palette opens when you switch to this job.')
    end
    text('Starting palette'); line()
    local pick=combo('home',cfg.Home,names(job),165)
    if pick then cfg.Home=pick; dirty() end
    im.ShowHelp('Used when you switch to this job and when no rule matches.')
    sep()
    local list=cfg.Rules
    title('Switching rules'); line(); im.TextColored(quiet,'First match wins. Drag :: to change priority.')
    if button('+ Add custom rule') then
        table.insert(list,P.rule('Engaged',true,cfg.Home))
        d.rule=#list; d.scroll='rules'; dirty()
    end
    line()
    if button('+ Add from preset') then beginPreset(job,ctx) end
    local hint='Presets add editable rules to this list.'
    inlineIfFits(im.CalcTextSize(hint))
    im.TextColored(quiet,hint)
    if #list==0 then
        im.TextWrapped('No rules yet. The starting palette applies until you choose another one.')
    else
        d.rule=ordered('rules',list,d.rule,summary,4)
        line()
        if button('Remove rule') then
            table.remove(list,d.rule)
            d.rule=math.max(1,math.min(d.rule,#list))
            dirty()
        end
    end
    local r=list[d.rule]
    if r then
        sep()
        if toggle('Enable rule',r,'Enabled',true) then dirty() end
        line()
        local match=combo('mode',r.Any and 'Match any' or 'Match all',{'Match all','Match any'},122)
        if match then r.Any=match=='Match any'; dirty() end
        line(); text('Switch to'); line()
        local target=combo('target',r.Target,names(job),160)
        if target then r.Target=target; dirty() end
        if editConditions(r) then dirty() end
    end
    sep()
    if im.CollapsingHeader('Advanced switching options',0) then
        text('Stability delay (ms)'); line()
        local ms=number('delay',math.floor(cfg.Delay*1000+0.5),0,2000)
        if ms then cfg.Delay=ms/1000; dirty() end
        if toggle('Show mode beside palette name',cfg,'Indicator',true) then dirty() end
        im.ShowHelp('Turn on palette names in Components for each display you use.')
        if toggle('Announce automatic switches in chat',cfg,'Notify') then dirty() end
        if toggle('Ignore /tc palette change during automatic switching',cfg,'IgnoreLegacy') then dirty() end
        im.ShowHelp('Use this with legacy gear scripts. Native /vcb commands remain available.')
    end
end

local function test(job,live)
    if im.Checkbox('Simulate',{d.sim~=nil}) then
        if d.sim then d.sim=nil else
            d.sim=P.copy(defaults)
            if d.abbr=='BST' then d.sim.Avatar='Sheep Familiar' end
            for _,k in ipairs(P.fields) do if live[k]~=nil then d.sim[k]=live[k] end end
        end
    end
    line(); im.TextColored(quiet,'Preview only. No commands or live changes.')
    local ctx=d.sim or live
    if d.sim then
        for _,k in ipairs(P.fields) do
            if k~='Avatar' or ctx.Pet then
                im.PushID('test'..k)
                text(P.labels[k]); im.SameLine(170,0)
                local v=value(k,ctx[k])
                if v~=nil then ctx[k]=v end
                im.PopID()
            end
        end
        if not ctx.Pet then ctx.Avatar='' end
    else
        text(string.format('Subjob %s    Level %s / %s    Engaged %s',ctx.Subjob or '?',
            ctx.Level or '?',ctx.SubLevel or '?',tostring(ctx.Engaged==nil and '?' or ctx.Engaged)))
        text(string.format('Party %s    Alliance %s    Pet %s',ctx.Party or '?',ctx.Alliance or '?',
            ctx.Pet==false and 'none' or ctx.Avatar or '?'))
        text('Zone   '..(ctx.Zone and zoneName(ctx.Zone) or '?'))
    end
    sep()
    local target,index=P.evaluate(job,ctx)
    title('Rule result'); line(); text(target or 'Waiting for data')
    if not job.Switching.On then im.TextColored(amber,'Automatic switching is off. This is a preview only.') end
    for i,r in ipairs(job.Switching.Rules) do
        local status=r.Enabled==false and 'Off' or (index>0 and i>index) and 'Skipped' or
            i==index and (target and 'Match' or 'Unknown') or 'No match'
        im.TextColored(i==index and mint or quiet,status)
        im.SameLine(115,0)
        wrapped(summary(r))
    end
    if index==0 then text('No rule matched. Using the starting palette.') end
    if target then sep(); preview(P.find(job,target),false) end
end

function M.render(tab)
    local abbr,s,activeJob=gBindings:Current()
    if not abbr then text('Log in to configure palettes.'); return end
    if not d or (not d.dirty and d.revision~=gBindings.revision) then load(abbr) end
    if not d.job or d.revision~=gBindings.revision then
        im.TextWrapped('Job or bindings changed. Reload to discard the stale draft. Check the job file if loading fails.')
        if button('Reload') then load(abbr) end
        return
    end
    im.BeginDisabled(gBindingGUI:GetActive())
    local auto=activeJob.Switching.On
    im.TextColored(quiet,'Current job'); line(); text(abbr)
    im.SameLine(160,0); im.TextColored(quiet,'Active palette'); line(); text(s.active)
    im.TextColored(quiet,'Automatic switching'); line()
    if auto then title('On') else text('Off') end
    if auto then
        line()
        if s.mode=='Pinned' then
            text(s.waiting and 'Pinned. Waiting for game data.' or 'Pinned. Rules would use '..(s.pending or s.home)..'.')
        elseif s.waiting then
            im.TextColored(amber,'Waiting for game data. Keeping the active palette.')
        elseif s.pending then
            text('Waiting to switch to '..s.pending)
        elseif s.mode=='Manual' then
            text('Manual choice. Rules would use '..s.home..'.')
        elseif s.rule and s.rule>0 then
            text('Selected by switching rule '..s.rule..'.')
        else
            text('Using the starting palette.')
        end
        im.ShowHelp('Automatic changes wait for you to leave My palettes or Switching and finish any controller input or macros.')
    end
    sep()
    im.AlignTextToFramePadding()
    text('Job to edit'); line()
    im.BeginDisabled(d.dirty==true)
    local chosen=combo('job',d.abbr,P.jobs,86)
    im.EndDisabled()
    if chosen and chosen~=d.abbr then load(chosen) end
    if not d.job then im.EndDisabled(); return end
    if tab~='Switching' then d.suggestions=nil end
    if d.abbr~=abbr then
        line(); im.TextColored(amber,'Editing another job. Your active job stays the same.')
    end
    local live=gBindings:Sample(os.clock()) or {}
    -- Reserve the last row for Save and Discard, even when the header wraps.
    im.BeginChild('content'..tab,{0,-(im.GetFrameHeightWithSpacing()+7)},ImGuiChildFlags_Borders)
    if tab=='Palettes' then pages(d.job)
    elseif tab=='Switching' then rules(d.job,live)
    else test(d.job,live) end
    im.EndChild()
    local issue=P.validate(d.job)
    if button(d.globalsDirty and 'Save job + global' or 'Save job',not d.dirty or d.suggestions~=nil or issue~=nil) then
        local job,index,layer,rule=d.abbr,d.index,d.layer,d.rule
        if gBindings:Commit(job,d.job,d.revision,d.globalsDirty and d.globals or nil) then
            load(job)
            d.index,d.layer,d.rule=index,layer,rule
            d.notice='Saved '..job..' settings.'
        end
    end
    line()
    if button('Discard',not d.dirty and not d.suggestions) then load(d.abbr) end
    line()
    if d.suggestions then text('Preview only. Your list stays unchanged until you apply.')
    elseif d.dirty and not issue and d.abbr==abbr and (not not auto)~=(not not d.job.Switching.On) then
        im.TextColored(amber,'Save to turn automatic switching '..(auto and 'off.' or 'on.'))
    elseif d.globalsDirty then im.TextColored(amber,issue or 'Global changes affect all jobs.')
    elseif d.dirty then im.TextColored(amber,issue or 'Unsaved changes for '..d.abbr)
    elseif d.notice then title(d.notice)
    else im.TextColored(quiet,'Editing '..d.abbr..' settings') end
    im.EndDisabled()
end

function M.busy() return d and d.dirty end
return M
