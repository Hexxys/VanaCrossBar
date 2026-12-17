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
local inv = {};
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
gSingleDisplay = { GetElementByMacro = function() return { Binding = saved }; end, UpdateBindings = noop };
gSettings = {};
addon = { name = 'test', version = 'test' };
gBindings = require('bindings');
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
local original, output = io.open, '';
io.open = function()
    return { write = function(_, line) output = output .. line; end, close = noop };
end
frame(nil, 'Bind');
io.open = original;
saved = assert(loadstring(output))().Palettes[1].Bindings['RTLT2:1'];
assert(saved.EquipFirst and saved.Id == 60000 and saved.Macro[1] == '/item "Warp Cudgel" <me>');
saved.Scope = 3;
saved.Macro[2] = '/echo custom';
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
