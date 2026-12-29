-- Run with luajit tests/bindings.lua. No game commands or file writes.
local function noop() end
local function yes() return true; end
T = function(t)
    return setmetatable(t, { __index = {
        append = table.insert,
        contains = function(list, value)
            for _,v in ipairs(list) do if v == value then return true; end end
            return false;
        end,
    } });
end
local resources, worn, bag = {}, {}, {};
local items = {
    [10] = { Id = 10, Flags = 0x200, Targets = 1, Name = { 'Potion' } },
    [11] = { Id = 11, Flags = 0x800, Name = { 'Plain gear' } },
    [12] = { Id = 12, Flags = 0xC00, Slots = 0x6000, Targets = 1, Name = { 'Ring' } },
    [13] = { Id = 13, Flags = 0x200, Name = { 'Potion' } },
    [60000] = { Id = 60000, Flags = 0xC00, Slots = 3, Targets = 1, Name = { 'Warp Cudgel' } },
};
local calls = 0;
function resources:GetItemById(id) calls = calls + 1; return items[id]; end
function resources:GetAbilityById(id)
    if id == 1 or id == 2 or id == 513 or id == 514 or id == 567 then
        return { Id = id, Name = { 'Action '..id }, Targets = 1, RecastTimerId = 0 };
    end
end
function resources:GetSpellById(id)
    if id <= 4 then
        return { Index = id, Targets = 1, Id = 100 + id, JobPointMask = 0, Name = { 'Spell '..id },
            LevelRequired = { -1, id == 4 and 1 or -1, id == 3 and 50 or 1 } };
    end
end
local inv = { GetEntity=noop, GetParty=noop };
function inv:GetEquippedItem(slot) return { Index = worn[slot] or 0 }; end
function inv:GetContainerItem(container, index)
    if container == 8 and index == 7 then return { Id = 60000, Count = 1 }; end
    if container == 0 and index == 5 then return { Id = 12, Count = 1 }; end
end
function inv:GetInventory() return self; end
AshitaCore = { GetResourceManager = function() return resources; end, GetMemoryManager = function() return inv; end };
package.loaded['state.inventory'] = { GetItemTable = function(_, container, i)
    return bag[container] and bag[container][i];
end };
package.loaded['state.player'] = {
    GetLoggedIn = function() return false; end,
    KnowsAbility = function(_, id) return id == 1 or id == 513; end,
    HasSpell = function(_, res) return res.Index == 1 or res.Index == 3; end,
    GetJobData = function() return { MainJob = 2, MainJobLevel = 10, SubJob = 0, SubJobLevel = 0 }; end,
};
package.loaded['gdifonts.encoding'] = { ShiftJIS_To_UTF8 = function(_, name) return name; end };
local catalog = require('bindcatalog');
for _,kind in ipairs({ 'Ability', 'Weaponskill', 'Spell', 'Trust' }) do
    assert(#catalog.Build(kind, false) == (kind == 'Trust' and 0 or 1));
    assert(#catalog.Build(kind, true) == (kind == 'Trust' and 1 or kind == 'Spell' and 3 or 2));
end
bag[3], bag[8] = { items[10], items[10] }, { items[12] };
assert(#catalog.Build('Item', false) == 2);
bag = {};
assert(#catalog.Build('Item', false) == 0);
local before = calls;
assert(not catalog.ScanItems() and calls - before == 1024);

-- Drive the actual editor, including a category with no available actions.
local ui = setmetatable({}, { __index = function() return noop; end });
ui.Begin, ui.BeginTabBar = yes, yes;
function ui.GetCursorPosX() return 70; end
function ui.GetContentRegionAvail() return 490, 20; end
function ui.BeginTabItem(label) return label:find('Binding'); end
local combo, choice, check, search, saved, current;
function ui.BeginCombo(label) return label == combo; end
function ui.Selectable(label) return label == choice; end
function ui.Checkbox(label, value)
    if label == 'Equip first' then current = value[1]; end
    return label == check;
end
function ui.InputTextWithHint(_, _, buffer) buffer[1] = search or ''; end
function ui.Button(label) return label == choice; end
package.loaded.imgui = ui;
package.loaded.d3d8 = { get_device = noop };
gTextureCache = { GetTexture = noop };
gSingleDisplay = { UpdateBindings = noop };
gSettings = {};
addon = { name = 'test', version = 'test' };
local output
local globalOutput
package.loaded.configfiles={
    replace=function(_,data) output=data end,
    replacePair=function(_,globals,_,data) globalOutput,output=globals,data end,
}
ashita={fs={exists=function() return false end,create_directory=noop}}
AshitaCore.GetInstallPath=function() return 'fixture/' end
resources.GetString=function() return 'SMN' end
gBindings = require('bindings');
gBindings:LoadDefaults('Test',100,15)
local gui = require('bindinggui');
local function frame(list, select, toggle, filter)
    combo, choice, check, search, current = list, select, toggle, filter, nil;
    gui:Render();
end
gui:Show(202, 1);
frame('##Action Type', 'Item');
frame(nil, 'Bind');
assert(gui:GetActive());
frame(nil, nil, 'Show all');
for _ = 1,64 do frame(); end
before = calls;
assert(catalog.ScanItems() and calls == before);
local rows, labels = catalog.Build('Item', true);
assert(#rows == 4 and labels[1] == 'Potion [10]' and labels[2] == 'Potion [13]');
frame('##Action', 'Warp Cudgel', 'Equip first', 'cUdG');
assert(current == false);
frame(nil, nil, 'Show all');
assert(current == true);

-- Capture the real palette serializer in memory and reload the saved table.
frame(nil, 'Bind');
saved = assert(loadstring(output))().Palettes[1].Bindings['RTLT2:1'];
assert(saved.EquipFirst and saved.Id == 60000 and saved.Macro[1] == '/item "Warp Cudgel" <me>');
saved.Scope = 3;
saved.Macro[2] = '/echo custom';
assert(gBindings:BindPalette('RTLT2:1',saved))
gui:Show(202, 1);
frame();
assert(current == true);
frame(nil, nil, 'Show all');
frame('##Action', 'Ring', nil, '12');
assert(current == false);
frame('##Action', 'Potion [10]');
assert(current == nil);
frame('##Action Type', 'Trust');
frame(nil, 'Bind');
assert(gui:GetActive()); -- Show all reset on type change, no learned trusts.
frame('##Action Type', 'Spell');
frame(nil, nil, 'Show all');
frame('##Action', 'Spell 3', nil, '3');
local spell;
local realBind = gBindings.BindPalette;
gBindings.BindPalette = function(_, _, value) spell = value; end
gui:HandleButton('BindingConfirm', true);
assert(spell.Id == 3 and spell.ActionType == 'Spell' and not spell.EquipFirst);
assert(spell.Macro[1] == '/ma "Spell 3" <me>');

local equip = require('equipfirst');
local function checkEquip()
    local lines = equip.Macro(saved);
    assert(#lines == 1 and lines[1] == '/equip main "Warp Cudgel"');
end
checkEquip();
checkEquip(); -- Still waiting, or the swap failed.
worn[0] = 8 * 256 + 7;
assert(equip.Macro(saved) == saved.Macro and #equip.Macro(saved) == 2);
worn[0] = 65535;
checkEquip();
saved.EquipFirst = nil;
assert(equip.Macro(saved) == saved.Macro);
saved.Id, saved.EquipFirst = 12, true;
assert(equip.Macro(saved)[1] == '/equip ring1 "Ring"');
worn[14] = 5;
assert(equip.Macro(saved) == saved.Macro);
saved.Id = 10;
assert(equip.Macro(saved) == saved.Macro);
print('Binding editor, catalogs, persistence and equip-first tests passed.');

gBindings.BindPalette = realBind;
-- Exercise the same UI, drag handles and serializer used by the game.
local originalSpell = resources.GetSpellById;
local names = { 'Fire', 'Fire II', 'Fire III', 'Fire IV', 'Firaga', 'Firaga II',
    'Katon: Ichi', 'Katon: Ni', 'Katon: San', 'Firestorm' };
function resources:GetSpellById(id)
    if id < 5 then return originalSpell(self,id); end
    if names[id-4] then
        return { Index=id, Name={names[id-4]}, Targets=0x20, JobPointMask=0,
            LevelRequired={-1,-1,30} };
    end
end
local popup, active, drag, over;
local focus, revealed, messages = 0, nil, {};
function ui.SetKeyboardFocusHere() focus = focus + 1; end
function ui.SetScrollHereY() revealed = active; end
function ui.TextWrapped(text) messages[text] = true; end
function ui.TextColored(_, text) messages[text] = true; end
function ui.OpenPopup() popup=true; end
function ui.BeginPopup() return popup; end
function ui.CloseCurrentPopup() popup=false; end
function ui.PushID(id) active=id; end
function ui.PopID() active=nil; end
function ui.IsItemActive() return drag and active==drag; end
function ui.IsMouseDragging() return drag ~= nil; end
function ui.IsMouseDown() return drag ~= nil; end
function ui.IsItemHovered() return over and active==over; end
local preview = {};
function ui.GetItemRectMin() return 10, 20; end
function ui.GetItemRectMax() return 250, 44; end
function ui.GetWindowDrawList() return preview; end
function preview:AddRectFilled(a,b) self.row = active or 'drawn'; assert(a[1]==10 and b[1]==250); end
function preview:AddLine(a,b) self.edge = a[2]; assert(a[2]==b[2]); end
local function saveList(scope)
    output = '';
    frame(nil,'Bind');
    assert(not gui:GetActive());
    local loaded=assert(loadstring(output))();
    local list = scope==1 and loaded or scope==2 and loaded.Default or loaded.Palettes[1].Bindings;
    local result=list['RTLT2:1'];
    result.Scope=scope;
    return result;
end
saved=nil;
assert(gBindings:BindPalette('RTLT2:1',nil))
gui:Show(202,1);
frame(nil,nil,'Adaptive binding');
frame(nil,'Bind');
assert(gui:GetActive()); -- refuse an empty stack
frame();
assert(messages['Choose an action and macro for row 1.']);
frame(nil,'Add spell family');
frame(nil,nil,nil,'xyz');
assert(messages['No matching spell families.']);
frame(nil,'Fire (4)',nil,'fire');
assert(not popup and focus == 1);
messages = {};
frame();
assert(not messages['Choose an action and macro for row 1.']);
frame(nil,nil,'Follow action icon and label');
frame(nil,nil,'On cooldown');
frame(nil,nil,'Level too low');
frame(nil,'Add action');
frame('##Action Type','Item');
assert(revealed == 'priority5');
frame(nil,nil,'Show all');
frame('##Action','Warp Cudgel','Equip first');
frame(nil,'Up');
frame(nil,'Down');
drag='priority2';over='priority2';frame();
assert(not preview.row and not preview.edge);
over='priority5';frame();
assert(preview.row and preview.edge==44); -- Downward drop lands below the row.
preview.row,preview.edge=nil,nil;
drag=nil;over=nil;frame(); -- Release outside the list to cancel.
drag='priority5';frame();over='priority2';frame();
assert(preview.row and preview.edge==20); -- Upward drop lands above the row.
preview.row,preview.edge=nil,nil;
assert(messages['Move row 5 to position 2']);
drag=nil;frame();over=nil;
frame();
assert(not preview.row and not preview.edge);
assert(revealed == 'priority2');
frame(nil,'Add action');
frame('##Action Type','Command');
frame('##Scope','Global');
saved=saveList(1);
local rows=saved.Entries;
assert(saved.ActionType=='Adaptive' and #rows==6 and saved.FixedDisplay);
assert(rows[1].Id==8 and rows[1].Label=='Fire IV' and rows[1].Macro[1]=='/ma "Fire IV" <t>');
assert(rows[1].Fallback.Recast and not rows[1].Fallback.Level);
assert(rows[2].EquipFirst and rows[2].Id==60000);
assert(rows[3].Id==7 and rows[4].Id==6 and rows[5].Id==5 and rows[6].ActionType=='Command');
rows[1].Macro[2]='/echo "custom"';
assert(gBindings:BindGlobal('RTLT2:1',saved))
gui:Show(202,1);
frame(nil,'Remove');
frame(nil,'Cancel');
assert(#saved.Entries==6 and saved.Entries[1].Id==8);
gui:Show(202,1);
frame('##Scope','Job');
frame(nil,'Add spell family');
frame(nil,'Katon (3)',nil,'kat');
saved=saveList(2);
assert(globalOutput and not assert(loadstring(globalOutput))()['RTLT2:1'])
assert(gBindings:ActiveSlot('RTLT2:1').source==2)
assert(saved.Entries[1].Macro[2]=='/echo "custom"' and saved.Entries[1].Fallback.Recast);
assert(saved.Entries[7].Label=='Katon: San' and saved.Entries[9].Label=='Katon: Ichi');
gui:Show(202,1);
frame('##Scope','Palette');
frame(nil,'2. Warp Cudgel');
frame(nil,nil,'Adaptive binding');
saved=saveList(3);
assert(saved.ActionType=='Item' and saved.EquipFirst and not saved.Entries);
assert(not assert(loadstring(output))().Default['RTLT2:1'])
saved=spell;
saved.Scope=3;
saved.Id=6;
saved.Macro={'/echo custom Fire II'};
assert(gBindings:BindPalette('RTLT2:1',saved))
gui:Show(202,1);
frame(nil,nil,'Adaptive binding');
frame(nil,'Add spell family');
frame(nil,'Fire (4)');
saved=saveList(3);
assert(#saved.Entries==4 and saved.Entries[3].Macro[1]=='/echo custom Fire II');
print('Adaptive editor, drag ordering, families, all scopes, cancellation and conversion passed.');

local Slot=require('bindingslot')
local job={Default={},Palettes={{Name='Test',Bindings={['LT:1']=saved}}}}
local page,globals=job.Palettes[1],{}
local last,changes=output,0
local function open(layer,key)
    gui:EditPalette(layer,1,Slot.new(job,page,globals,key),'BLM / Test',function(globalChanged)
        changes=changes+1
        assert((globalChanged or false)==(changes==3 or changes==4))
    end,job.Palettes)
end
open(1,'LT:1')
frame('##Scope','Job')
frame(nil,'Cancel')
assert(changes==0 and page.Bindings['LT:1']==saved and not job.Default['LT:1'])
open(1,'LT:1')
frame('##Scope','Job')
frame(nil,'Bind')
assert(changes==1 and not page.Bindings['LT:1'] and output==last)
assert(job.Default['LT:1'].ActionType=='Adaptive' and job.Default['LT:1'].Entries[3].Macro[1]=='/echo custom Fire II')
open(1,'LT:1')
frame('##Scope','Palette')
frame(nil,nil,'Keep original (copy)')
frame(nil,'Bind')
assert(changes==2 and job.Default['LT:1'] and page.Bindings['LT:1'])
globals['LT:1']=spell
open(1,'LT:1')
frame('##Scope','Global')
frame(nil,'Bind')
assert(gui:GetActive() and globals['LT:1']==spell and changes==2)
frame(nil,nil,'Replace existing binding')
frame(nil,'Bind')
assert(changes==3 and not page.Bindings['LT:1'] and globals['LT:1'].ActionType=='Adaptive')
assert(job.Default['LT:1']) -- intervening scope stays intact
job.Default['LT:1']=nil
open(1,'LT:1')
gui:HandleButton('BindingNext',true)
gui:HandleButton('BindingNext',false)
gui:HandleButton('BindingConfirm',true)
assert(changes==4 and job.Default['LT:1'] and not globals['LT:1'])
open(2,'RT:1')
frame('##Action Type','Command')
frame('##Command','Return home')
frame(nil,'Bind')
local staged=page.Bindings['RT:1']
assert(staged.ActionType=='Command' and staged.Macro[1]=='/vcb home' and output==last)
-- Existing destinations also require confirmation in regular Bind Mode.
assert(gBindings:BindJob('RTLT2:1',spell))
gui:Show(202,1)
frame('##Scope','Job')
gui:HandleButton('BindingConfirm',true)
assert(gui:GetActive() and gBindings:ActiveSlot('RTLT2:1').source==3)
frame(nil,nil,'Replace existing binding')
frame(nil,'Bind')
local loaded=assert(loadstring(output))()
assert(loaded.Default['RTLT2:1'].ActionType=='Adaptive' and not loaded.Palettes[1].Bindings['RTLT2:1'])
print('Live and draft scope moves, copy, inherited scopes, overwrite guards and cancellation passed.')

-- Exercise the entire picker through the editor, serializer and reopen path.
local emotes=require('vcbemotes')
assert(#emotes.entries==88 and #emotes.labels==#emotes.entries)
for _,jobCode in ipairs(require('palettes').jobs) do assert(emotes.index['/jobemote '..jobCode]) end
for i=1,12 do assert(emotes.index['/sitchair '..i]) end
for _,name in ipairs({'dance','dance1','dance2','dance3','dance4','nod','yes','upset',
    'disgusted','goodbye','farewell','point','bell','jump','sit','sitchair','aim'}) do
    assert(emotes.index['/'..name], name)
end
local seenAction,edited,showAll,offerMotion
function ui.BeginCombo(label,preview)
    if label=='##Action' then seenAction=preview end
    return label==combo
end
function ui.InputTextMultiline(_,buf)
    if edited then buf[1],edited=edited,nil;return true end
end
function ui.Checkbox(label,value)
    if label=='Show all' then showAll=true end
    if label=='Motion only' then offerMotion=value[1] end
    return label==check
end
local function saveEmote()
    frame(nil,'Bind')
    assert(not gui:GetActive())
    return assert(loadstring(output))().Palettes[1].Bindings['LT:7']
end
gui:Show(1,7)
frame('##Action Type','Emote')
assert(seenAction=='Wave' and not showAll)
for i,e in ipairs(emotes.entries) do
    assert(emotes.index[e.command]==i)
    offerMotion=nil
    frame('##Action',emotes.labels[i],nil,e.command:upper())
    assert((offerMotion~=nil)==e.motion and not showAll)
    if e.command=='/emote' then
        frame(nil,'Bind')
        assert(gui:GetActive())
        edited='/emote waves happily.'
        frame()
    end
    local b=saveEmote()
    assert(b.ActionType=='Emote' and b.Emote==e.command and b.Label==e.label and not b.Id)
    assert(b.Macro[1]==(e.command=='/emote' and '/emote waves happily.' or e.command))
    gui:Show(1,7)
    frame()
    assert(seenAction==emotes.labels[i])
end
frame('##Action','Wave','Motion only')
local wave=saveEmote()
assert(wave.Macro[1]=='/wave motion')
wave.Label,wave.Image,wave.Macro[2]='Hello','misc/unknown.png','/echo hi'
assert(gBindings:BindPalette('LT:7',wave))
gui:Show(1,7)
frame(nil,nil,'Motion only')
assert(offerMotion==true)
wave=saveEmote()
assert(wave.Label=='Hello' and wave.Image=='misc/unknown.png')
assert(wave.Macro[1]=='/wave' and wave.Macro[2]=='/echo hi')
gui:Show(1,7)
frame('##Action','Job - COR (Corsair)',nil,'corsair')
assert(saveEmote().Macro[1]=='/jobemote COR')
-- The real picker waits for the optional addon, persists an opaque key,
-- and never silently replaces a lost reference with the first outfit.
do
    local client=require('wardrobe')
    local wire=require('vwwire')
    local old=wire.send
    local request
    wire.send=function(_,id,verb) assert(verb=='list'); request=id; return true end
    local function reply(data)
        local raw=request..'\nlist\n'..data
        client.receive({name=wire.reply,data=raw,size=#raw})
        frame()
    end
    gui:Show(1,7)
    frame('##Action Type','Outfit')
    frame(nil,'Bind')
    assert(gui:GetActive())
    reply('w100-1 Town\nw100-2 Travel')
    frame('##Outfit','Apply / Travel',nil,'travel')
    local b=saveEmote()
    assert(b.ActionType=='Outfit' and b.Outfit=='w100-2' and b.Label=='Travel' and #b.Macro==0)
    gui:Show(1,7)
    reply('w100-2 Renamed')
    assert(saveEmote().Outfit=='w100-2')
    gui:Show(1,7)
    reply('w100-1 Town')
    frame(nil,'Bind')
    assert(gui:GetActive())
    frame('##Outfit','Clear style')
    assert(saveEmote().Outfit=='clear')
    assert(gBindings:BindPalette('LT:7',wave))
    wire.send=old
end
-- Controller-only navigation from Ability to Emote, then from Wave to Welcome.
local function button(key)
    gui:HandleButton(key,true)
    gui:HandleButton(key,false)
end
gui:Show(1,6)
button('BindingDown')
button('BindingNext')
button('BindingNext')
button('BindingDown')
button('BindingNext')
button('BindingConfirm')
local welcome=assert(loadstring(output))().Palettes[1].Bindings['LT:6']
assert(welcome.Emote=='/welcome' and welcome.Macro[1]=='/welcome')
gui:Show(1,7)
frame('##Action','Wave')
edited='/wave <t>\n/echo test'
frame()
offerMotion=nil
frame(nil,nil,'Motion only')
assert(offerMotion==nil and saveEmote().Macro[1]=='/wave <t>')
open(1,'LT:1')
frame('##Action Type','Emote')
frame('##Action','Dance 2',nil,'/DAnce2')
frame(nil,'Bind')
assert(job.Default['LT:1'].ActionType=='Adaptive' and job.Default['LT:1'].Entries[1].Emote=='/dance2')
print('Emote catalog, search, motion, macro edits, reopening and adaptive palette editing passed.')

-- A single built-in command picker shows the outcome. Only Macro gets free text.
local shown,macroInput,editorType
function ui.BeginCombo(label,preview)
    shown[label]=preview
    if label=='##Command' then seenAction=preview end
    if label=='##Action Type' then editorType=preview end
    return label==combo
end
function ui.TextUnformatted(text) shown[text]=true end
function ui.InputTextMultiline(_,buf)
    if edited then buf[1],edited=edited,nil;macroInput=buf[1];return true end
    macroInput=buf[1]
end
local function inspect(...)
    shown,macroInput,seenAction={},nil,nil
    frame(...)
    assert(not shown['##paletteCommands'] and not shown['##Action'])
end
shown={}
local function saveCommand()
    frame(nil,'Bind')
    assert(not gui:GetActive())
    local entry=assert(loadstring(output))().Palettes[1].Bindings['LT:5']
    assert(entry.ActionType=='Command' and not entry.Id and not entry.Emote)
    return entry
end
gui:Show(1,5)
inspect('##Action Type','Command')
assert(not macroInput and shown['/attack'] and shown['/attack off'] and not shown['/attack on'])
assert(seenAction=='Toggle attack' and saveCommand().Macro[1]=='/attack')
gui:Show(1,5)
button('BindingDown')
button('BindingDown')
button('BindingNext')
inspect()
assert(shown['/attack'] and not shown['/attack on'] and not shown['/attack off'])
assert(seenAction=='Engage only' and saveCommand().Macro[1]=='/attack on')
gui:Show(1,5)
frame('##Command','Disengage only')
assert(saveCommand().Macro[1]=='/attack off')
gui:Show(1,5)
frame()
assert(seenAction=='Disengage only')
frame('##Command','Toggle attack')
local attack=saveCommand()
assert(attack.Macro[1]=='/attack' and attack.Label=='Attack')
attack.Macro[1],attack.Label,attack.Image='/attack <t>','My attack','misc/unknown.png'
assert(gBindings:BindPalette('LT:5',attack))
gSettings.DefaultSelectTarget=true
gui:Show(1,5)
frame()
assert(seenAction=='Toggle attack')
local old=saveCommand()
assert(old.Macro[1]=='/attack <t>' and old.Label=='My attack' and old.Image==attack.Image)
gui:Show(1,4)
inspect('##Action Type','Command')
assert(seenAction=='Attack (pick target)' and shown['/attack <st>'])
frame(nil,'Cancel')
gui:Show(1,5)
frame('##Command','Disengage only')
frame('##Command','Toggle attack')
assert(saveCommand().Macro[1]=='/attack')
gui:Show(1,5)
inspect('##Command','Return home',nil,'/vcb home')
assert(shown['/vcb home'] and not macroInput)
assert(saveCommand().Macro[1]=='/vcb home')
gui:Show(1,5)
inspect()
assert(seenAction=='Return home')
inspect('##Command','Switch to Base',nil,'base')
assert(shown['/vcb palette change "Base"'])
assert(saveCommand().Macro[1]=='/vcb palette change "Base"')
gui:Show(1,5)
inspect('##Action Type','Macro')
inspect()
assert(macroInput=='' and not seenAction and editorType=='Macro')
frame(nil,'Bind')
assert(gui:GetActive())
edited='   '
frame()
button('BindingConfirm')
assert(gui:GetActive())
edited='/attack'
frame()
inspect('##Action Type','Command')
assert(not macroInput and seenAction=='Switch to Base')
inspect('##Action Type','Macro')
assert(macroInput=='/attack')
local function saveMacro()
    frame(nil,'Bind')
    assert(not gui:GetActive())
    local entry=assert(loadstring(output))().Palettes[1].Bindings['LT:5']
    assert(entry.ActionType=='Macro' and not entry.Id and not entry.Emote)
    return entry
end
assert(saveMacro().Macro[1]=='/attack')
gui:Show(1,5)
inspect()
assert(editorType=='Macro' and macroInput=='/attack' and not seenAction)
button('BindingDown');button('BindingDown');button('BindingNext')
frame()
assert(editorType=='Spell') -- no hidden action row to get stuck on
frame(nil,'Cancel')
local legacy={ActionType='Command',Macro={'/attack on','/echo test'},Label='Custom',Image='misc/unknown.png',CostOverride={12}}
assert(gBindings:BindPalette('LT:5',legacy))
gui:Show(1,5)
inspect()
assert(editorType=='Macro' and macroInput=='/attack on\n/echo test' and not seenAction)
frame(nil,'Cancel')
assert(gBindings:ActiveSlot('LT:5').binding.ActionType=='Command')
gui:Show(1,5)
inspect('##Action Type','Command')
inspect('##Action Type','Macro')
local custom=saveMacro()
assert(custom.Macro[1]=='/attack on' and custom.Macro[2]=='/echo test')
assert(custom.Label==legacy.Label and custom.Image==legacy.Image and custom.CostOverride[1]==12)
legacy.Macro={'/vcb pin "Missing"'}
assert(gBindings:BindPalette('LT:5',legacy))
gui:Show(1,5)
inspect()
assert(editorType=='Macro' and macroInput==legacy.Macro[1])
frame(nil,'Cancel')
gSettings.DefaultSelectTarget=false
open(2,'RT:1')
inspect('##Command','Toggle attack')
frame(nil,'Bind')
assert(page.Bindings['RT:1'].ActionType=='Command' and page.Bindings['RT:1'].Macro[1]=='/attack')
open(2,'RT:1')
inspect('##Command','Pin Test',nil,'pin')
assert(shown['/vcb pin "Test"'] and not macroInput)
frame(nil,'Bind')
assert(page.Bindings['RT:1'].Macro[1]=='/vcb pin "Test"')
open(1,'LT:1')
frame('##Action Type','Macro')
edited='/attack <t>'
frame()
frame(nil,'Bind')
local raw=job.Default['LT:1'].Entries[1]
assert(raw.ActionType=='Macro' and raw.Macro[1]=='/attack <t>')
print('Command preview, palette shortcuts, raw macros and legacy editor compatibility passed.')

-- A named familiar is optional and must survive an empty bag or a job change.
local beast = require('callbeast')
assert(beast.ability==597 and #beast.pets==27)
assert(beast.byId[17877].search:find('ca',1,true) and not beast.byId[17865].search:find('ca',1,true))
for _,pet in ipairs(beast.pets) do assert(beast.byId[pet.id]==pet) end
local originalAbility = resources.GetAbilityById
function resources:GetAbilityById(id)
    if id==597 then return {Id=id,Targets=1,Name={'Call Beast'},RecastTimerId=104} end
    return originalAbility(self,id)
end
items[17865]={Id=17865,Name={'Sng. Herb. Brth.'},Slots=8,Level=43}
local p=package.loaded['state.player']
local level=43
function p:GetJobData() return {MainJob=9,MainJobLevel=level} end
function p:KnowsAbility(id) return id==597 end
local invState=package.loaded['state.inventory']
function invState:GetItemData(id)
    if id==17865 then return {Locations={{Container=8,Index=3}}} end
end
bag[8]={[3]={Id=17865,Count=5}}
assert(gBindings:BindPalette('LT:5',nil))
gui:Show(1,5)
frame()
assert(shown['##Familiar']=='Use equipped jug' and macroInput=='/ja "Call Beast" <me>')
edited='/echo custom'
frame()
frame('##Familiar','Lullaby Melodia',nil,'lullabymelodia')
macroInput=nil
frame()
assert(shown['##Familiar']=='Lullaby Melodia' and not macroInput)
button('BindingDown');button('BindingDown');button('BindingDown');button('BindingPrevious')
frame()
assert(macroInput=='/echo custom' and shown['##Familiar']=='Use equipped jug')
button('BindingNext')
frame(nil,'Bind')
local function readPet()
    return assert(loadstring(output))().Palettes[1].Bindings['LT:5']
end
local pet=readPet()
assert(pet.Id==597 and pet.JugId==17865 and pet.Label=='Melodia' and #pet.Macro==0 and not pet.CostOverride)
bag[8],level={},20
gui:Show(1,5)
frame()
assert(shown['##Familiar']=='Lullaby Melodia')
frame('##Familiar','Use equipped jug')
frame(nil,'Bind')
assert(not readPet().JugId and readPet().Macro[1]=='/ja "Call Beast" <me>')
gui:Show(1,5)
frame('##Familiar','Lullaby Melodia')
frame()
assert(shown['##Familiar']=='Use equipped jug')
frame(nil,nil,'Show all')
frame('##Familiar','Lullaby Melodia',nil,'singing herbal')
frame(nil,nil,'Show all')
frame(nil,'Bind')
assert(readPet().JugId==17865)
gui:Show(1,5)
frame('##Action Type','Macro')
edited='/echo no jug'
frame()
assert(not saveMacro().JugId)
print('Call Beast search, controller navigation, Show all and binding persistence passed.')

-- Select a specific food or a policy. Existing manual Reward macros retain their text.
local beforeReward=resources.GetAbilityById
function resources:GetAbilityById(id)
    if id==590 then return {Id=id,Targets=3,Name={'Reward'},RecastTimerId=103} end
    return beforeReward(self,id)
end
function p:KnowsAbility(id) return id==590 or id==597 end
level=24
items[17017]={Id=17017,Slots=8,Name={'Pet Food Beta'},Level=24}
items[17021]={Id=17021,Slots=8,Name={'Pet Food Zeta'},Level=72}
bag[8]={[2]={Id=17017,Count=4},[4]={Id=17021,Count=1}}
function invState:GetItemData(id)
    return {Locations={{Container=8,Index=id==17017 and 2 or 4}}}
end
assert(gBindings:BindPalette('LT:5',nil))
gui:Show(1,5)
frame('##Action','Reward')
assert(shown['##Pet food']=='Use equipped food' and macroInput=='/ja "Reward" <me>')
edited='/echo custom reward';frame()
frame('##Pet food','Pet Food Zeta')
frame()
assert(shown['##Pet food']=='Use equipped food')
button('BindingDown');button('BindingDown');button('BindingDown');button('BindingNext')
macroInput=nil;frame()
assert(shown['##Pet food']=='Highest available' and not macroInput)
button('BindingPrevious');frame()
assert(macroInput=='/echo custom reward')
frame('##Pet food','Highest available')
frame(nil,'Bind')
local auto=readPet()
assert(auto.RewardFood=='highest' and auto.Id==590 and not auto.JugId and #auto.Macro==0)
gui:Show(1,5);frame()
assert(shown['##Pet food']=='Highest available')
frame('##Pet food','Pet Food Beta',nil,'17017')
frame(nil,'Bind')
assert(readPet().RewardFood==17017 and readPet().Label=='Beta')
gui:Show(1,5)
frame(nil,nil,'Show all')
frame('##Pet food','Pet Food Zeta',nil,'zeta')
frame(nil,nil,'Show all');frame(nil,'Bind')
assert(readPet().RewardFood==17021)
gui:Show(1,5);frame()
assert(shown['##Pet food']=='Pet Food Zeta')
frame('##Pet food','Use equipped food');frame(nil,'Bind')
assert(not readPet().RewardFood and readPet().Macro[1]=='/ja "Reward" <me>')
gui:Show(1,5)
frame('##Pet food','Highest available')
frame(nil,nil,'Adaptive binding')
frame(nil,'Bind')
assert(readPet().Entries[1].RewardFood=='highest')
gui:Show(1,5)
frame(nil,nil,'Adaptive binding')
frame('##Action','Call Beast')
frame(nil,'Bind')
assert(not readPet().RewardFood and readPet().Id==597)
print('Reward controller navigation, stock filters, Show all and saved food modes passed.')

-- Known commands, family planning and moves beyond the original jug list.
local baseAbility=resources.GetAbilityById
function resources:GetAbilityById(id)
    local name=({[581]='Fight',[582]='Heel',[584]='Sic',[1201]='Lamb Chop',
        [1204]='Sheep Song',[1206]='Bubble Curtain',[1310]='Nihility Song'})[id]
    if not name then return baseAbility(self,id) end
    return {Id=id,Name={name},Targets=id==581 and 32 or 3,RecastTimerId=id<584 and 101 or 102,
        ManaCost=id==1310 and 1 or 0}
end
function p:KnowsAbility(id) return id==581 or id==582 or id==584 end
gui:Show(1,5)
frame('##Action Type','Pet command')
assert(shown['##Job']=='Summoner')
frame('##Job','Beastmaster')
assert(shown['##Browse']=='Available now' and macroInput=='/pet "Fight" <t>')
frame('##Action','Sheep Song  (2 charges)')
assert(macroInput=='/pet "Fight" <t>')
frame('##Action','Sic')
assert(macroInput=='/pet "Sic" <me>')
frame('##Browse','Sheep')
assert(macroInput=='/pet "Lamb Chop" <me>')
frame('##Action','Bubble Curtain  (3 charges)')
assert(macroInput=='/pet "Lamb Chop" <me>')
frame('##Action','Sheep Song  (2 charges)',nil,'1204')
assert(macroInput=='/pet "Sheep Song" <me>')
edited='/echo customized';frame()
frame(nil,'Bind')
local savedMove=readPet()
assert(savedMove.Id==1204 and savedMove.ActionType=='Pet command' and savedMove.Label=='Sheep Song')
gui:Show(1,5);frame()
assert(shown['##Browse']=='Sheep' and macroInput=='/echo customized')
frame('##Browse','All families')
assert(macroInput=='/echo customized')
frame('##Browse','Sheep')
assert(macroInput=='/echo customized')
button('BindingDown');button('BindingDown');button('BindingDown');button('BindingDown')
button('BindingPrevious');frame()
assert(macroInput=='/pet "Lamb Chop" <me>')
button('BindingNext');frame()
assert(macroInput=='/pet "Sheep Song" <me>')
frame('##Browse','All families')
frame('##Action','Nihility Song  (1 charge)',nil,'nihility')
assert(macroInput=='/pet "Nihility Song" <me>')
gSettings.DefaultSelectTarget=true
frame('##Action','Fight')
assert(macroInput=='/pet "Fight" <stnpc>')
frame(nil,'Bind')
assert(readPet().Id==581)
print('Pet command browsing, charge labels, custom macros, controller, targets and saving passed.')

-- Summoner and Beastmaster share one editor, including live and draft palettes.
do
    local prior=resources.GetAbilityById
    local active='Garuda'
    local entries={
        [600]={'Assault',170,32,0},[601]={'Retreat',171,1,0},[602]={'Release',172,1,0},
        [1024]={'Healing Ruby',174,5,6},[1107]={'Hastega',174,1,129},
        [1110]={'Predator Claws',173,32,164},[1123]={'Sleepga',174,32,54},
        [1285]={'Pacifying Ruby',174,5,83},[1292]={'Regal Gash',173,32,118},
        [1482]={'Hysteric Assault',173,32,222},
    }
    function resources:GetAbilityById(id)
        local r=entries[id]
        if r then return {Id=id,Name={r[1]},RecastTimerId=r[2],Targets=r[3],ManaCost=r[4]} end
        return prior(self,id)
    end
    function inv:GetEntity() return self end
    function inv:GetParty() return self end
    function inv:GetMemberTargetIndex() return 1 end
    function inv:GetPetTargetIndex() return active and 5 or 0 end
    function inv:GetName(i) assert(i==5);return active end
    function inv:GetServerId() return 17 end
    function inv:GetHPPercent() return 100 end
    function p:KnowsAbility(id) return entries[id]~=nil or id==581 end
    gSettings.DefaultSelectTarget=false
    local P=require('palettes')
    local _,selection,live=gBindings:Current()
    local rule=P.rule('Avatar','Garuda',selection.active)
    live.Switching.Rules={rule}
    gui:Show(1,5);frame()
    assert(shown['##Job']=='Beastmaster' and macroInput=='/pet "Fight" <stnpc>')
    frame('##Job','Summoner')
    assert(shown['##Browse']=='Garuda' and macroInput=='/pet "Predator Claws" <t>')
    frame('##Action','Hastega  (129 MP)',nil,'haste')
    assert(macroInput=='/pet "Hastega" <me>')
    frame('##Action','Sleepga  (54 MP)')
    assert(macroInput=='/pet "Hastega" <me>')
    frame('##Browse','All avatars')
    frame('##Action','Sleepga  (54 MP)')
    assert(macroInput=='/pet "Sleepga" <t>')
    frame(nil,'Bind')
    assert(readPet().Id==1123 and readPet().ActionType=='Pet command')
    gui:Show(1,5);frame()
    assert(shown['##Job']=='Summoner' and shown['##Browse']=='Shiva')
    frame('##Browse','Available now')
    frame('##Action','Sleepga  (54 MP)')
    assert(macroInput=='/pet "Assault" <t>')
    frame('##Action','Release')
    assert(macroInput=='/pet "Release" <me>')
    frame('##Action','Retreat')
    assert(macroInput=='/pet "Retreat" <me>')
    gSettings.DefaultSelectTarget=true
    frame('##Action','Predator Claws  (164 MP)')
    assert(macroInput=='/pet "Predator Claws" <stnpc>')
    frame('##Browse','Carbuncle')
    assert(macroInput=='/pet "Healing Ruby" <stpc>')
    frame('##Action','Pacifying Ruby  (83 MP)')
    assert(macroInput=='/pet "Pacifying Ruby" <stpc>')
    frame('##Browse','Cait Sith')
    assert(macroInput=='/pet "Regal Gash" <stnpc>')
    frame('##Browse','Siren')
    assert(macroInput=='/pet "Hysteric Assault" <stnpc>')
    frame(nil,'Cancel')
    assert(gBindings:BindPalette('LT:5',nil))
    active=nil
    gui:Show(1,5);frame('##Action Type','Pet command')
    assert(shown['##Browse']=='Garuda' and shown['##Job']=='Summoner')
    frame(nil,'Cancel')
    local function draft(abbr,rules)
        local d=P.empty()
        gui:EditPalette(1,1,Slot.new(d,d.Palettes[1],{},'LT:1'),abbr..' / Base',noop,d.Palettes,
            {abbr=abbr,rules=rules,page='Base'})
        frame('##Action Type','Pet command')
    end
    draft('BST',{{Target='Base',Any=true,Conditions={
        {Field='Avatar',Op='is',Value='SheepFamiliar'},{Field='Avatar',Op='is',Value='Lullaby Melodia'}}}})
    assert(shown['##Job']=='Beastmaster' and shown['##Browse']=='Sheep')
    button('BindingDown');button('BindingDown');button('BindingNext');frame()
    assert(shown['##Job']=='Summoner' and shown['##Browse']=='Available now')
    frame(nil,'Cancel')
    draft('SMN',{P.rule('Avatar','Shiva','Base')})
    assert(shown['##Job']=='Summoner' and shown['##Browse']=='Shiva')
    assert(macroInput=='/pet "Sleepga" <stnpc>')
    frame(nil,'Cancel')
    print('Summoner commands, targeting, saved selections, live and draft palette defaults passed.')
end
