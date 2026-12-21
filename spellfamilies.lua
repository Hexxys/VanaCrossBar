-- Match complete English resource names, never prefixes (Fire vs. Firaga).
-- Keep only IDs between editor sessions. Unlearned tiers remain editable.
local Families = {};
local roots = {
    'Fire','Blizzard','Aero','Stone','Thunder','Water',
    'Firaga','Blizzaga','Aeroga','Stonega','Thundaga','Waterga',
    'Flare','Freeze','Tornado','Quake','Burst','Flood',
    'Cure','Curaga','Cura','Raise','Reraise','Regen','Refresh',
    'Protect','Shell','Protectra','Shellra','Haste','Phalanx',
    'Dia','Bio','Diaga','Poison','Poisonga','Sleep','Sleepga',
    'Slow','Paralyze','Blind','Gravity','Distract','Frazzle',
    'Drain','Aspir','Enfire','Enblizzard','Enaero','Enstone','Enthunder','Enwater',
};
local ninja = {
    'Katon','Hyoton','Huton','Doton','Raiton','Suiton',
    'Utsusemi','Hojo','Kurayami','Jubaku','Dokumori','Tonko','Monomi',
};
local cached;
function Families.List()
    if cached then return cached; end
    local byName, groups = {}, {};
    local manager = AshitaCore:GetResourceManager();
    for i=1,0x400 do
        local res = manager:GetSpellById(i);
        if res and res.Name and res.Name[1] and res.Index > 0 then
            byName[res.Name[1]:lower()] = res.Index;
        end
    end
    local function add(names, suffixes)
        for _,name in ipairs(names) do
            local ids = {};
            for _,suffix in ipairs(suffixes) do
                local id = byName[(name .. suffix):lower()];
                if id then ids[#ids+1] = id; end
            end
            if #ids > 1 then groups[#groups+1] = { Name=name, Ids=ids }; end
        end
    end
    add(roots, {' VI',' V',' IV',' III',' II',''});
    add(ninja, {': San',': Ni',': Ichi'});
    table.sort(groups, function(a,b) return a.Name < b.Name; end);
    cached = groups;
    return groups;
end
return Families;
