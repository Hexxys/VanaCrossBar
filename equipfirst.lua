local encoding = require('gdifonts.encoding');
local enchanted = require('enchanted');
local EquipFirst = {};
local slots = {
    'main', 'sub', 'range', 'ammo', 'head', 'body', 'hands', 'legs',
    'feet', 'neck', 'waist', 'ear1', 'ear2', 'ring1', 'ring2', 'back',
};

function EquipFirst.Supports(res)
    return res ~= nil and bit.band(res.Flags, 0x800) ~= 0 and bit.band(res.Slots, 0xFFFF) ~= 0;
end

-- Read the actual slot on every activation. A failed swap or an external gear
-- change must never advance a toggle, and an already worn item works immediately.
function EquipFirst.Macro(binding)
    if binding.ActionType ~= 'Item' or not binding.EquipFirst then return binding.Macro; end
    local res = AshitaCore:GetResourceManager():GetItemById(binding.Id);
    if not EquipFirst.Supports(res) then return binding.Macro; end
    local inventory = AshitaCore:GetMemoryManager():GetInventory();
    if not inventory then return {}; end
    local smart = enchanted.Supports(res);
    local equippedSlots = {};
    local preferred, replace;
    for index = 1,#slots do
        if bit.band(res.Slots, bit.lshift(1, index - 1)) ~= 0 then
            preferred = preferred or (index - 1);
            local equipped = inventory:GetEquippedItem(index - 1);
            local location = equipped and equipped.Index;
            if location and location > 0 and location < 65535 and location % 256 ~= 0 then
                local item = inventory:GetContainerItem(math.floor(location / 256), location % 256);
                if item and item.Id == binding.Id and item.Count ~= 0 then
                    if not smart then return binding.Macro; end
                    equippedSlots[location] = index - 1;
                    replace = replace or (index - 1);
                end
            end
        end
    end
    if smart then
        local copy, reason = enchanted.Select(res, inventory, equippedSlots);
        if not copy then
            if reason == 'empty' then Message('No charges remaining.');
            elseif reason == 'unknown' then Message('Waiting for item data.');
            else Message('No matching item in inventory or wardrobes.'); end
        elseif copy.cooldown > 0 then
            Message(string.format('Next charge ready in %d:%02d.', math.floor(copy.cooldown / 60), copy.cooldown % 60));
        elseif copy.worn then
            if copy.delay == 0 then return binding.Macro; end
        else
            -- A name-based /equip cannot distinguish identical copies.
            -- Replace the worn copy in its own slot, including ring2/ear2.
            AshitaCore:GetPacketManager():AddOutgoingPacket(0x50,
                { 0, 0, 0, 0, copy.index, replace or preferred, copy.bag, 0 });
        end
        return {};
    end
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    return { string.format('/equip %s "%s"', slots[preferred + 1], name) };
end

return EquipFirst;
