-- Run with luajit tests/enchanted.lua. All inventory and equip calls are mocked.
local now = 100000;
local res = { Id=17040, MaxCharges=10, Slots=3, Flags=0xC00 };
local binding = { ActionType='Item', Id=res.Id, EquipFirst=true,
    Macro={ '/item "Warp Cudgel" <me>', '/echo custom' } };
local locations, items, worn, packets, messages = {}, {}, {}, {}, {};
local cached, live = {}, {};
local reads = 0;

function cached:GetItemData(id) assert(id == res.Id); return { Locations=locations }; end
function cached:GetItemTable(bag, index) return items[bag * 256 + index]; end
function live:GetContainerItem(bag, index)
    reads = reads + 1;
    return cached:GetItemTable(bag,index);
end
function live:GetEquippedItem(slot) return { Index=worn[slot] or 0 }; end
function live:GetInventory() return self; end
function live:GetItemById(id) assert(id == res.Id); return res; end
function live:AddOutgoingPacket(id, data)
    assert(id == 0x50 and #data == 8);
    packets[#packets + 1] = data;
end
local function manager() return live; end
AshitaCore = { GetMemoryManager=manager, GetResourceManager=manager, GetPacketManager=manager };
package.loaded['state.inventory'] = cached;
package.loaded['gdifonts.encoding'] = {};
function Message(text) messages[#messages + 1] = text; end
ashita = { memory = {
    find = function() return 100; end,
    read_uint32 = function(address)
        if address == 100 then return 200; end
        if address == 200 then return 300; end
        assert(address == 312);
        return now and now + 0x3C307D70 or 0;
    end,
} };
struct = { unpack = function(fmt, s, offset)
    assert(fmt == 'L');
    local a,b,c,d = s:byte(offset, offset+3);
    return a + 256*b + 65536*c + 16777216*d;
end };
local function word(n)
    return string.char(n%256, math.floor(n/256)%256, math.floor(n/65536)%256, math.floor(n/16777216)%256);
end
local function put(bag, index, charges, cooldown, slot, delay)
    local key = bag*256 + index;
    if not items[key] then locations[#locations + 1] = { Container=bag, Index=index }; end
    for s,k in pairs(worn) do if key == k then worn[s] = nil; end end
    if slot then worn[slot] = key; end
    items[key] = { Id=res.Id, Count=1, Flags=slot and 5 or 0,
        Extra=string.char(1,charges,0,0)..word(now+cooldown)..word(now+(delay or 0)) };
    return items[key];
end
local equip = require('equipfirst');
local state = {};
local updater = require('updaters.item'):New();
updater:Initialize({ State=state }, binding);
local function display(cost, recast, ready)
    local before = reads;
    updater:Tick();
    assert(reads == before, 'render must use cached locations');
    assert(state.Cost == cost and state.Recast == recast and state.Ready == ready);
end
local function press(bag,index,slot)
    local before = #packets;
    local result = equip.Macro(binding);
    if bag == 'use' then assert(result == binding.Macro); else assert(#result == 0); end
    if type(bag) == 'number' then
        local p = packets[#packets];
        assert(#packets == before + 1 and p[5] == index and p[6] == slot and p[7] == bag);
    else
        assert(#packets == before);
    end
end

press();
display('','',false);
put(0,4,3,90,0);
put(8,2,2,0);
put(10,5,7,0);
put(1,6,10,0); -- storage
put(0,9,10,0).Flags = 19; -- bazaar
display('7','',false);
press(10,5,0);
-- A failed swap should retry the same copy while the old one is still worn.
press(10,5,0);
-- Mock server confirmation and the delay after a swap.
put(0,4,3,90);
put(10,5,7,0,0,10);
put(8,2,10,0);
display('7','10',false);
press(); press();
now = now + 10;
display('7','',true);
press('use');
put(10,5,0,0,0);
press(8,2,0);
put(8,2,2,65);
put(0,4,1,0);
press(0,4,0);
put(0,4,3,80);
display('2','1:05',false);
press();
assert(messages[#messages]:find('1:05',1,true));
put(8,2,0,0);
put(0,4,0,0);
display('0','',false);
press();
assert(messages[#messages]:find('No charges'));
put(8,2,3,0).Extra = string.rep('\0',28);
press();
assert(messages[#messages]:find('Waiting'));
put(8,2,3,0).Id = 999; -- moved after the location was cached
press();
put(8,2,3,0);
put(10,5,0,0);
res.Slots = 0x6000;
put(0,4,1,200,14);
press(8,2,14);
res.MaxCharges = 255;
put(0,4,0,0,14);
display('','',true);
press('use');
now = nil;
press();
display('','',false);
binding.EquipFirst = false;
press('use');
print('Enchanted equipment selection and display tests passed.');
