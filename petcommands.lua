-- Ashita numbers job abilities from 0x200. The ranges below group moves
-- for browsing only. Availability comes from the player's ability list.
local Beast = require('callbeast')
local Pet = { filters={'Available now', 'All families'} }
local family = {}
local function group(name, first, last, ...)
    assert(Beast.members[name])
    for id=first,last do family[0x200+id] = name end
    for _,id in ipairs({...}) do family[0x200+id] = name end
end
group('Rabbit',672,674,735)
group('Mandragora',675,679)
group('Tiger',680,682,795,796)
group('Lizard',683,688)
group('Sheep',689,692)
group('Crab',693,697,789)
group('Sabotender',698,699)
group('Funguar',700,706)
group('Beetle',707,711,791)
group('Fly',712,713,772)
group('Antlion',714,717)
group('Flytrap',718,720)
group('Eft',721,725)
group('Diremite',726,729)
for _,name in ipairs(Beast.families) do table.insert(Pet.filters, name) end

function Pet.ready(res)
    -- Sic shares recast 102. Only individual Ready moves consume charges.
    return res.RecastTimerId == 102 and res.Id >= 0x200+672
end

function Pet.general(id)
    return id >= 0x200+69 and id <= 0x200+73
end

function Pet.filterFor(id)
    for i,name in ipairs(Pet.filters) do
        if name == family[id] then return i end
    end
    return 2
end

-- Ready uses the ability's MP field for charges. Older resources can omit it.
local fallback = {}
for id=672,729 do fallback[id] = 1 end
for _,id in ipairs({676,680,687,690,692,696,702,703,704,708,714,716,719,725,729}) do fallback[id] = 2 end
for _,id in ipairs({694,699,705,706}) do fallback[id] = 3 end

function Pet.cost(res)
    local n = res.ManaCost
    if n == 1 or n == 2 or n == 3 then return n end
    return fallback[res.Id-0x200]
end

-- The recast counter measures ticks until fully stocked, not until the next use.
function Pet.charges(ticks, modifier, cost)
    local full = 90 + modifier
    local per = (full > 0 and full or 90) * 60 / 3
    local count = math.max(0, 3 - math.ceil(ticks / per))
    if not cost then return count, nil end
    return count, math.max(0, ticks - (3-cost)*per)
end

function Pet.actions(manager, player, encoding, filter, selected)
    local actions, labels, index = {}, {}, nil
    local function add(id)
        local res = manager:GetAbilityById(id)
        if not res or res.Id ~= id or not res.Name or not res.Name[1] then return end
        local ready = Pet.ready(res)
        if not ready and not Pet.general(id) then return end
        if filter == 1 and not player:KnowsAbility(id) then return end
        if filter > 2 and ready and family[id] ~= Pet.filters[filter] then return end
        local label = encoding:ShiftJIS_To_UTF8(res.Name[1])
        if label == '' or label == '.' or label:lower() == 'unknown' then return end
        if ready then
            local cost = Pet.cost(res)
            label = label .. '  (' .. (cost or '?') .. (cost == 1 and ' charge)' or ' charges)')
        end
        table.insert(actions, res)
        table.insert(labels, label)
        if id == selected then index = #actions end
    end
    for i=69,73 do add(0x200+i) end
    -- Include client moves outside our jug catalog in the unfiltered views.
    for i=672,1024 do add(0x200+i) end
    return actions, labels, index
end

function Pet.macro(res, name, selectTarget)
    local target = res.Id == 0x200+69 and (selectTarget and '<stnpc>' or '<t>') or '<me>'
    return string.format('/pet "%s" %s', name, target)
end

return Pet
