-- Standalone selection, live adapter, editor and binding persistence tests.
local P=require('palettes')
local function create()
    local job=P.empty()
    for _,name in ipairs({'Garuda','FireSpirit','Util','/BST'}) do
        table.insert(job.Palettes,{Name=name,Bindings={},Cycle=name=='Util'})
    end
    local cfg=job.Switching
    cfg.On=true
    cfg.Rules={P.rule('Avatar','Garuda','Garuda'),P.rule('Subjob','BST','/BST')}
    return job
end
local job=create()
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
do
    local bst=P.empty()
    bst.Palettes[2]={Name='Sheep',Bindings={}}
    bst.Palettes[3]={Name='LullabyMelodia',Bindings={}}
    local individual=P.suggest(bst,9,{})
    local groups=P.suggest(bst,10,{})
    eq(#individual,27); eq(#groups,14)
    local rules=bst.Switching.Rules
    local matched={}
    for _,r in ipairs(individual) do
        if r.Target then table.insert(rules,r) end
    end
    for _,r in ipairs(groups) do
        if r.Target then table.insert(rules,r) end
        for _,c in ipairs(r.Conditions) do
            assert(not matched[c.Value] and P.match(r,{Avatar=c.Value}))
            matched[c.Value]=r.Suggested
        end
    end
    for _,r in ipairs(individual) do assert(matched[r.Suggested]) end
    eq(#rules,2); eq(P.validate(bst),nil)
    bst.Switching.On=true
    eq(P.evaluate(bst,{Avatar='LullabyMelodia'}),'LullabyMelodia')
    eq(P.evaluate(bst,{Avatar='SheepFamiliar'}),'Sheep')
    table.remove(rules,1)
    eq(P.evaluate(bst,{Avatar='lullaby_melodia'}),'Sheep')
    eq(P.evaluate(bst,{Avatar='Wild Sheep'}),'Base')
    eq(P.evaluate(bst,{Avatar=''}),'Base')
    eq(P.evaluate(bst,{}),nil)
end
eq(P.evaluate(job,{Subjob='BST'}),nil)
eq(P.evaluate(job,{Subjob='BST',Avatar=''}),'/BST')
eq(P.evaluate(job,{Subjob='BST',Avatar='Garuda'}),'Garuda')
eq(P.evaluate(job,{Subjob='WHM',Avatar=''}),'Base')
local both=P.rule('Avatar','Garuda','Garuda')
table.insert(both.Conditions,{Field='Level',Op='<',Value=50})
eq(P.match(both,{Level=50}),false)
eq(P.match(both,{Level=49}),nil)
both.Any=true
eq(P.match(both,{Level=49}),true)
eq(P.match(both,{Level=50}),nil)
do
    local Pet=require('petcommands')
    eq(Pet.filterFor(Pet.BST,1310,'Sheep'),2)
    local mixed={P.rule('Avatar','Garuda','Wind'),P.rule('Avatar','Ifrit','Wind')}
    eq(Pet.suggest(Pet.SMN,mixed,'Wind'),nil)
    mixed[2].Enabled=false
    eq(Pet.suggest(Pet.SMN,mixed,'Wind'),'Garuda')
    mixed[1].Conditions[2]={Field='Engaged',Op='is',Value=true}
    eq(Pet.suggest(Pet.SMN,mixed,'Wind'),'Garuda')
    mixed[1].Any=true
    eq(Pet.suggest(Pet.SMN,mixed,'Wind'),nil)
    eq(Pet.suggest(Pet.SMN,{P.rule('Avatar','Shiva','Ice','is not')},'Ice'),nil)
    eq(Pet.suggest(Pet.SMN,{P.rule('Avatar','CaitSith','Cat')},'Cat'),'Cait Sith')
    eq(Pet.suggest(Pet.BST,{P.rule('Avatar','CourierCarrie','A')},'A'),'Crab')
end
local spirit=P.suggest(job,1,{})[10]
eq(spirit.Target,'FireSpirit')
eq(P.match(spirit,{Avatar='FireSpirit'}),true)
eq(P.suggest(job,2,{})[9].Target,'/BST')
local town=P.suggest(job,8,{},function(i) return ({[1]='Norg',[2]='Selbina'})[i] or '' end)[1]
eq(P.match(town,{Zone=2}),true)
eq(P.match(town,{Zone=3}),false)
eq(P.match(town,{}),nil)
local s=P.new(job)
local ctx={Avatar='Garuda',Subjob='WHM'}
P.tick(job,s,ctx,0,false)
eq(s.active,'Base')
P.tick(job,s,ctx,1,true)
eq(s.active,'Base')
P.tick(job,s,nil,2,false)
eq(s.pending,nil)
P.tick(job,s,ctx,3,false)
assert(P.tick(job,s,ctx,3.26,false))
eq(s.active,'Garuda')
eq(P.cycle(job,s,1),'Base')
P.set(s,'Util','Manual')
ctx.Level=49
P.tick(job,s,ctx,4,false)
eq(s.active,'Util')
ctx.Avatar=''
P.tick(job,s,ctx,5,true)
ctx.Avatar='Garuda'
P.tick(job,s,ctx,6,false)
eq(s.active,'Util')
ctx.Subjob,ctx.Avatar='BST',''
P.tick(job,s,ctx,7,false)
assert(P.tick(job,s,ctx,8,false))
eq(s.active,'/BST')
P.set(s,'Util','Pinned')
P.tick(job,s,{Avatar='Garuda'},9,false)
P.tick(job,s,{Avatar='Garuda'},10,false)
eq(s.home,'Garuda'); eq(s.active,'Util')
assert(P.inUse(job,job.Palettes[2]))
assert(P.rename(job,job.Palettes[2],'Wind'))
eq(P.evaluate(job,{Avatar='Garuda'}),'Wind')
assert(not P.rename(job,job.Palettes[2],'base'))
local function noop() end
local function yes() return true end
local files,events={},{}
function T(t) return setmetatable(t,{__index={append=table.insert,contains=function(t,v)
    for _,x in ipairs(t) do if x==v then return true end end return false
end}}) end
local pet,identity=5,100
local entity={
    GetStatus=function() return 1 end,
    GetPetTargetIndex=function() return pet end,
    GetHPPercent=function() return 80 end,
    GetServerId=function(_,i) return i==1 and identity or 200 end,
    GetName=function() return 'Garuda' end
}
local party={
    GetMemberZone=function() return 99 end,
    GetMemberTargetIndex=function() return 1 end,
    GetMemberIsActive=function(_,i) return i<3 and 1 or 0 end,
    GetMemberServerId=function(_,i) return 100+i end,
}
local mem={GetParty=function() return party end,GetEntity=function() return entity end}
AshitaCore={
    GetMemoryManager=function() return mem end, GetInstallPath=function() return 'fixture/' end,
    GetResourceManager=function() return {GetString=function(_,key,i) return key=='jobs.names_abbr' and P.jobs[i] or 'Zone '..i end} end
}
package.loaded.adaptive={Context=function(c)
    c.MainJob,c.SubJob,c.MainJobLevel,c.SubJobLevel=15,3,50,25
    return true
end}
local live=require('palettecontext')
local c=live.read(15,100)
eq(c.Subjob,'WHM');eq(c.Level,50);eq(c.Party,3);eq(c.Avatar,'Garuda')
eq(c.Engaged,true);eq(c.Zone,99)
pet=0;eq(live.read(15,100).Pet,false)
pet=0xffff;eq(live.read(15,100).Pet,nil)
pet=5;eq(live.read(15,500),nil)
ashita={fs={exists=function(p) return files[p]~=nil end,create_directory=yes,get_directory=function() return {'classic.lua'} end},
    events={register=function(e,_,fn) events[e]=fn end}}
local entry=assert(io.open('VanaCrossBar.lua','r'))
local addonVersion=assert(entry:read('*a'):match("addon%.version%s*=%s*'(%d+%.%d+%.%d+)'"))
entry:close()
addon={name='VanaCrossBar',version=addonVersion}
package.loaded.configfiles={
    replace=function(p,v) files[p]=v end,
    replacePair=function(g,gv,j,jv) files[g],files[j]=gv,jv end,
}
function LoadFile_s(path) return assert(loadstring(files[path]))() end
function Error(msg) error(msg) end
local lastMessage
function Message(msg) assert(type(msg)=='string');lastMessage=msg end
gBindingGUI={GetActive=function() return false end}
gController={ResetTapChains=noop}
gSettings={Controller='classic',SingleLayout='classic',DoubleLayout='classic',SingleScale=1,DoubleScale=1}
local B=require('bindings')
gBindings=B
B:LoadDefaults('Test',100,15)
local _,session=B:Current()
local draft=create()
draft.Palettes[1].original='Base'
local rev=B.revision
assert(B:Commit('SMN',draft,rev))
assert(not B:Commit('SMN',draft,rev))
B:Tick(0,false);B:Tick(1,true);B:Tick(2,false)
local _,state=B:Current()
eq(state.active,'Garuda')
B:Control('pin','Util')
B:LoadDefaults('Test',100,15)
eq(state.mode,'Pinned')
B:LoadDefaults('Test',100,1)
local loaded=B:Draft('SMN')
eq(loaded.Switching.Rules[1].Target,'Garuda')
eq(loaded.Palettes[2].Cycle,false)
eq(B:Current(),'WAR')
assert(B:Commit('SMN',loaded,B.revision))
eq(B:Current(),'WAR')
B:LoadDefaults('Test',100,15)
B:Tick(3,false);B:Tick(4,false)
local _,st,real=B:Current()
eq(st.active,'Garuda')
require('commands')
local function cmd(words)
    local e={command={args=function() return words end}}
    events.command(e)
    assert(e.blocked)
end
cmd({'/tc','palette','change','Base'})
eq(st.active,'Base')
cmd({'/vcb','home'}); eq(st.active,'Garuda')
cmd({'/vanacrossbar','pin','Util'}); eq(st.mode,'Pinned')
real.Switching.IgnoreLegacy=true
cmd({'/tc','palette','change','Base'});eq(st.active,'Util')
cmd({'/vcb','unpin'});eq(st.active,'Garuda')
cmd({'/tc','palette','last'});eq(st.active,'Util')
cmd({'/vcb','why'})
-- Exercise the real sidebar, preset, save and simulated context without a game.
local hit,seen,disabled=nil,{},{}
local ui=setmetatable({},{__index=function() return noop end})
ui.Begin=yes
local draw=setmetatable({},{__index=function() return noop end})
local cursor,tiles,viewSaves={}, {}, 0
local width,tileSize,children,styles=540,nil,{},0
local marks={}
function ui.BeginChild(id,size) children[id]=size end
function ui.PushStyleVar() styles=styles+1 end
function ui.PopStyleVar(count) styles=styles-(count or 1); assert(styles>=0) end
function ui.GetColorU32(color) return color end
function draw:AddCircleFilled() marks.circles=marks.circles+1 end
function draw:PathLineTo(p) table.insert(marks.path,p) end
function draw:PathFillConvex(color)
    table.insert(marks.keys,{points=marks.path,brightness=color[1]})
    marks.path={}
end
function draw:AddTriangleFilled() marks.arrows=marks.arrows+1 end
function draw:AddLine(_,_,color)
    if color[2]>0.9 and color[1]<0.6 then marks.green=true end
end
function ui.GetWindowDrawList() return draw end
function ui.GetCursorScreenPos() return 0,0 end
function ui.SetCursorScreenPos(pos) cursor=pos end
local remaining=350
function ui.GetContentRegionAvail() return width,remaining end
function ui.GetFrameHeightWithSpacing() return 30 end
function ui.GetTextLineHeight() return 13 end
function ui.CalcTextSize(t) return #t*7,13 end
function draw:AddText(_,_,t) seen[t]=true end
settings={save=function() viewSaves=viewSaves+1 end}
local defaults={ComboLeft='L2',ComboRight='R2',Macro1='Dpad_Up',Macro2='Dpad_Right',
    Macro3='Dpad_Down',Macro4='Dpad_Left',Macro5='Triangle',Macro6='Circle',Macro7='Cross',Macro8='Square'}
gController.Layout={Name='dualsense',Defaults=defaults}
gSettings.Controls={dualsense=P.copy(defaults)}
local labels=require('combos')
eq(labels.GetLayerLabel(201),'L2 + R2 x2')
eq(labels.GetLayerLabel(6),'R2 x2')
local function chooseButton(_,layer,i,slot,label,save)
    eq(layer,1);eq(i,5);eq(slot.key,'LT:5')
    seen.open=true
end
gBindingGUI.EditPalette=chooseButton
ui.GetItemRectMax=function() return 200,32 end
ui.GetItemRectMin=function() return 0,0 end
ui.BeginDisabled=function(flag) table.insert(disabled,flag or disabled[#disabled] or false) end
ui.EndDisabled=function() assert(#disabled>0);table.remove(disabled) end
function ui.Button(name,size)
    if name:match('^##slot') then tiles[name]=cursor;tileSize=size end
    seen[name]=true
    if hit==name and not disabled[#disabled] then hit=nil; return true end
end
ui.Selectable=ui.Button
ui.Checkbox=ui.Button
ui.TextColored=function(_,label) seen[label]=true end
ui.TextUnformatted=function(label) seen[label]=true end
ui.TextWrapped=ui.TextUnformatted
package.loaded.imgui=ui
package.loaded.scaling={window={w=1920,h=1080}}
gConfigGUI=require('configgui')
gConfigGUI:Show('Palettes')
local function click(name)
    marks={circles=0,arrows=0,keys={},path={}}
    hit=name;gConfigGUI:Render();assert(not hit,'missing '..tostring(name));eq(#disabled,0);eq(styles,0)
end
click()
assert(seen['Triangle'] and seen['Square'] and seen['Cross'] and seen['Circle'] and seen['D-pad Up'])
-- Four round face caps and four separate keys per direction. Check the
-- highlighted key against the center of each miniature D-pad.
eq(marks.circles,4);eq(#marks.keys,16)
for i,axis in ipairs({{0,-1},{1,0},{0,1},{-1,0}}) do
    local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
    local active
    for j=1,4 do
        local key=marks.keys[(i-1)*4+j]
        for _,p in ipairs(key.points) do
            minX,minY=math.min(minX,p[1]),math.min(minY,p[2])
            maxX,maxY=math.max(maxX,p[1]),math.max(maxY,p[2])
        end
        if key.brightness>0.8 then assert(not active);active=key.points end
    end
    assert(active)
    for _,p in ipairs(active) do
        assert((p[1]-(minX+maxX)/2)*axis[1]+(p[2]-(minY+maxY)/2)*axis[2]>0)
    end
end
-- Both diamonds have the same margins, within one pixel for odd space.
local function checkPadMargins()
    for _,first in ipairs({1,5}) do
        local top=tiles['##slot'..first][2]
        local bottom=remaining-tiles['##slot'..(first+2)][2]-tileSize[2]
        assert(top>0 and bottom>=top and bottom-top<=1)
    end
end
checkPadMargins()
remaining=301
click()
checkPadMargins()
remaining=120
click()
eq(tiles['##slot1'][2],0)
eq(tiles['##slot5'][2],0)
remaining=350
local large=children.viewPalettes
package.loaded.scaling.window={w=800,h=600}
width=496
click()
assert(children.viewPalettes[1]<large[1] and children.viewPalettes[2]<large[2])
assert(children.navigation[2]==children.viewPalettes[2])
assert(tiles['##slot6'][1]+tileSize[1]<=width)
assert(tiles['##slot8'][1]-tiles['##slot2'][1]-tileSize[1]>=20)
assert(tiles['##slot6'][2]-tiles['##slot5'][2]-tileSize[2]>=8)
package.loaded.scaling.window={w=1920,h=1080}
width=632
assert(tiles['##slot5'][2]<tiles['##slot6'][2] and tiles['##slot7'][2]>tiles['##slot6'][2])
assert(tiles['##slot8'][1]<tiles['##slot6'][1] and tiles['##slot4'][1]<tiles['##slot2'][1])
click('##slot5')
assert(seen.open)
gSettings.Controls.dualsense.Macro5,gSettings.Controls.dualsense.Macro7='Cross','Triangle'
click()
assert(tiles['##slot5'][2]>tiles['##slot7'][2])
click('List'); seen={}; click()
eq(gSettings.PaletteView,'List')
click(string.format('%-20s %-10s %s','Cross','-','Empty')..'###slot5')
assert(seen.open and not seen['##slot5'])
click('Visual')
eq(viewSaves,2)
-- Render the real shipped mappings. The disc adds four filled circles
-- to the four face buttons, while the other D-pads use plus shapes.
for _,kind in ipairs({'stadia','switchpro','xbox'}) do
    gController.Layout=dofile('resources/controllers/'..kind..'.lua')
    gController.Layout.Name=kind
    gSettings.Controller=kind
    seen={}
    click('##slot5')
    assert(seen.open and seen['D-pad Right'])
    eq(marks.circles,kind=='xbox' and 8 or 4)
    eq(marks.arrows,4);eq(#marks.keys,0)
    eq(labels.GetButtonLabel(5),kind=='switchpro' and 'X' or 'Y')
    eq(labels.GetButtonLabel(7),kind=='switchpro' and 'B' or 'A')
    eq(not not marks.green,kind=='xbox')
end
click('Controller')
local steam='Use Steam button artwork##Config_Use Steam button artwork'
click(steam)
eq(gSettings.SteamButtonArt,true);eq(viewSaves,3)
width=496
seen={}
click('My palettes')
assert(seen.Right and seen.Left and seen.Up and seen.Down and not seen['D-pad Right'])
eq(marks.circles,4);eq(marks.arrows,4);assert(not marks.green)
width=540
click('Controller');click(steam);click('My palettes')
eq(marks.circles,8);assert(marks.green)
eq(labels.GetLayerLabel(201),'LT + RT x2')
eq(labels.GetButtonLabel(5),'Y');eq(labels.GetButtonLabel(7),'A')
gSettings.Controls.xbox={ComboLeft='L1',Macro5='R1'}
eq(labels.GetLayerLabel(5),'LB x2');eq(labels.GetButtonLabel(5),'RB')
click()
assert(seen.RB);eq(marks.circles,7)
click('New palette');click()
assert(seen['Create##apply'])
click('Cancel')
click('Switching')
assert(seen['+ Add custom rule'] and seen['+ Add from preset'])
assert(seen['Presets add editable rules to this list.'])
local initial=B.revision
click('+ Add from preset');seen={};click()
assert(seen['1 new rule    1 already in your list'])
click('Ignore /tc palette change during automatic switching')
click('Cancel preset')
assert(not require('palettegui').busy())
eq(B.revision,initial)
click('+ Add from preset');click('Add to list')
eq(#select(3,B:Current()).Switching.Rules,2)
click('Save job')
local _,current,edited=B:Current()
assert(#edited.Switching.Rules==3)
assert(edited.Switching.IgnoreLegacy)
eq(edited.Switching.Rules[1].Target,'Garuda')
eq(edited.Switching.Rules[2].Target,'/BST')
eq(edited.Switching.Rules[3].Target,'FireSpirit')
eq(P.evaluate(edited,{Avatar='FireSpirit',Subjob='BST'}),'/BST')
click('+ Add from preset');seen={};click()
assert(seen['0 new rules    2 already in your list'])
click('Cancel preset')
click('+ Add custom rule')
click('+ Add from preset')
click('Cancel preset')
assert(require('palettegui').busy())
click('Discard')
-- Family rules stay in the draft until saved.
click('+ Add from preset')
ui.BeginCombo=function(id) return id=='##template' end
click('Match familiar family')
ui.BeginCombo=noop
click('Create missing palettes')
seen={};click()
assert(seen['14 new rules    0 already in your list'])
click('Add to list')
assert(require('palettegui').busy())
click('Discard')
click('+ Add from preset')
ui.BeginCombo=function(id) return id=='##template' end
-- Single-rule presets also keep condition edits isolated until added.
click('Combat')
ui.BeginCombo=noop
click('+ Condition')
click('Create Combat')
click('Cancel preset')
assert(not require('palettegui').busy())
assert(#select(3,B:Current()).Switching.Rules==3)
local version=B.revision
click('Test');click('Simulate');click()
eq(B.revision,version)
click('About')
assert(seen['VanaCrossBar  '..addonVersion])
-- The live header must describe the saved setting, even if the session mode
-- is internally Auto or the editor has a different, unsaved setting.
cmd({'/vcb','auto','off'})
cmd({'/vcb','why'})
assert(lastMessage:find('Automatic switching is off',1,true) and not lastMessage:find('[Auto]',1,true))
seen={}
click('My palettes')
assert(seen['Current job'] and seen['Active palette'] and seen['Automatic switching'] and seen['Off'])
assert(seen['Include in Next / Previous'] and seen['Controller order    Base  >  Util'])
click('Include in Next / Previous')
seen={}; click()
assert(seen['Controller order    Util'])
eq(P.cycle(select(3,B:Current()),{active='Util'},1),'Base')
click('Discard')
seen={};click('Switching')
assert(seen['Switch palettes automatically'] and seen['Starting palette'])
assert(seen['1. Use Garuda when Pet name is Garuda###row'])
click('+ Add from preset')
seen={};click()
assert(seen['This will turn on automatic switching when you save.'])
click('Skip mapped palettes in Next / Previous')
click('Apply settings')
click('Discard')
assert(not select(3,B:Current()).Switching.On)
assert(#select(3,B:Current()).Switching.Rules==3)
click('Switch palettes automatically')
seen={}; click()
assert(seen['Save to turn automatic switching on.'] and seen['Off'])
assert(not select(3,B:Current()).Switching.On)
click('Save job'); seen={}; click()
assert(seen['On'] and select(3,B:Current()).Switching.On)
click('My palettes')
cmd({'/vcb','pin','Util'})
seen={}; click()
assert(seen['Pinned. Rules would use Base.'] and seen['Resume rules'])
click('Resume rules')
eq(select(2,B:Current()).active,'Base')
-- Changing the selected row edits that palette without switching in game.
click('4. Util    0 bindings###row')
click('Include in Next / Previous')
click('Save job')
seen={}; click()
assert(seen['Use now'] and seen['Controller order    Base'])
eq(select(2,B:Current()).active,'Base')
click('Use now')
eq(select(2,B:Current()).active,'Util')
click('Rename');click('Cancel')
local Slot=require('bindingslot')
local roll={ActionType='Command',Macro={'/echo test'},Label="Hunter's Roll",Image=''}
local function moveOnClick(target)
    function gBindingGUI:EditPalette(layer,i,slot,label,save)
        eq(slot.key,'LT:1')
        local ok,global=Slot.apply(slot,target,P.copy(slot.binding or roll))
        assert(ok)
        save(global)
    end
    click('##slot1')
end
moveOnClick(3)
click('Save job')
eq(B:ActiveSlot('LT:1').source,3)
moveOnClick(2)
eq(B:ActiveSlot('LT:1').source,3)
click('Discard')
eq(B:ActiveSlot('LT:1').source,3)
moveOnClick(2)
click('Save job')
local moved=B:ActiveSlot('LT:1')
eq(moved.source,2)
assert(not moved.layers[3]['LT:1'] and not moved.layers[1]['LT:1'])
moveOnClick(1)
click('Discard')
eq(B:ActiveSlot('LT:1').source,2)
moveOnClick(1)
click('Save job + global')
eq(B:ActiveSlot('LT:1').source,1)
B:LoadDefaults('Test',100,1)
eq(B:ActiveSlot('LT:1').source,1)
B:LoadDefaults('Test',100,15)
local reloaded=B:ActiveSlot('LT:1')
eq(reloaded.source,1)
eq(reloaded.binding.Label,roll.Label)
assert(not reloaded.layers[2]['LT:1'] and not reloaded.layers[3]['LT:1'])
-- A stale editor must not write to a newly selected palette.
B:Select('Util')
local ok=pcall(function() B:SaveSlot(reloaded,3,roll) end)
assert(not ok and B:ActiveSlot('LT:1').source==1)
-- Right-click edits the selected draft, never the live bindings or Test preview.
local popup,inside,editorKey
function ui.BeginPopupContextItem(id)
    if popup and id==popup then
        assert(not inside)
        inside=true
        return true
    end
end
function ui.EndPopup() assert(inside);inside=false end
function ui.MenuItem(name) assert(inside);return ui.Button(name) end
function gBindingGUI:EditPalette(layer,i,slot)
    assert(not inside)
    editorKey=slot.key
end
local function menu(action,slot)
    popup,seen,editorKey='actions##'..(slot or 'LT:1/Util'),{},nil
    click(action)
    assert(not inside)
    popup=nil
end
local jobRoll=P.copy(roll)
jobRoll.Label='Chaos Roll'
assert(B:BindJob('LT:1',jobRoll))
assert(B:BindPalette('LT:1',{ActionType='Adaptive',Entries={roll,jobRoll}}))
click('Visual')
menu('Edit...')
eq(editorKey,'LT:1')
assert(not require('palettegui').busy())
menu('Remove from Palette')
assert(seen['This palette only'] and seen['After removal    Chaos Roll (Job)'])
assert(seen['Removes the entire adaptive stack'])
assert(not editorKey and require('palettegui').busy())
eq(#B:ActiveSlot('LT:1').binding.Entries,2)
click('Discard')
-- Editing Util while Base is active must only clear the Util override.
B:Select('Base')
menu('Remove from Palette')
click('Save job')
eq(select(2,B:Current()).active,'Base')
B:Select('Util')
eq(B:ActiveSlot('LT:1').source,2)
click('List')
menu('Remove from Job')
assert(seen['Shared by palettes on this job'] and seen["After removal    Hunter's Roll (Global)"])
eq(B:ActiveSlot('LT:1').source,2)
click('Save job')
eq(B:ActiveSlot('LT:1').source,1)
menu('Remove from Global')
assert(seen['Shared across all jobs'] and seen['After removal    Empty'])
assert(seen['Save job + global'])
eq(B:ActiveSlot('LT:1').source,1)
click('Discard')
menu('Remove from Global')
click('Save job + global')
assert(not B:ActiveSlot('LT:1').binding)
menu('Bind...')
eq(editorKey,'LT:1')
assert(not seen['Remove from Palette'] and not seen['Remove from Job'] and not seen['Remove from Global'])
assert(not require('palettegui').busy())
click('Test')
local contextItem=ui.BeginPopupContextItem
ui.BeginPopupContextItem=function() error('Test must stay read-only') end
click()
ui.BeginPopupContextItem=contextItem
B:LoadDefaults('Test',100,1)
assert(not B:ActiveSlot('LT:1').binding)
B:LoadDefaults('Test',100,15)
B:Select('Util')
assert(not B:ActiveSlot('LT:1').binding)
-- Copy snapshots the full adaptive stack, even from a shared binding.
-- Paste creates an independent entry in the selected palette each time.
local function choose(id,value)
    ui.BeginCombo=function(name) return name==id end
    click(value)
    ui.BeginCombo=noop
end
local submenu=false
function ui.BeginMenu(label)
    assert(inside and label=='Paste' and not submenu)
    submenu=true
    return true
end
function ui.EndMenu() assert(submenu);submenu=false end
local item={ActionType='Item',Id=17040,Image='ITEM:17040',Label='Warp Cudgel',
    Macro={'/item "Warp Cudgel" <me>'},EquipFirst=true,Fallback={Recast=true,Missing=false}}
local stack={ActionType='Adaptive',FixedDisplay=true,Entries={item,P.copy(roll)}}
assert(B:BindGlobal('LT:2',stack))
assert(B:BindJob('LT:3',P.copy(jobRoll)))
assert(B:BindPalette('LT:4',P.copy(roll)))
click('My palettes')
click('Visual')
menu(nil,'LT:1/Util')
assert(not seen.Copy and seen.Paste and not B.copiedBinding)
local beforeCopy=B.revision
menu('Copy','LT:2/Util')
eq(beforeCopy,B.revision)
assert(not require('palettegui').busy() and not B.copiedBinding.value.Scope)
local originalMacro=item.Macro[1]
item.Macro[1]='/echo modified source'
menu('Paste','LT:3/Util')
assert(seen['Copied    Adaptive / Warp Cudgel'] and seen['SMN / Util / LB + D-pad Right'])
assert(seen['Overrides Job on this palette only'] and not seen['Save job + global'])
eq(B:ActiveSlot('LT:3').source,2)
click('Discard')
eq(B:ActiveSlot('LT:3').source,2)
menu('Paste','LT:3/Util')
menu('Paste','LT:1/Util')
click('Save job')
local first,second=B:ActiveSlot('LT:1').binding,B:ActiveSlot('LT:3').binding
assert(first.FixedDisplay and first.Entries[1].EquipFirst and first.Entries[1].Fallback.Recast)
eq(first.Entries[1].Fallback.Missing,false)
eq(first.Entries[2].Label,roll.Label)
eq(first.Entries[1].Macro[1],originalMacro)
first.Entries[1].Macro[1]='/echo changed copy'
eq(second.Entries[1].Macro[1],originalMacro)
eq(B:ActiveSlot('LT:3').layers[2]['LT:3'].Label,jobRoll.Label)
menu(nil,'LT:4/Util')
assert(seen["Current    Hunter's Roll"] and seen['New    Adaptive / Warp Cudgel'])
assert(not submenu and seen['Replace binding'] and not require('palettegui').busy())
menu('Replace binding','LT:4/Util')
eq(B:ActiveSlot('LT:4').binding.Label,roll.Label)
click('Save job')
eq(B:ActiveSlot('LT:4').binding.Entries[1].Macro[1],originalMacro)
click('List')
click('1. Base    0 bindings    Starting palette###row')
menu('Paste','LT:2/Base')
assert(seen['Overrides Global on this palette only'])
click('Save job')
eq(B:Draft('SMN').Palettes[1].Bindings['LT:2'].Entries[1].Macro[1],originalMacro)
eq(B:ActiveSlot('LT:2').source,1)
-- Switch the job being edited, then load that job in game.
choose('##job','WAR')
choose('##layer','RT##layer2')
menu('Paste','RT:6/Base')
click('Save job')
eq(B:Current(),'SMN')
B:LoadDefaults('Test',100,1)
local pasted=B:ActiveSlot('RT:6')
eq(pasted.source,3)
eq(pasted.binding.Entries[1].Macro[1],originalMacro)
assert(pasted.binding.Entries[1].EquipFirst and pasted.binding.FixedDisplay)
click()
menu('Paste','LT:5/Base')
click('Discard')
assert(not B:ActiveSlot('LT:5').binding)
-- A new copy replaces the clipboard without changing the shared source.
assert(B:BindJob('LT:7',P.copy(roll)))
menu('Copy','LT:7/Base')
assert(not require('palettegui').busy())
menu('Paste','LT:8/Base')
click('Save job')
local simple=B:ActiveSlot('LT:8')
eq(simple.source,3)
eq(simple.binding.Label,roll.Label)
eq(simple.binding.Macro[1],roll.Macro[1])
eq(B:ActiveSlot('LT:7').source,2)
-- A cut only changes the draft. Declining an overwrite and discarding
-- preserves both original slots, and the clipboard can still be pasted.
click('Visual')
menu(nil,'LT:5/Base')
assert(not seen['Cut from Palette'] and not seen['Cut from Job'] and not seen['Cut from Global'])
assert(B:BindPalette('LT:7',P.copy(pasted.binding)))
menu('Cut from Palette','LT:7/Base')
assert(require('palettegui').busy() and seen["After removal    Hunter's Roll (Job)"])
eq(B:ActiveSlot('LT:7').source,3)
menu(nil,'LT:8/Base')
assert(seen['Cut    Adaptive / Warp Cudgel'] and seen['Replace binding'])
click('Discard')
eq(B:ActiveSlot('LT:7').binding.Entries[1].Macro[1],originalMacro)
eq(B:ActiveSlot('LT:8').binding.Label,roll.Label)
assert(B.copiedBinding.value.FixedDisplay)
menu('Cut from Palette','LT:7/Base')
menu('Replace binding','LT:8/Base')
click('Save job')
eq(B:ActiveSlot('LT:7').source,2)
eq(B:ActiveSlot('LT:8').binding.Entries[1].Macro[1],originalMacro)
-- Cut a shared Job binding and move to another job after saving.
click('List')
menu('Cut from Job','LT:7/Base')
assert(seen['Shared by palettes on this job'])
click('Save job')
assert(not B:ActiveSlot('LT:7').binding)
choose('##job','SMN')
menu('Paste','LT:5/Base')
assert(seen["Cut    Hunter's Roll"])
click('Save job')
eq(B:Draft('SMN').Palettes[1].Bindings['LT:5'].Label,roll.Label)
assert(not B:Draft('WAR').Default['LT:7'])
-- A global cut requires a combined save, even when pasted locally.
choose('##job','WAR')
assert(B:BindGlobal('LT:5',P.copy(roll)))
menu('Cut from Global','LT:5/Base')
assert(seen['Shared across all jobs'] and seen['Save job + global'])
menu('Paste','LT:4/Base')
click('Save job + global')
B:LoadDefaults('Test',100,1)
assert(not B:ActiveSlot('LT:5').binding)
eq(B:ActiveSlot('LT:4').source,3)
eq(B:ActiveSlot('LT:4').binding.Label,roll.Label)
B:LoadDefaults('Other',101,1)
menu(nil,'LT:5/Base')
assert(not B.copiedBinding and not seen["Cut    Hunter's Roll"])
-- Layout offsets save immediately and Reset affects just one graphic.
gSingleDisplay,gDoubleDisplay={Valid=true},{Valid=true}
local edits={}
function ui.InputInt(id,value,step)
    assert(step==1)
    seen[id]=value[1]
    if edits[id] then value[1]=edits[id];return true end
end
local saves=viewSaves
click('Layouts')
assert(seen.Offsets and seen['D-pad'] and seen['Face buttons'])
eq(seen['##DpadOffsetY'],0);eq(seen['##ButtonsOffsetX'],0)
eq(viewSaves,saves)
edits={['##DpadOffsetX']=-3,['##DpadOffsetY']=4,['##ButtonsOffsetX']=5,['##ButtonsOffsetY']=-2}
click()
edits={}
eq(viewSaves,saves+2)
eq(gSettings.DpadOffsetX,-3);eq(gSettings.DpadOffsetY,4)
click('Reset##DpadOffsets')
eq(gSettings.DpadOffsetX,0);eq(gSettings.DpadOffsetY,0)
eq(gSettings.ButtonsOffsetX,5);eq(gSettings.ButtonsOffsetY,-2)
click('Reset##ButtonsOffsets')
eq(gSettings.ButtonsOffsetX,0);eq(gSettings.ButtonsOffsetY,0)
eq(viewSaves,saves+4)
local profileMode
package.loaded.profilegui={
    render=function(_,_,copy) profileMode=copy end,
    reset=function() profileMode=nil end,
}
cmd({'/vcb','copy'})
click()
assert(profileMode and seen.PROFILES)
click('Import / Export')
eq(profileMode,false)
click('Copy settings')
eq(profileMode,true)
click('About')
eq(profileMode,nil)
print('Copy settings shortcut and profile navigation passed.')
print('Independent HUD offsets, immediate save and reset passed.')
print('Cut, discard, replacement, shared scopes and cross-job moves passed.')
print('Copy and paste across views, palettes, layers and jobs passed.')
print('Visual and list context menus, removal, inheritance, discard and persistence passed.')
print('Controller diagrams, remaps, scope moves, discard, save and reload passed.')
print('Rules, simulation, transitions, commands, drafts, presets, live status and controller order passed.')
