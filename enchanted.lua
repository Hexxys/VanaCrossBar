local inventory = require('state.inventory');
local Enchanted = {};
local bags = { [0]=true, [8]=true, [10]=true, [11]=true, [12]=true,
    [13]=true, [14]=true, [15]=true, [16]=true };
local vanaOffset  = 0x3C307D70;
local timePointer;

function Enchanted.Now()
    timePointer = timePointer or ashita.memory.find('FFXiMain.dll', 0, '8B0D????????8B410C8B49108D04808D04808D04808D04C1C3', 2, 0);
    if not timePointer or timePointer == 0 then return nil; end
    local ptr = ashita.memory.read_uint32(timePointer);
    if not ptr or ptr == 0 then return nil; end
    ptr = ashita.memory.read_uint32(ptr);
    if not ptr or ptr == 0 then return nil; end
    local utc = ashita.memory.read_uint32(ptr + 0x0C);
    if utc and utc > vanaOffset then return utc - vanaOffset; end
end

function Enchanted.Supports(res)
    return (res.MaxCharges or 0) > 0 and bit.band(res.Flags, 0x800) ~= 0
        and bit.band(res.Slots, 0xFFFF) ~= 0;
end

-- A worn copy waiting only for its equip delay wins over a fresh swap.
-- The use timer, unlike the equip delay, travels with the individual item.
local function Better(best, cooldown, worn, delay, charges)
    if not best then return true; end
    if cooldown ~= best.cooldown then return cooldown < best.cooldown; end
    if worn ~= best.worn then return worn; end
    if delay ~= best.delay then return delay < best.delay; end
    return charges > best.charges;
end

-- Render from the inventory cache. On activation re-read only the matching
-- locations, and use the actual equipped indices instead of cached flags.
function Enchanted.Select(res, live, equipped, scratch)
    local data = inventory:GetItemData(res.Id);
    if not data or #data.Locations == 0 then return nil, 'missing'; end
    local now = Enchanted.Now();
    if not now then return nil, 'unknown'; end
    local best, reason = nil, 'missing';
    for _,location in ipairs(data.Locations) do
        local bag, index = location.Container, location.Index;
        if bags[bag] and index >= 1 and index <= 80 then
            local item;
            if live then
                item = live:GetContainerItem(bag, index);
            else
                item = inventory:GetItemTable(bag, index);
            end
            if item and item.Id == res.Id and item.Count > 0 and item.Flags ~= 19 then
                local extra = item.Extra;
                -- The short inventory update can precede the enchantment data.
                if not extra or #extra < 12 or extra:byte(1) ~= 1 then
                    reason = 'unknown';
                else
                    local charges = res.MaxCharges == 255 and 255 or extra:byte(2);
                    if charges == 0 then
                        if reason ~= 'unknown' then reason = 'empty'; end
                    else
                        local worn = item.Flags == 5;
                        if live then worn = equipped[bag * 256 + index] ~= nil; end
                        local cooldown = math.max(0, struct.unpack('L', extra, 5) - now);
                        local delay = worn and math.max(0, struct.unpack('L', extra, 9) - now) or 0;
                        if Better(best, cooldown, worn, delay, charges) then
                            best = best or scratch or {};
                            best.bag, best.index, best.worn = bag, index, worn;
                            best.charges, best.cooldown, best.delay = charges, cooldown, delay;
                        end
                    end
                end
            end
        end
    end
    if best then return best; end
    return nil, reason;
end

return Enchanted;
