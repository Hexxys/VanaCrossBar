-- The jug ID is the saved choice. Use the client resource for the actual
-- /equip spelling (often abbreviated), level and slot, not the display name.
local Beast = { ability = 0x200 + 0x55, pets = {}, byId = {} }
Beast.names, Beast.families, Beast.members = {}, {}, {}
local function pet(id, name, jug, short, family)
    if not Beast.members[family] then
        Beast.families[#Beast.families+1] = family
        Beast.members[family] = {}
    end
    table.insert(Beast.members[family], name)
    table.insert(Beast.names, name)
    local entry = { id=id, name=name, jug=jug, label=short }
    entry.search = (name .. ' ' .. jug .. ' ' .. id):lower():gsub('[%s%p]', '')
    Beast.pets[#Beast.pets+1], Beast.byId[id] = entry, entry
end

pet(17860, 'Hare Familiar', 'Carrot Broth', 'Hare', 'Rabbit')
pet(17864, 'Sheep Familiar', 'Herbal Broth', 'Sheep', 'Sheep')
pet(17876, 'Crab Familiar', 'Fish Broth', 'Crab', 'Crab')
pet(17877, 'Courier Carrie', 'Fish Oil Broth', 'Carrie', 'Crab')
pet(17882, 'Homunculus', "Alchemist's Water", 'Homunculus', 'Mandragora')
pet(17868, 'Flowerpot Bill', 'Humus', 'Bill', 'Mandragora')
pet(17870, 'Tiger Familiar', 'Meat Broth', 'Tiger', 'Tiger')
pet(17885, 'Flytrap Familiar', 'Grasshopper Broth', 'Flytrap', 'Flytrap')
pet(17866, 'Lizard Familiar', 'Carrion Broth', 'Lizard', 'Lizard')
pet(17862, 'Mayfly Familiar', 'Bug Broth', 'Mayfly', 'Fly')
pet(17887, 'Eft Familiar', 'Mole Broth', 'Eft', 'Eft')
pet(17880, 'Funguar Familiar', 'Seedbed Soil', 'Funguar', 'Funguar')
pet(17872, 'Beetle Familiar', 'Tree Sap', 'Beetle', 'Beetle')
pet(17891, 'Antlion Familiar', 'Antica Broth', 'Antlion', 'Antlion')
pet(17889, 'Mite Familiar', 'Blood Broth', 'Mite', 'Diremite')
pet(17861, 'Keeneared Steffi', 'Famous Carrot Broth', 'Steffi', 'Rabbit')
pet(17865, 'Lullaby Melodia', 'Singing Herbal Broth', 'Melodia', 'Sheep')
pet(17869, 'Flowerpot Ben', 'Rich Humus', 'Ben', 'Mandragora')
pet(17871, 'Saber Siravarde', 'Warm Meat Broth', 'Siravarde', 'Tiger')
pet(17863, 'Shellbuster Orob', 'Quadav Bug Broth', 'Orob', 'Fly')
pet(17867, 'Coldblood Como', 'Cold Carrion Broth', 'Como', 'Lizard')
pet(17886, 'Voracious Audrey', 'Noisy Grasshopper Broth', 'Audrey', 'Flytrap')
pet(17888, 'Ambusher Allie', 'Lively Mole Broth', 'Allie', 'Eft')
pet(17873, 'Panzer Galahad', 'Scarlet Sap', 'Galahad', 'Beetle')
pet(17890, 'Lifedrinker Lars', 'Clear Blood Broth', 'Lars', 'Diremite')
pet(17892, 'Chopsuey Chucky', 'Fragrant Antica Broth', 'Chucky', 'Antlion')
pet(17884, 'Amigo Sabotender', 'Sun Water', 'Amigo', 'Sabotender')

table.sort(Beast.names)
table.sort(Beast.families)
return Beast
