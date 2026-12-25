-- The jug ID is the saved choice. Use the client resource for the actual
-- /equip spelling (often abbreviated), level and slot, not the display name.
local Beast = { ability = 0x200 + 0x55, pets = {}, byId = {} }
local function pet(id, name, jug, short)
    local entry = { id=id, name=name, jug=jug, label=short }
    entry.search = ('call' .. name .. ' ' .. jug .. ' ' .. id):lower():gsub('[%s%p]', '')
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

function Beast.resource(id)
    if not Beast.byId[id] then return end
    local res = AshitaCore:GetResourceManager():GetItemById(id)
    if res and res.Id == id and bit.band(res.Slots, 8) ~= 0 and res.Name[1] ~= '' then return res end
end

function Beast.count(id)
    local inventory = require('state.inventory')
    local data = inventory:GetItemData(id)
    local count = 0
    if data then
        for _,loc in ipairs(data.Locations) do
            local bag = loc.Container
            if bag == 0 or bag == 8 or (bag >= 10 and bag <= 16) then
                local item = inventory:GetItemTable(bag, loc.Index)
                if item and item.Id == id then count = count + item.Count end
            end
        end
    end
    return count
end

function Beast.blocked(res, ctx)
    if ctx.MainJob ~= 9 then return 'Job' end
    if res.Level > ctx.MainJobLevel then return 'Level' end
end

-- Never guess from the requested swap. Check the live ammo slot, including wardrobes.
local function equipped(inv, id)
    local slot = inv:GetEquippedItem(3)
    local loc = slot and slot.Index
    if not loc or loc <= 0 or loc >= 65535 or loc % 256 == 0 then return false end
    local item = inv:GetContainerItem(math.floor(loc / 256), loc % 256)
    return item and item.Id == id and item.Count > 0
end

local function ready(ctx, jug, ability, recast, owner, zone)
    if not require('adaptive').Context(ctx) then return false end
    local mm = AshitaCore:GetMemoryManager()
    local party, entity = mm:GetParty(), mm:GetEntity()
    local me = party:GetMemberTargetIndex(0)
    if not entity or not owner or owner == 0 or not zone or zone == 0
        or party:GetMemberServerId(0) ~= owner or entity:GetServerId(me) ~= owner
        or party:GetMemberZone(0) ~= zone then return false end
    if Beast.blocked(jug, ctx) or not require('state.player'):KnowsAbility(ability.Id) then
        Message('Call Beast requires BST level ' .. jug.Level .. ' or higher for this jug.')
        return false
    end
    if entity:GetPetTargetIndex(me) ~= 0 then
        Message('You already have a pet.')
        return false
    end
    if recast(ability.RecastTimerId) ~= 0 then
        Message('Call Beast is on cooldown.')
        return false
    end
    return true
end

local pending, lastCall = false, -1
local function summon(id, recast, send)
    local jug = Beast.resource(id)
    local ability = AshitaCore:GetResourceManager():GetAbilityById(Beast.ability)
    if not jug or not ability or ability.Name[1] ~= 'Call Beast' then
        return Message('Call Beast or jug data unavailable.')
    end
    local mm = AshitaCore:GetMemoryManager()
    local party, inv = mm:GetParty(), mm:GetInventory()
    if not party or not inv then return end
    local owner, zone = party:GetMemberServerId(0), party:GetMemberZone(0)
    local ctx = {}
    if not ready(ctx, jug, ability, recast, owner, zone) then return end
    if not equipped(inv, id) then
        if Beast.count(id) == 0 then return Message('No ' .. Beast.byId[id].jug .. ' available.') end
        local name = require('gdifonts.encoding'):ShiftJIS_To_UTF8(jug.Name[1])
        send(string.format('/equip ammo "%s"', name))
        -- One bounded wait for this press only. Never retry a command or
        -- substitute another jug, even if the previous ammo was also a jug.
        local deadline = os.clock() + 2
        for i = 1, 20 do
            coroutine.sleep(0.1)
            if os.clock() > deadline then break end
            if not ready(ctx, jug, ability, recast, owner, zone) then return end
            if equipped(inv, id) then break end
        end
        if os.clock() > deadline or not equipped(inv, id) then
            return Message('Could not confirm ' .. Beast.byId[id].jug .. ' in Ammo. Call cancelled.')
        end
    end
    lastCall = os.clock()
    send('/ja "Call Beast" <me>')
end

function Beast.run(id, recast, send)
    if pending or os.clock() - lastCall < 1 then return end
    pending = true
    local ok, err = pcall(summon, id, recast, send)
    pending = false
    if not ok then error(err) end
end

return Beast
