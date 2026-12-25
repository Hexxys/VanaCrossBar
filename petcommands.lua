-- Ashita numbers job abilities from 0x200. The ranges below group moves
-- for browsing only. Availability comes from the player's ability list.
local Beast = require('callbeast')
local Ammo = require('petammo')
local Pet = {
    jobs={'Beastmaster','Summoner'}, BST=1, SMN=2,
    filters={'Available now','All families'},
    avatars={'Available now','All avatars','Carbuncle','Fenrir','Ifrit','Titan','Leviathan',
        'Garuda','Shiva','Ramuh','Diabolos','Cait Sith','Siren'},
}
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

-- Client job ability IDs identify the avatar, never its unlock level.
-- Carbuncle and Cait Sith also have moves outside their initial blocks.
local avatar = {}
local function pacts(name, first, last, extra)
    for id=first,last do avatar[0x200+id] = name end
    if extra then avatar[0x200+extra] = name end
end
pacts('Carbuncle',512,520,773)
pacts('Cait Sith',521,527,780)
pacts('Fenrir',528,539)
pacts('Ifrit',544,554)
pacts('Titan',560,570)
pacts('Leviathan',576,586)
pacts('Garuda',592,602)
pacts('Shiva',608,618)
pacts('Ramuh',624,634)
pacts('Diabolos',656,667)
pacts('Siren',960,970)

function Pet.smnCommand(id)
    return id >= 0x200+88 and id <= 0x200+90
end

function Pet.pact(res)
    return res.Id >= 0x200+512 and (res.RecastTimerId == 173 or res.RecastTimerId == 174)
end

function Pet.jobFor(id)
    if avatar[id] or Pet.smnCommand(id) then return Pet.SMN end
    if Pet.general(id) or id >= 0x200+672 then return Pet.BST end
end

function Pet.section(res)
    if Pet.pact(res) then
        return res.RecastTimerId == 173 and 'Blood Pact: Rage' or 'Blood Pact: Ward'
    end
    return Pet.ready(res) and 'Ready moves' or 'Commands'
end

local function normalize(name)
    return (name:lower():gsub('[%s_%-]',''))
end

local names = { {}, {} }
for _,groupName in ipairs(Beast.families) do
    for _,name in ipairs(Beast.members[groupName]) do names[Pet.BST][normalize(name)] = groupName end
end
for i=3,#Pet.avatars do
    local name = Pet.avatars[i]
    names[Pet.SMN][normalize(name)] = name
end

-- Only suggest a filter when every enabled path to this palette implies
-- the same group. A mixed OR or a generic rule can also match other pets.
function Pet.suggest(job, rules, page)
    local suggestion
    for _,rule in ipairs(rules or {}) do
        if rule.Enabled ~= false and rule.Target == page then
            local matched
            for _,c in ipairs(rule.Conditions) do
                if c.Field == 'Avatar' and c.Op == 'is' then
                    local groupName = names[job][normalize(c.Value)]
                    if not groupName or (suggestion and suggestion ~= groupName) then return end
                    suggestion, matched = groupName, true
                elseif rule.Any then
                    return
                end
            end
            if not matched then return end
        end
    end
    return suggestion
end

function Pet.filterFor(job, id, suggestion)
    local options = job == Pet.SMN and Pet.avatars or Pet.filters
    local wanted = avatar[id] or family[id]
    -- Keep an ungrouped move visible when reopening it on a family palette.
    if not id or Pet.general(id) or Pet.smnCommand(id) then wanted = suggestion end
    for i,name in ipairs(options) do
        if name == wanted then return i end
    end
    return id and 2 or 1
end

-- Check the live entity separately from the ability flags. They may update
-- on different frames while switching avatars.
local function currentPet(readName)
    local mm = AshitaCore:GetMemoryManager()
    local entity, party = mm:GetEntity(), mm:GetParty()
    if not party then return false end
    local id, index = Ammo.pet(entity, party:GetMemberTargetIndex(0))
    if not id or id == 0 then return false end
    if not readName then return true end
    local name = entity:GetName(index)
    return name and names[Pet.SMN][normalize(name)] or false
end

function Pet.active(expected)
    if expected then return currentPet(true) == expected end
    return currentPet(false)
end

function Pet.avatar(res)
    if Pet.pact(res) then return avatar[res.Id] end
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

function Pet.actions(manager, player, encoding, filter, selected, job)
    local smn = job == Pet.SMN
    local options = smn and Pet.avatars or Pet.filters
    local actions, labels, index = {}, {}, nil
    local active = smn and filter == 1 and currentPet(true)
    local function add(id, timer)
        if filter == 1 and not player:KnowsAbility(id) then return end
        if filter == 1 and smn and timer and avatar[id] ~= active then return end
        if filter > 2 and timer and (smn and avatar or family)[id] ~= options[filter] then return end
        local res = manager:GetAbilityById(id)
        if not res or res.Id ~= id or not res.Name or not res.Name[1] then return end
        if timer and res.RecastTimerId ~= timer then return end
        local label = encoding:ShiftJIS_To_UTF8(res.Name[1])
        if label == '' or label == '.' or label:lower() == 'unknown' then return end
        if Pet.ready(res) then
            local cost = Pet.cost(res)
            label = label .. '  (' .. (cost or '?') .. (cost == 1 and ' charge)' or ' charges)')
        elseif Pet.pact(res) then
            label = label .. '  (' .. res.ManaCost .. ' MP)'
        end
        table.insert(actions, res)
        table.insert(labels, label)
        if id == selected then index = #actions end
    end
    if smn then
        for i=88,90 do add(0x200+i) end
        for _,timer in ipairs({173,174}) do
            for i=512,1024 do
                local id = 0x200+i
                if avatar[id] then add(id,timer) end
            end
        end
    else
        for i=69,73 do add(0x200+i) end
        -- Include client moves outside our jug catalog in the unfiltered views.
        for i=672,1024 do add(0x200+i,102) end
    end
    return actions, labels, index
end

function Pet.macro(res, name, selectTarget)
    local target = '<me>'
    if res.Id == 0x200+69 or res.Id == 0x200+88 then
        target = selectTarget and '<stnpc>' or '<t>'
    elseif Pet.pact(res) then
        -- Wards can target an enemy, a single party member or the avatar.
        if bit.band(res.Targets, 0x20) ~= 0 then
            target = selectTarget and '<stnpc>' or '<t>'
        elseif bit.band(res.Targets, 0x04) ~= 0 then
            target = selectTarget and '<stpc>' or '<t>'
        end
    end
    return string.format('/pet "%s" %s', name, target)
end

return Pet
