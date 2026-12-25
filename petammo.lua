-- Only explicit presses run commands. Picker, HUD and adaptive rows use
-- the same read-only choice and stock checks as the activation path.
local Beast = require('callbeast')
local Ammo = { reward = 0x200 + 0x4E, foods = {}, byId = {} }
Ammo.highest = { id='highest', name='Highest available', label='Reward', search='highestavailableauto' }
for i, tier in ipairs({ 'Alpha', 'Beta', 'Gamma', 'Delta', 'Epsilon', 'Zeta', 'Eta', 'Theta' }) do
    local id = 17015 + i
    local food = { id=id, name='Pet Food ' .. tier, label=tier, search='petfood' .. tier:lower() .. 'biscuit' .. id }
    Ammo.foods[i], Ammo.byId[id] = food, food
end

function Ammo.valid(ability, choice)
    if ability == Ammo.reward then return choice == 'highest' or Ammo.byId[choice] ~= nil end
    return ability == Beast.ability and Beast.byId[choice] ~= nil
end

-- Cache successful lookups only. No item scans in the render loop.
local resources = {}
function Ammo.resource(id)
    if resources[id] then return resources[id] end
    if not Ammo.byId[id] and not Beast.byId[id] then return end
    local res = AshitaCore:GetResourceManager():GetItemById(id)
    if res and res.Id == id and bit.band(res.Slots, 8) ~= 0 and res.Name[1] ~= '' then
        resources[id] = { Id=id, Level=res.Level, Jobs=res.Jobs, name=res.Name[1] }
        return resources[id]
    end
end

local inventory
function Ammo.count(id)
    inventory = inventory or require('state.inventory')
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

function Ammo.blocked(res, ctx)
    if Ammo.byId[res.Id] then
        if ctx.MainJob ~= 9 and ctx.SubJob ~= 9 then return 'Job' end
        if res.Jobs and bit.band(res.Jobs, bit.lshift(1, ctx.MainJob)) == 0 then return 'Job' end
    elseif ctx.MainJob ~= 9 then
        return 'Job'
    end
    if res.Level > ctx.MainJobLevel then return 'Level' end
end

function Ammo.resolve(choice, ctx)
    if choice ~= 'highest' then
        local res = Ammo.resource(choice)
        if not res then return nil, 0, 'Unknown' end
        return res, Ammo.count(choice), Ammo.blocked(res, ctx)
    end
    local reason = 'Missing'
    for i = #Ammo.foods, 1, -1 do
        local id = Ammo.foods[i].id
        local count = Ammo.count(id)
        if count > 0 then
            local res = Ammo.resource(id)
            if res then
                reason = Ammo.blocked(res, ctx)
                if not reason then return res, count end
            end
        end
    end
    return nil, 0, reason
end

-- Return 0 for no pet, nil if the current entity cannot be confirmed.
function Ammo.pet(entity, me)
    if not entity or not me or me == 0 then return end
    local index = entity:GetPetTargetIndex(me)
    if index == 0 then return 0 end
    if index and index > 0 and index < 0x900 and (entity:GetHPPercent(index) or 0) > 0 then
        local id = entity:GetServerId(index)
        if id and id > 0 then return id, index end
    end
end

-- Never guess from the requested swap. Check the live ammo slot, including wardrobes.
local function equipped(inv, id)
    local slot = inv:GetEquippedItem(3)
    local loc = slot and slot.Index
    if not loc or loc <= 0 or loc >= 65535 or loc % 256 == 0 then return false end
    local item = inv:GetContainerItem(math.floor(loc / 256), loc % 256)
    return item and item.Id == id and item.Count > 0
end

local function use(abilityId, choice, recast, send)
    if not Ammo.valid(abilityId, choice) then return end
    local reward = abilityId == Ammo.reward
    local name = reward and 'Reward' or 'Call Beast'
    local ability = AshitaCore:GetResourceManager():GetAbilityById(abilityId)
    if not ability or ability.Name[1] ~= name then return Message(name .. ' data unavailable.') end
    local mm = AshitaCore:GetMemoryManager()
    local party, inv = mm:GetParty(), mm:GetInventory()
    local ctx = {}
    local adaptive = require('adaptive')
    if not party or not inv or not adaptive.Context(ctx) then return end
    local owner, zone = party:GetMemberServerId(0), party:GetMemberZone(0)
    local res, count, blocked = Ammo.resolve(choice, ctx)
    if not res then
        return Message(choice == 'highest' and 'No usable pet food available.' or 'Ammo data unavailable.')
    end
    local id = res.Id
    local item = reward and Ammo.byId[id].name or Beast.byId[id].jug
    if blocked then return Message('Cannot equip ' .. item .. ' at your current job or level.') end
    local petId
    local function ready()
        local entity, me = mm:GetEntity(), party:GetMemberTargetIndex(0)
        if not entity or not owner or owner == 0 or not zone or zone == 0
            or party:GetMemberServerId(0) ~= owner or entity:GetServerId(me) ~= owner
            or party:GetMemberZone(0) ~= zone or Ammo.blocked(res, ctx) then return false end
        if not require('state.player'):KnowsAbility(abilityId) then
            Message(name .. ' is unavailable.')
            return false
        end
        if reward then
            local current = Ammo.pet(entity, me)
            if not current or current == 0 or (petId and petId ~= current) then
                Message(petId and 'Pet changed. Reward cancelled.' or 'Reward requires an active pet.')
                return false
            end
            petId = current
        elseif entity:GetPetTargetIndex(me) ~= 0 then
            Message('You already have a pet.')
            return false
        end
        if recast(ability.RecastTimerId) ~= 0 then
            Message(name .. ' is on cooldown.')
            return false
        end
        return true
    end
    if not ready() then return end
    if not equipped(inv, id) then
        if count == 0 then return Message('No ' .. item .. ' available.') end
        local short = require('gdifonts.encoding'):ShiftJIS_To_UTF8(res.name)
        send(string.format('/equip ammo "%s"', short))
        -- Pin the exact item for this press. A failed swap must not use
        -- stale ammo or reselect another tier mid-macro.
        local deadline = os.clock() + 2
        for i = 1, 20 do
            coroutine.sleep(0.1)
            if os.clock() > deadline then break end
            if not adaptive.Context(ctx) or not ready() then return end
            if equipped(inv, id) then break end
        end
        if os.clock() > deadline or not equipped(inv, id) then
            return Message('Could not confirm ' .. item .. ' in Ammo. ' .. name .. ' cancelled.')
        end
    end
    send('/ja "' .. name .. '" <me>')
    return true
end

-- Both commands share Ammo. Prevent overlapping swaps, but debounce each
-- ability separately so calling a pet does not lock out Reward.
local pending, lastUse = false, {}
function Ammo.run(abilityId, choice, recast, send)
    if pending or os.clock() - (lastUse[abilityId] or -1) < 1 then return end
    pending = true
    local ok, sent = pcall(use, abilityId, choice, recast, send)
    pending = false
    if not ok then error(sent) end
    if sent == true then lastUse[abilityId] = os.clock() end
end

return Ammo
