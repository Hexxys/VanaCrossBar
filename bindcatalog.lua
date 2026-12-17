local inventory = require('state.inventory');
local player = require('state.player');
local encoding = require('gdifonts.encoding');
local Catalog = {};

local blockedAbilities = T{
    567, --Pet Commands
    603, --Blood Pact: Rage
    609, --Phantom Roll
    636, --Quick Draw
    684, --Blood Pact: Ward
    694, --Sambas
    695, --Waltzes
    710, --Jigs
    711, --Steps
    712, --Flourishes I
    725, --Flourishes II
    735, --Stratagems
    763, --Ready
    775, --Flourishes III
    869, --Rune Enchantment
    891, --Ward
    892, --Effusion
};

local function IsSpell(kind)
    return kind == 'Spell' or kind == 'Trust';
end

function Catalog.Id(kind, res)
    if IsSpell(kind) then return res.Index; end
    return res.Id;
end

local function Resolve(manager, kind, id)
    if kind == 'Item' then return manager:GetItemById(id); end
    if IsSpell(kind) then return manager:GetSpellById(id); end
    return manager:GetAbilityById(id);
end

local function Named(res)
    local name = res and res.Name and res.Name[1];
    return name and name:find('%w') and name:lower() ~= 'unknown';
end

-- Build once on demand, retaining only IDs between editor sessions.
local itemIds, cursor = {}, 1;
function Catalog.ScanItems()
    local manager = AshitaCore:GetResourceManager();
    local last = math.min(cursor + 1023, 65534);
    for id = cursor, last do
        local res = manager:GetItemById(id);
        if res and res.Id == id and bit.band(res.Flags, 0x600) ~= 0 and Named(res) then
            itemIds[#itemIds + 1] = id;
        end
    end
    cursor = last + 1;
    return cursor > 65534;
end

local function AvailableSpell(res, job)
    if not player:HasSpell(res) then return false; end
    local main, sub = job.MainJob, job.SubJob;
    local required = res.LevelRequired;
    if bit.band(bit.rshift(res.JobPointMask, main), 1) == 1 then
        if job.MainJobLevel == 99 and player:GetJobPointTotal(main) >= required[main + 1] then
            return true;
        end
    elseif required[main + 1] ~= -1 and job.MainJobLevel >= required[main + 1] then
        return true;
    end
    return bit.band(bit.rshift(res.JobPointMask, sub), 1) == 0
        and required[sub + 1] ~= -1 and job.SubJobLevel >= required[sub + 1];
end

-- Include the currently edited action even after a job change or inventory loss.
function Catalog.Build(kind, all, selectedId)
    local manager = AshitaCore:GetResourceManager();
    local resources, labels, names = {}, {}, {};
    local function Add(res)
        if not Named(res) then return; end
        local id = Catalog.Id(kind, res);
        if id > 0 and not names[id] then
            names[id] = res.Name[1];
            resources[#resources + 1] = res;
        end
    end
    if kind == 'Item' then
        if all then
            for _,id in ipairs(itemIds) do Add(manager:GetItemById(id)); end
        else
            local function AddBags(bags, mask)
                for _,bag in ipairs(bags) do
                    for index = 1,80 do
                        local item = inventory:GetItemTable(bag, index);
                        local res = item and manager:GetItemById(item.Id);
                        if res and bit.band(res.Flags, mask) ~= 0 then Add(res); end
                    end
                end
            end
            AddBags({ 0, 3 }, 0x200);
            AddBags({ 0, 8, 10, 11, 12, 13, 14, 15, 16 }, 0x400);
        end
    elseif IsSpell(kind) then
        local job;
        if not all then job = player:GetJobData(); end
        for i = 1,0x400 do
            local res = manager:GetSpellById(i);
            -- Keep the existing WAR1 convention for separating trusts.
            if Named(res) and (res.LevelRequired[2] == 1) == (kind == 'Trust')
                and (all or AvailableSpell(res, job)) then
                Add(res);
            end
        end
    else
        local ws = kind == 'Weaponskill';
        for i = ws and 1 or 0x200, ws and 0x1FF or 0x600 do
            local res = manager:GetAbilityById(i);
            if res and not blockedAbilities:contains(i) and (all or player:KnowsAbility(res.Id)) then
                Add(res);
            end
        end
    end
    if selectedId and not names[selectedId] then Add(Resolve(manager, kind, selectedId)); end
    table.sort(resources, function(a, b)
        local left, right = Catalog.Id(kind, a), Catalog.Id(kind, b);
        if names[left] == names[right] then return left < right; end
        return names[left] < names[right];
    end);
    local selected = selectedId and 0 or 1;
    for i,res in ipairs(resources) do
        local id = Catalog.Id(kind, res);
        if selectedId == id then selected = i; end
        local name = names[id];
        local label = encoding:ShiftJIS_To_UTF8(name);
        if (resources[i-1] and resources[i-1].Name[1] == name)
            or (resources[i+1] and resources[i+1].Name[1] == name) then
            label = string.format('%s [%u]', label, id);
        end
        labels[i] = label;
    end
    return resources, labels, selected;
end

return Catalog;
