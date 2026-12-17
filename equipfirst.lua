local encoding = require('gdifonts.encoding');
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
    local preferred;
    for index,slot in ipairs(slots) do
        if bit.band(res.Slots, bit.lshift(1, index - 1)) ~= 0 then
            preferred = preferred or slot;
            local equipped = inventory:GetEquippedItem(index - 1);
            local location = equipped and equipped.Index;
            if location and location > 0 and location < 65535 and location % 256 ~= 0 then
                local item = inventory:GetContainerItem(math.floor(location / 256), location % 256);
                if item and item.Id == binding.Id and item.Count ~= 0 then return binding.Macro; end
            end
        end
    end
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    return { string.format('/equip %s "%s"', preferred, name) };
end

return EquipFirst;
