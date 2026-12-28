-- Per-slot candidates use the ordinary updaters, including their cost overrides.
-- Only the visible priority prefix is evaluated. No commands run during selection.
local player = require('state.player');
local Adaptive = {};
Adaptive.__index = Adaptive;

Adaptive.Rules = {
    { 'Job', 'Job cannot use action', true },
    { 'Level', 'Level too low', true },
    { 'Unknown', 'Action not learned or available', true },
    { 'Missing', 'Item missing or depleted', true },
    { 'Cost', 'Insufficient MP, TP or tools', false },
    { 'Recast', 'On cooldown', false },
    { 'Buff', 'Required spell buff missing', false },
};

function Adaptive.Defaults(source)
    local result = {};
    for _,rule in ipairs(Adaptive.Rules) do
        local key = rule[1];
        result[key] = rule[3];
        if source and source[key] ~= nil then result[key] = source[key]; end
    end
    return result;
end

-- Respect a lower cap from either live view. Job IDs must agree with the
-- binding manager before using a lower-priority action (especially an item).
function Adaptive.Context(out)
    local job = player:GetJobData();
    if not player:GetLoggedIn() or not job then return false; end
    local mem = AshitaCore:GetMemoryManager();
    local p, party = mem:GetPlayer(), mem:GetParty();
    if not p or not party or p:GetLoginStatus() ~= 2 or party:GetMemberTargetIndex(0) == 0 then return false; end
    local zoning = p:GetIsZoning();
    if zoning ~= 0 and zoning ~= false then return false; end
    local main, sub = p:GetMainJob(), p:GetSubJob();
    if main < 1 or main ~= job.MainJob or sub ~= job.SubJob
        or party:GetMemberMainJob(0) ~= main or party:GetMemberSubJob(0) ~= sub then return false; end
    local level = math.min(p:GetMainJobLevel(), party:GetMemberMainJobLevel(0), job.MainJobLevel);
    local subLevel = 0;
    if level < 1 then return false; end
    if sub > 0 then
        subLevel = math.min(p:GetSubJobLevel(), party:GetMemberSubJobLevel(0), job.SubJobLevel, math.floor(level / 2));
        if subLevel < 1 and level > 1 then return false; end
    end
    out.MainJob, out.SubJob, out.MainJobLevel, out.SubJobLevel = main, sub, level, subLevel;
    return true;
end

function Adaptive.New(binding, updaters, base)
    return setmetatable({ binding=binding, updaters=updaters, base=base, context={}, rows={} }, Adaptive);
end

function Adaptive:Destroy()
    for _,row in pairs(self.rows) do row.updater:Destroy(); end
    self.rows = {};
end

function Adaptive:Prepare(i, entry)
    local factory = self.updaters[entry.ActionType];
    if not factory or entry.ActionType == 'Empty' or not entry.Macro
        or (#entry.Macro == 0 and not entry.JugId and not entry.RewardFood and entry.ActionType ~= 'Outfit') then return; end
    local row = {
        State={ Name=entry.Label, Hotkey=self.base.Hotkey, HotkeyLabel=self.base.HotkeyLabel },
        rules=Adaptive.Defaults(entry.Fallback), updater=factory:New(),
    };
    row.updater:Initialize(row, entry);
    self.rows[i] = row;
    return row;
end

local function Resolve(self)
    local ctx = self.context;
    local main, sub = ctx.MainJob, ctx.SubJob;
    if not Adaptive.Context(ctx) then return; end
    if main ~= ctx.MainJob or sub ~= ctx.SubJob then self:Destroy(); end
    for i,entry in ipairs(self.binding.Entries) do
        local row = self.rows[i] or self:Prepare(i, entry);
        if not row then return; end
        row.updater:Tick(ctx);
        local s, rules = row.State, row.rules;
        if entry.ActionType == 'Spell' and s.Blocked == 'Unknown' and row.updater.Resource.Skill ~= 43
            and player:KnowsSpell(row.updater.Resource) then
            -- A learned spell disappeared from the live list during a transition.
            return;
        end
        if s.Uncertain or s.Available == nil then return; end
        local reason = s.Blocked or (s.Missing and 'Missing') or (not s.Available and 'Unknown');
        if reason then
            if not rules[reason] then return; end
        elseif not ((s.Cooling and rules.Recast) or (s.CostMissing and rules.Cost)
            or (s.BuffMissing and rules.Buff)) then
            if s.CostMissing then s.Ready = false; end
            return entry, s;
        end
    end
end

-- Single and double displays share the binding, but have distinct elements.
-- A change between draw and press must not silently substitute a consumable.
local shown = setmetatable({}, { __mode='k' });
function Adaptive:Select(activate)
    local ok, entry, state = pcall(Resolve, self);
    if not ok then
        if not self.failed then print('[VanaCrossBar] Adaptive binding unavailable: ' .. tostring(entry)); end
        self.failed = true;
        entry, state = nil, nil;
    else
        self.failed = nil;
    end
    if activate then
        local previous = shown[self.binding];
        if previous ~= nil and previous ~= entry then return; end
    else
        shown[self.binding] = entry or false;
    end
    return entry, state;
end

return Adaptive;
