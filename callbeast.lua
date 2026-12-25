-- The jug ID is the saved choice. Use the client resource for the actual
-- /equip spelling (often abbreviated), level and slot, not the display name.
local Beast = { ability = 0x200 + 0x55, pets = {}, byId = {} }
local function pet(id, name, jug, short)
    local entry = { id=id, name=name, jug=jug, label=short }
    entry.search = (name .. ' ' .. jug .. ' ' .. id):lower():gsub('[%s%p]', '')
    Beast.pets[#Beast.pets+1], Beast.byId[id] = entry, entry
end

pet(17860, 'Hare Familiar', 'Carrot Broth', 'Hare')
pet(17864, 'Sheep Familiar', 'Herbal Broth', 'Sheep')
pet(17876, 'Crab Familiar', 'Fish Broth', 'Crab')
pet(17877, 'Courier Carrie', 'Fish Oil Broth', 'Carrie')
pet(17882, 'Homunculus', "Alchemist's Water", 'Homunculus')
pet(17868, 'Flowerpot Bill', 'Humus', 'Bill')
pet(17870, 'Tiger Familiar', 'Meat Broth', 'Tiger')
pet(17885, 'Flytrap Familiar', 'Grasshopper Broth', 'Flytrap')
pet(17866, 'Lizard Familiar', 'Carrion Broth', 'Lizard')
pet(17862, 'Mayfly Familiar', 'Bug Broth', 'Mayfly')
pet(17887, 'Eft Familiar', 'Mole Broth', 'Eft')
pet(17880, 'Funguar Familiar', 'Seedbed Soil', 'Funguar')
pet(17872, 'Beetle Familiar', 'Tree Sap', 'Beetle')
pet(17891, 'Antlion Familiar', 'Antica Broth', 'Antlion')
pet(17889, 'Mite Familiar', 'Blood Broth', 'Mite')
pet(17861, 'Keeneared Steffi', 'Famous Carrot Broth', 'Steffi')
pet(17865, 'Lullaby Melodia', 'Singing Herbal Broth', 'Melodia')
pet(17869, 'Flowerpot Ben', 'Rich Humus', 'Ben')
pet(17871, 'Saber Siravarde', 'Warm Meat Broth', 'Siravarde')
pet(17863, 'Shellbuster Orob', 'Quadav Bug Broth', 'Orob')
pet(17867, 'Coldblood Como', 'Cold Carrion Broth', 'Como')
pet(17886, 'Voracious Audrey', 'Noisy Grasshopper Broth', 'Audrey')
pet(17888, 'Ambusher Allie', 'Lively Mole Broth', 'Allie')
pet(17873, 'Panzer Galahad', 'Scarlet Sap', 'Galahad')
pet(17890, 'Lifedrinker Lars', 'Clear Blood Broth', 'Lars')
pet(17892, 'Chopsuey Chucky', 'Fragrant Antica Broth', 'Chucky')
pet(17884, 'Amigo Sabotender', 'Sun Water', 'Amigo')

return Beast
