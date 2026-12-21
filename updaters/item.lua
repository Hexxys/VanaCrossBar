local Updater = {};

local inventory   = require('state.inventory');
local enchanted = require('enchanted');

--Item timer is in full seconds not frames.
local function RecastToString(timer)
    if (timer < 1) then
        return nil;
    end

    if (timer >= 3600) then
        local h = math.floor(timer / (3600));
        local m = math.floor(timer / 60);
        return string.format('%i:%02i', h, m);
    elseif (timer >= 60) then
        local m = math.floor(timer / 60);
        local s = math.fmod(timer, 60);
        return string.format('%i:%02i', m, s);
    else
        return string.format('%i', timer);
    end
end

local function GetItemRecast(itemId)
    local containers = T{ 0, 3 };
    local itemCount = 0;
    local itemData = inventory:GetItemData(itemId);
    if (itemData ~= nil) then
        for _,itemEntry in ipairs(itemData.Locations) do
            if (containers:contains(itemEntry.Container)) then
                itemCount = itemCount + inventory:GetItemTable(itemEntry.Container, itemEntry.Index).Count;
            end
        end
    end

    return itemCount;
end

local function GetEquipmentRecast(itemResource)
    local containers = T{ 0, 8, 10, 11, 12, 13, 14, 15, 16 };
    local itemCount = 0;
    local itemData = inventory:GetItemData(itemResource.Id);
    local lowestRecast = -1;
    if (itemData ~= nil) then
        local currentTime = enchanted.Now();
        if not currentTime then return 0, nil, true; end
        for _,itemEntry in ipairs(itemData.Locations) do
            if (containers:contains(itemEntry.Container)) then
                local item = inventory:GetItemTable(itemEntry.Container, itemEntry.Index);
                local useTime = struct.unpack('L', item.Extra, 5) - currentTime;
                if (useTime < 0) then
                    useTime = 0;
                elseif (useTime == 0) then
                    useTime = 1;
                end

                local equipTime;
                if (item.Flags == 5) then
                    equipTime = struct.unpack('L', item.Extra, 9) - currentTime;
                    if (equipTime < 0) then
                        equipTime = 0;
                    elseif (equipTime == 0) then
                        equipTime = 1;
                    end
                else
                    equipTime = itemResource.CastDelay;
                end

                local recast = math.max(useTime, equipTime);
                if (lowestRecast == -1) or (recast < lowestRecast) then
                    lowestRecast = recast;
                end

                itemCount = itemCount + item.Count;
            end
        end
    end

    return itemCount, RecastToString(lowestRecast);
end


function Updater:New()
    local o = {};
    setmetatable(o, self);
    self.__index = self;
    return o;
end

function Updater:Initialize(element, binding)
    self.State = element.State;
    self.Resource      = AshitaCore:GetResourceManager():GetItemById(binding.Id);

    if binding.EquipFirst and enchanted.Supports(self.Resource) then
        self.Copy = {};
        return;
    end
    if (bit.band(self.Resource.Flags, 0x800) ~= 0) then
        self.RecastFunction = GetEquipmentRecast:bind1(self.Resource);
    else
        self.RecastFunction = GetItemRecast:bind1(self.Resource.Id);
    end
end

function Updater:Destroy()

end

function Updater:Tick(context)
    if context and bit.band(self.Resource.Flags, 0x800) ~= 0 then
        self.State.Blocked = nil;
        if bit.band(self.Resource.Jobs, bit.lshift(1, context.MainJob)) == 0 then
            self.State.Blocked = 'Job';
        elseif self.Resource.Level > context.MainJobLevel then
            self.State.Blocked = 'Level';
        end
    end
    if self.Copy then
        local copy, reason = enchanted.Select(self.Resource, nil, nil, self.Copy);
        local seconds = copy and math.max(copy.cooldown, copy.delay) or 0;
        self.State.Uncertain = reason == 'unknown';
        self.State.Missing = copy == nil;
        -- Equipping and waiting for equip delay belong to this same choice.
        self.State.Cooling = copy ~= nil and copy.cooldown > 0;
        self.State.Available = copy ~= nil;
        self.State.Ready = copy ~= nil and copy.worn and seconds == 0;
        self.State.Cost = reason == 'empty' and '0' or '';
        if copy and self.Resource.MaxCharges ~= 255 then
            self.State.Cost = tostring(copy.charges);
        end
        self.State.Recast = RecastToString(seconds) or '';
        self.State.Skillchain = nil;
        return;
    end
    local count, recastTimer, uncertain = self.RecastFunction();
    self.State.Uncertain = uncertain;
    self.State.Missing = count == 0;
    self.State.Cooling = recastTimer ~= nil;
    
    self.State.Available = true;
    if (bit.band(self.Resource.Flags, 0x800) == 0) then
        self.State.Cost = tostring(count);
    else
        self.State.Cost = '';
    end
    self.State.Ready = (count > 0) and (recastTimer == nil);
    if (recastTimer ~= nil) then
        self.State.Recast = recastTimer;
    else
        self.State.Recast = '';
    end
    self.State.Skillchain = nil;
end

return Updater;