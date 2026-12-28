local Combos = require('combos');
local d3d8 = require('d3d8');
local d3d8_device = d3d8.get_device();
local encoding = require('gdifonts.encoding');
local ffi = require('ffi');
local imgui = require('imgui');
local Adaptive = require('adaptive');
local Families = require('spellfamilies');
local Catalog = require('bindcatalog');
local Wardrobe = require('wardrobe');
local Emotes = require('vcbemotes');
local Commands = require('commandactions');
local EquipFirst = require('equipfirst');
local Beast = require('callbeast');
local Ammo = require('petammo');
local Pet = require('petcommands');
local header = { 1.0, 0.75, 0.55, 1.0 };
local activeHeader = { 0.5, 1.0, 0.5, 1.0 };
local state = { IsOpen={ false } };
local Slot=require('bindingslot')
local draftEdit,slot
local wsmap = require('resources.wsmap');
local Setup = {};
local Update = {};
local ActionTypes = T{ 'Ability', 'Command', 'Emote', 'Empty', 'Item', 'Macro', 'Spell', 'Trust', 'Weaponskill', 'Pet command', 'Outfit' };
local TypeIndex = {};
for i,kind in ipairs(ActionTypes) do TypeIndex[kind] = i; end


local function CheckBox(display, field)
    local displayName = display;
    local fieldName = display;
    if (field ~= nil) then
        fieldName = field;
    end
    if (imgui.Checkbox(string.format('%s##Binding_%s', displayName, displayName), { state.Components[fieldName] })) then
        state.Components[fieldName] = not state.Components[fieldName];
    end
end

local function ComboBox(displayName, varName, color)
    if (state.Combos[varName] == nil) then
        state.Combos[varName] = T{};
    end
    if (state.Indices[varName] == nil) then
        state.Indices[varName] = 1;
    end

    if (color == nil) then color = header; end
    imgui.TextColored(color, displayName);
    local commandPicker = varName == 'Action' and state.Indices.Type == TypeIndex.Command;
    local petPicker = varName == 'Action' and state.Indices.Type == TypeIndex['Pet command'];
    if varName == 'PetFilter' then
        imgui.SetNextItemWidth(-40); -- Reserve room for the inline help.
    elseif commandPicker or petPicker then
        imgui.SetNextItemWidth(-1);
    end
    local text = state.Combos[varName][state.Indices[varName]];
    if (text == nil) then text = 'N/A'; end
    if (imgui.BeginCombo(string.format('##%s', displayName), text, ImGuiComboFlags_None)) then
        local entries = state.Combos[varName];
        local matches;
        if varName == 'Action' and state.Search then
            imgui.SetNextItemWidth(-1);
            local kind = state.Combos.Type[state.Indices.Type];
            local byName = commandPicker or kind == 'Emote' or kind == 'Outfit';
            local hint = kind == 'Outfit' and 'Filter outfits' or byName and 'Name or /command' or 'Filter by name or ID';
            imgui.InputTextWithHint('##FilterAction', hint, state.Search, 96, 0);
            local query = state.Search[1]:lower();
            if query ~= '' then
                if state.LastQuery ~= query then
                    state.LastQuery = query;
                    state.Matches = {};
                    local id = not byName and tonumber(query);
                    for i,label in ipairs(entries) do
                        local search = byName and state.ActionResources[i].search or label:lower();
                        if search:find(query, 1, true)
                            or (id and Catalog.Id(kind, state.ActionResources[i]) == id) then
                            state.Matches[#state.Matches + 1] = i;
                        end
                    end
                end
                matches = state.Matches;
            end
        end
        local group;
        local count = matches and #matches or #entries;
        for row = 1,count do
            local index = matches and matches[row] or row;
            local section = commandPicker and state.ActionResources[index].group
                or petPicker and Pet.section(state.ActionResources[index]);
            if section and group ~= section then
                if group then imgui.Separator(); end
                group = section;
                imgui.TextColored(header, group);
            end
            local isSelected = index == state.Indices[varName];
            if imgui.Selectable(entries[index], isSelected) and not isSelected then
                state.Indices[varName] = index;
                if Update[varName] then Update[varName](entries[index]); end
            end
        end
        if count == 0 then imgui.Text('No matches'); end
        imgui.EndCombo();
    elseif varName == 'Action' and state.Search then
        state.Search[1] = '';
    end
end

local function AdvanceCombo(varName)
    if #state.Combos[varName] == 0 then return; end
    local index = state.Indices[varName] + 1;
    if (index > #state.Combos[varName]) then
        index = 1;
    end
    state.Indices[varName] = index;
    local updateFunction = Update[varName];
    if updateFunction then
        updateFunction(state.Combos[varName][index]);
    end
end

local function DecrementCombo(varName)
    if #state.Combos[varName] == 0 then return; end
    local index = state.Indices[varName] - 1;
    if (index <= 0) then
        index = #state.Combos[varName];
    end

    state.Indices[varName] = index;
    local updateFunction = Update[varName];
    if updateFunction then
        updateFunction(state.Combos[varName][index]);
    end
end

local function UpdateMacroImage()
    state.Texture = nil;
    if (state.MacroImage == nil) then
        return;
    end
    local tx = gTextureCache:GetTexture(state.MacroImage[1]);
    if tx then
        state.Texture = tx.Texture;
    end
end

Setup.Macro = function(skipUpdate)
    state.Combos.Action, state.ActionResources, state.Indices.Action = {}, {}, 0;
    state.Search = nil;
    state.SelectedIndex = math.min(state.SelectedIndex, 2);
    if not skipUpdate then
        state.MacroText, state.MacroLabel = { '' }, { '' };
        state.MacroImage, state.CostOverride = { 'misc/command.png' }, { '' };
        UpdateMacroImage();
    end
end

Setup.Command = function(skipUpdate, binding)
    local pages = draftEdit and draftEdit.pages or select(3, gBindings:Current()).Palettes;
    state.ActionResources, state.Combos.Action, state.Indices.Action =
        Commands.options(pages, binding, gSettings.DefaultSelectTarget);
    if not state.Indices.Action then
        state.Indices.Type = TypeIndex.Macro;
        Setup.Macro(true);
        return;
    end
    state.Search, state.LastQuery, state.Matches = { '' }, nil, nil;
    if not skipUpdate then
        state.MacroImage = { 'misc/command.png' };
        state.CostOverride = { '' };
        UpdateMacroImage();
        Update.Action();
    end
end

local function CommandPreview()
    local action = state.ActionResources[state.Indices.Action];
    imgui.Separator();
    if action.toggle or action.engageOnly then
        imgui.TextColored(header, 'Idle with a target');
        imgui.TextUnformatted(Commands.engage);
        imgui.TextColored(header, 'In combat');
        if action.toggle then
            imgui.TextUnformatted(Commands.disengage);
            imgui.TextDisabled('No target needed to disengage.');
        else
            imgui.TextDisabled('No action. Stay engaged.');
        end
    else
        imgui.TextColored(header, 'On press');
        imgui.PushTextWrapPos(0);
        imgui.TextUnformatted(action.macro);
        imgui.PopTextWrapPos();
        if action.help then imgui.TextWrapped(action.help); end
    end
    imgui.Separator();
    imgui.TextDisabled('For custom lines, choose Macro.');
end

Setup.Outfit = function(skipUpdate, binding)
    state.OutfitRequest = Wardrobe.list();
    state.OutfitId = binding and binding.Outfit;
    state.ActionResources, state.Combos.Action, state.Indices.Action = {}, {}, 0;
    state.Search, state.LastQuery, state.Matches = { '' }, nil, nil;
    state.CostOverride, state.MacroText = nil, nil;
    if not skipUpdate then Update.Empty(); end
end

Update.Outfit = function(index)
    local row = state.ActionResources[index];
    state.OutfitId, state.MacroLabel = row.uid, { row.label };
    state.MacroText, state.MacroImage, state.CostOverride = nil, { 'misc/command.png' }, nil;
    UpdateMacroImage();
end

local function OutfitPicker()
    local r = state.OutfitRequest;
    if r.done and not r.error and not r.built then
        r.built = true;
        local rows = r.rows;
        rows[#rows+1] = { uid='restore', label='Restore previous look', search='restore previous look' };
        rows[#rows+1] = { uid='clear', label='Clear style', search='clear style' };
        state.ActionResources = rows;
        for i,row in ipairs(rows) do
            state.Combos.Action[i] = i <= #rows-2 and ('Apply / '..row.label) or row.label;
            if row.uid == state.OutfitId then state.Indices.Action = i; end
        end
        if not state.OutfitId and #rows > 2 then
            state.Indices.Action = 1;
            Update.Outfit(1);
        end
    end
    if not r.done then
        imgui.TextDisabled('Reading VanaWardrobe...');
    elseif r.error then
        imgui.TextWrapped(r.error);
    else
        ComboBox('Outfit', 'Action', state.SelectedIndex == 3 and activeHeader or header);
        if state.Indices.Action == 0 then
            imgui.TextWrapped(state.OutfitId and 'Missing on this character. Choose another look.'
                or 'Save an outfit in VanaWardrobe or select a style control.');
        else
            imgui.TextDisabled('Appearance only. Tracks renames.');
        end
    end
    if r.done and imgui.Button('Refresh outfits') then
        Setup.Outfit(true, { Outfit=state.OutfitId });
    end
end

Setup.Emote = function(skipUpdate, binding)
    state.ActionResources, state.Combos.Action = Emotes.entries, Emotes.labels;
    state.Indices.Action = Emotes.index[binding and binding.Emote or '/wave'] or 0;
    state.Search, state.LastQuery, state.Matches = { '' }, nil, nil;
    if not skipUpdate then Update.Action(); end
end

Setup.Empty = function()
    state.Combos.Action = T{};
    state.Indices.Action = 0;
    Update.Empty();
end

local function LoadActions(kind, selectedId)
    state.ActionResources, state.Combos.Action, state.Indices.Action =
        Catalog.Build(kind, state.ShowAll, selectedId);
    state.Search = { '' };
    state.LastQuery, state.Matches = nil, nil;
    if not selectedId then Update.Action(); end
end

local function LoadPetCommands(selected, previous)
    local filter = state.Indices.PetFilter;
    local actions, labels, index = Pet.actions(AshitaCore:GetResourceManager(),
        require('state.player'), encoding, filter, selected or previous, state.Indices.PetJob);
    state.ActionResources, state.Combos.Action = actions, labels;
    state.Search, state.LastQuery, state.Matches = { '' }, nil, nil;
    -- Keep a custom macro intact when the selected move survives a filter change.
    if previous and index then state.Indices.Action = index; return; end
    if filter > 2 and not selected then
        -- Start on the first move specific to the selected pet.
        for i,res in ipairs(actions) do
            if Pet.ready(res) or Pet.pact(res) then index = i; break; end
        end
    end
    state.Indices.Action = index or (selected and 0 or 1);
    if not selected then Update.Action(); end
end

local function PetContext()
    if draftEdit then return draftEdit.context or {}; end
    local abbr, selected, job = gBindings:Current();
    return { abbr=abbr, rules=job.Switching.Rules, page=selected.active };
end

local function SetPetJob(id)
    local job = state.Indices.PetJob;
    local context = PetContext();
    local hint = Pet.suggest(job, context.rules, context.page);
    state.Combos.PetFilter = job == Pet.SMN and Pet.avatars or Pet.filters;
    state.Indices.PetFilter = Pet.filterFor(job, id, hint);
    LoadPetCommands(id);
end

Setup['Pet command'] = function(skipUpdate, binding)
    local id = binding and binding.Id;
    state.Combos.PetJob = Pet.jobs;
    state.Indices.PetJob = (id and Pet.jobFor(id)) or (PetContext().abbr == 'SMN' and Pet.SMN or Pet.BST);
    SetPetJob(id);
end

Update.PetJob = function()
    SetPetJob();
end

Update.PetFilter = function()
    local current = state.ActionResources[state.Indices.Action];
    LoadPetCommands(nil, current and (Pet.ready(current) or Pet.pact(current)) and current.Id);
end

local function PetCommandPicker()
    ComboBox('Job', 'PetJob', state.SelectedIndex == 3 and activeHeader or header);
    local smn = state.Indices.PetJob == Pet.SMN;
    ComboBox('Browse', 'PetFilter', state.SelectedIndex == 4 and activeHeader or header);
    imgui.ShowHelp(smn and 'Choose an avatar or All avatars to plan ahead. Available now uses your live ability list and current avatar. Rage and Ward have separate timers.'
        or 'Choose a family or All families to plan ahead. Available now uses your live ability list. Family lists include moves from different pets and game versions.');
    ComboBox('Action', 'Action', state.SelectedIndex == 5 and activeHeader or header);
    local res = state.ActionResources[state.Indices.Action];
    if not res then
        imgui.TextWrapped(smn and 'Choose an avatar to browse Blood Pacts.' or 'Choose a family to browse pet commands.');
    elseif not require('state.player'):KnowsAbility(res.Id) or (smn and not Pet.active(Pet.avatar(res))) then
        imgui.TextDisabled('Currently unavailable');
    elseif Pet.ready(res) then
        imgui.TextDisabled('Cost shows charges held / needed.');
    end
end

local function BuildPets(ability, selected)
    local reward = ability == Ammo.reward;
    local labels, pets = { reward and 'Use equipped food' or 'Use equipped jug' }, { false };
    state.PetAbility = ability;
    if reward then
        labels[2], pets[2] = Ammo.highest.name, Ammo.highest;
    end
    local job = {};
    if not Adaptive.Context(job) then job = require('state.player'):GetJobData(); end
    local index = reward and selected == 'highest' and 2 or 1;
    for _,pet in ipairs(reward and Ammo.foods or Beast.pets) do
        local res = Ammo.resource(pet.id);
        if selected == pet.id or state.ShowAll
            or (res and job and not Ammo.blocked(res, job) and Ammo.count(pet.id) > 0) then
            labels[#labels+1] = pet.name;
            pets[#pets+1] = pet;
            if selected == pet.id then index = #labels; end
        end
    end
    state.Pets, state.Combos.Pet, state.Indices.Pet = pets, labels, index;
    state.PetFilter = { '' };
end

Update.Pet = function()
    local pet = state.Pets[state.Indices.Pet];
    if pet then
        if not state.PetChoice then state.ManualLabel = state.MacroLabel; end
        state.PetChoice, state.MacroLabel = pet.id, { pet.label };
    else
        state.PetChoice, state.MacroLabel = nil, state.ManualLabel or { state.PetAbility == Ammo.reward and 'Reward' or 'Call Beast' };
    end
    state.Fresh = false;
end

local function FoodPreview()
    if not state.PetChoice then
        imgui.TextWrapped('Use the food in Ammo. Choose Show all to see every tier.');
        return;
    end
    local ctx = {};
    local automatic = state.PetChoice == 'highest';
    imgui.TextColored(header, 'On press');
    if automatic then
        imgui.TextWrapped('Equip the highest usable biscuit in stock, then use Reward.');
    else
        imgui.TextWrapped('Equip ' .. Ammo.byId[state.PetChoice].name .. ', then use Reward.');
    end
    if not Adaptive.Context(ctx) then
        imgui.TextDisabled('Waiting for job data.');
        return;
    end
    local res, count, blocked = Ammo.resolve(state.PetChoice, ctx);
    if res then
        local food = Ammo.byId[res.Id];
        imgui.TextUnformatted(string.format('%s  |  Lv. %d  |  x%d', food.label, res.Level, count));
        if blocked or count == 0 then imgui.TextDisabled('Currently unavailable.'); end
    else
        imgui.TextDisabled('No usable food in stock.');
    end
    if automatic then imgui.TextWrapped('The default Reward label shows the selected tier.'); end
end

local function PetPicker()
    local reward = state.PetAbility == Ammo.reward;
    local title = reward and 'Pet food' or 'Familiar';
    imgui.TextColored(state.SelectedIndex == 4 and activeHeader or header, title);
    imgui.SetNextItemWidth(-1);
    local labels = state.Combos.Pet;
    if imgui.BeginCombo('##' .. title, labels[state.Indices.Pet], ImGuiComboFlags_None) then
        imgui.SetNextItemWidth(-1);
        imgui.InputTextWithHint('##PetSearch', reward and 'Food or ID' or 'Pet, jug or ID', state.PetFilter, 96, 0);
        local query = state.PetFilter[1]:lower():gsub('[%s%p]', '');
        local matches = 0;
        for i,label in ipairs(labels) do
            local pet = state.Pets[i];
            if query == '' or (pet and pet.search:find(query, 1, true)) then
                matches = matches + 1;
                if imgui.Selectable(label, i == state.Indices.Pet) and i ~= state.Indices.Pet then
                    state.Indices.Pet = i;
                    Update.Pet();
                end
            end
        end
        if matches == 0 then imgui.TextDisabled('No matches'); end
        imgui.EndCombo();
    else
        state.PetFilter[1] = '';
    end
    if reward then
        FoodPreview();
    elseif state.PetChoice then
        local pet = Beast.byId[state.PetChoice];
        local res = Ammo.resource(pet.id);
        imgui.TextColored(header, 'On press');
        imgui.TextWrapped('Equip ' .. pet.jug .. ' in Ammo, then use Call Beast.');
        if res then
            imgui.TextDisabled(string.format('BST %d   |   In stock: %d', res.Level, Ammo.count(pet.id)));
        else
            imgui.TextDisabled('Jug data unavailable.');
        end
    elseif not state.ShowAll then
        imgui.TextWrapped('Show all includes jugs you lack or cannot equip yet.');
    end
end

local function RefreshActions(kind)
    local selected = state.ActionResources[state.Indices.Action];
    LoadActions(kind, selected and Catalog.Id(kind, selected));
    if state.Pets then BuildPets(state.PetAbility, state.PetChoice); end
end

Update.Type = function(kind)
    -- Keep independent drafts for the two editors until this binding closes.
    local previous = state.EditorKind;
    if previous == 'Macro' or previous == 'Command' then
        state.Drafts = state.Drafts or {};
        state.Drafts[previous] = {
            text=state.MacroText, label=state.MacroLabel, image=state.MacroImage, cost=state.CostOverride,
            actions=state.ActionResources, names=state.Combos.Action, index=state.Indices.Action,
        };
    end
    state.Pets, state.PetChoice, state.ManualLabel, state.PetAbility = nil, nil, nil, nil;
    state.SelectedIndex = math.min(state.SelectedIndex, 3);
    state.EditorKind = kind;
    state.Fresh = false;
    state.EquipFirst = false;
    state.ShowAll = false;
    state.Scanning = false;
    local draft = state.Drafts and state.Drafts[kind];
    if draft then
        state.MacroText, state.MacroLabel = draft.text, draft.label;
        state.MacroImage, state.CostOverride = draft.image, draft.cost;
        state.ActionResources, state.Combos.Action, state.Indices.Action = draft.actions, draft.names, draft.index;
        state.Search, state.LastQuery, state.Matches = { '' }, nil, nil;
        if kind == 'Macro' then state.SelectedIndex = math.min(state.SelectedIndex, 2); end
        UpdateMacroImage();
    elseif Setup[kind] then
        Setup[kind]();
    else
        LoadActions(kind);
    end
end

Update.Action = function(newValue)
    state.Pets, state.PetChoice, state.ManualLabel, state.PetAbility = nil, nil, nil, nil;
    local type = state.Combos.Type[state.Indices.Type];
    state.SelectedIndex = math.min(state.SelectedIndex, type == 'Pet command' and 5 or 3);
    state.Fresh = false;
    if not state.ActionResources[state.Indices.Action] then
        Update.Empty();
    else
        Update[type](state.Indices.Action);
    end
end

Update.Ability = function(index)
    local res = state.ActionResources[index];
    if res.Id == Beast.ability or res.Id == Ammo.reward then BuildPets(res.Id); end
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    if Pet.general(res.Id) or Pet.ready(res) or Pet.smnCommand(res.Id) or Pet.pact(res) then
        state.MacroText = { Pet.macro(res, name, gSettings.DefaultSelectTarget) };
    elseif (bit.band(res.Targets, 0xFC) ~= 0) then
        if (gSettings.DefaultSelectTarget) then
            state.MacroText = { string.format('/ja \"%s\" <st>', name) };
        else
            state.MacroText = { string.format('/ja \"%s\" <t>', name) };
        end
    else
        state.MacroText = { string.format('/ja \"%s\" <me>', name) };
    end
    state.MacroLabel = { name };
    if ((res.RecastTimerId == 0) or (res.RecastTimerId == 254)) then
        state.MacroImage = { 'abilities/1hr.png' };
    else
        state.MacroImage = { string.format('abilities/%u.png', res.Id - 0x200) };
    end
    state.CostOverride = { '' };
    UpdateMacroImage();
end

Update['Pet command'] = Update.Ability;

Update.Command = function(index)
    local action = state.ActionResources[index];
    state.MacroText, state.MacroLabel = { action.macro }, { action.label };
end

Update.Emote = function(index)
    local emote = state.ActionResources[index];
    state.MacroText = { emote.command == '/emote' and '/emote ' or emote.command };
    state.MacroLabel = { emote.label };
    state.MacroImage = { 'misc/command.png' };
    state.CostOverride = nil;
    UpdateMacroImage();
end

local function EmoteOptions()
    local emote = state.ActionResources[state.Indices.Action];
    if not emote then return; end
    if emote.command == '/emote' then
        imgui.TextWrapped('Add your text after /emote.');
    elseif emote.hint then
        imgui.ShowHelp(emote.hint);
    elseif emote.motion then
        -- Only toggle an unambiguous first line. Leave custom commands and targets intact.
        local first, rest = state.MacroText[1]:match('^([^\r\n]*)(.*)$');
        local motion = first == emote.command .. ' motion';
        if not motion and first ~= emote.command then return; end
        if imgui.Checkbox('Motion only', { motion }) then
            state.MacroText[1] = emote.command .. (motion and '' or ' motion') .. rest;
        end
        imgui.ShowHelp('Play the animation without the usual emote message.');
    end
end

Update.Empty = function(index)
    state.MacroText = nil;
    state.MacroLabel = nil;
    state.MacroImage = { 'misc/empty.png' };
    state.CostOverride = nil;
    UpdateMacroImage();
end

Update.Item = function(index)
    state.EquipFirst = false;
    local res = state.ActionResources[index];
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    if (bit.band(res.Targets, 0xFC) ~= 0) then
        if (gSettings.DefaultSelectTarget) then
            state.MacroText = { string.format('/item \"%s\" <st>', name) };
        else
            state.MacroText = { string.format('/item \"%s\" <t>', name) };
        end
    else
        state.MacroText = { string.format('/item \"%s\" <me>', name) };
    end
    state.MacroLabel = { name };
    state.MacroImage = { string.format('ITEM:%u', res.Id) };
    state.CostOverride = nil;
    UpdateMacroImage();
end

local function SpellDefaults(res)
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    local target = '<me>';
    if bit.band(res.Targets, 0xFC) ~= 0 then
        target = gSettings.DefaultSelectTarget and '<st>' or '<t>';
    end
    return name, string.format('/ma "%s" %s', name, target), string.format('spells/%u.png', res.Index);
end

Update.Spell = function(index)
    local name, command, image = SpellDefaults(state.ActionResources[index]);
    state.MacroText, state.MacroLabel, state.MacroImage = {command}, {name}, {image};
    state.CostOverride = { '' };
    UpdateMacroImage();
end

Update.Trust = function(index)
    local res = state.ActionResources[index];
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    state.MacroText = { string.format('/ma \"%s\" <me>', name) };
    state.MacroLabel = { name };
    state.MacroImage = { string.format('spells/%u.png', res.Index) };
    state.CostOverride = { '' };
    UpdateMacroImage();
end

Update.Weaponskill = function(index)
    local res = state.ActionResources[index];
    local name = encoding:ShiftJIS_To_UTF8(res.Name[1]);
    if (bit.band(res.Targets, 0xFC) ~= 0) then
        if (gSettings.DefaultSelectTarget) then
            state.MacroText = { string.format('/ws \"%s\" <st>', name) };
        else
            state.MacroText = { string.format('/ws \"%s\" <t>', name) };
        end
    else
        state.MacroText = { string.format('/ws \"%s\" <me>', name) };
    end
    state.MacroLabel = { name };
    state.MacroImage = { wsmap[res.Id] or '' };
    state.CostOverride = { '' };
    UpdateMacroImage();
end

local function GetBindResource()
    local type = state.Combos.Type[state.Indices.Type];
    if type == 'Macro' then return state.MacroText[1]:find('%S') and true or nil; end
    if type == 'Outfit' then return state.ActionResources[state.Indices.Action]; end
    if type == 'Emote' then
        local macro = state.MacroText[1];
        local first = macro:match('^[^\r\n]*');
        if not macro:find('%S') or first:lower():match('^%s*/emote%s*$') then return nil; end
        return state.ActionResources[state.Indices.Action];
    end
    if T{'Ability', 'Pet command', 'Item', 'Spell', 'Trust', 'Weaponskill'}:contains(type) then
        local res = state.ActionResources[state.Indices.Action];
        return res;
    else
        return true;
    end
end

local function ReadEntry()
    local bindResource = GetBindResource();
    if not bindResource or state.Combos.Type[state.Indices.Type] == 'Empty' then return nil; end
    local binding = {};
    binding.ActionType = state.Combos.Type[state.Indices.Type];
    if T{'Ability', 'Pet command', 'Item', 'Spell', 'Trust', 'Weaponskill'}:contains(binding.ActionType) then
        binding.Id = Catalog.Id(binding.ActionType, bindResource);
    end
    if binding.ActionType == 'Outfit' then binding.Outfit = bindResource.uid; end
    if binding.ActionType == 'Emote' then binding.Emote = bindResource.command; end
    if binding.ActionType == 'Item' and state.EquipFirst and EquipFirst.Supports(bindResource) then
        binding.EquipFirst = true;
    end
    if binding.ActionType == 'Ability' and binding.Id == Beast.ability and state.PetChoice then
        binding.JugId = state.PetChoice;
    elseif binding.ActionType == 'Ability' and binding.Id == Ammo.reward and state.PetChoice then
        binding.RewardFood = state.PetChoice;
    elseif ((state.CostOverride ~= nil) and (state.CostOverride[1] ~= '')) then
        local ids = T{};
        local compString = string.gsub(state.CostOverride[1], ' ', '');
        if (string.find(compString, ',')) then
            for entry in string.gmatch(compString, '([^,]+)') do
                local id = tonumber(entry);
                if type(id) == 'number' then
                    local res = AshitaCore:GetResourceManager():GetItemById(id);
                    if (res ~= nil) and (string.len(res.Name[1]) > 0) then
                        ids:append(id);
                    end
                end
            end
        else
            local id = tonumber(compString);
            if type(id) == 'number' then
                local res = AshitaCore:GetResourceManager():GetItemById(id);
                if (res ~= nil) and (string.len(res.Name[1]) > 0) then
                    ids:append(id);
                end
            end
        end
        if (#ids > 0) then
            binding.CostOverride = ids;
        end
    end
    if (state.MacroLabel == nil) then
        binding.Label = '';
    else
        binding.Label = state.MacroLabel[1];
    end
    -- A managed summon must never degrade to an unguarded /ja on older versions.
    if binding.Outfit or binding.JugId or binding.RewardFood or (state.MacroText == nil) then
        binding.Macro = T{};
    else
        binding.Macro = T{};
        for line in string.gmatch(state.MacroText[1], "[^\r\n]+") do
            binding.Macro:append(line);
        end
    end
    binding.Image = state.MacroImage[1];
    binding.ShowCost = state.Components.Cost;
    binding.ShowCross = state.Components.Cross;
    binding.ShowFade = state.Components.Fade;
    binding.ShowRecast = state.Components.Recast;
    binding.ShowName = state.Components.Name;
    binding.ShowTrigger = state.Components.Trigger;
    binding.ShowReadyPulse = state.Components.ReadyPulse;
    binding.ShowSkillchainIcon = state.Components.SkillchainIcon;
    binding.ShowSkillchainAnimation = state.Components.SkillchainAnimation;
    binding.ShowHotkey = state.Components.Hotkey;
    if state.Stack then binding.Fallback = Adaptive.Defaults(state.Fallback); end
    return binding;
end

local function AttemptBind()
    local binding = ReadEntry();
    local stack = state.Stack;
    if stack then
        stack.entries[stack.index] = binding or false;
        for i,entry in ipairs(stack.entries) do
            if not entry or not entry.Macro or (#entry.Macro == 0 and not entry.JugId and not entry.RewardFood and not entry.Outfit) then
                stack.error = 'Choose an action and macro for row ' .. i .. '.';
                stack.invalidRow = i;
                return false;
            end
        end
        binding = { ActionType='Adaptive', Entries=stack.entries, FixedDisplay=stack.fixed };
    elseif not binding and state.Combos.Type[state.Indices.Type] ~= 'Empty' then
        return false;
    end
    local target=state.Indices.Scope
    if Slot.occupied(slot,target) and slot.confirmed~=target then return false end
    if draftEdit then
        local ok,globals=Slot.apply(slot,target,binding,slot.keep,slot.confirmed==target)
        if ok then draftEdit.save(globals) end
        return ok
    end
    return gBindings:SaveSlot(slot,target,binding,slot.keep,slot.confirmed==target)
end

local scopeHelp={
    'Global applies to all jobs unless a job or palette overrides it.',
    'Job applies to all palettes on this job unless a palette overrides it.',
    'Palette applies to this palette only.'
}
local function ScopeControls()
    local target=state.Indices.Scope
    local source=slot.source
    local empty=not state.Stack and state.Combos.Type[state.Indices.Type]=='Empty'
    if slot.lastTarget~=target or slot.empty~=empty then
        slot.confirmed,slot.keep=nil,false
        slot.lastTarget,slot.empty=target,empty
    end
    if target==1 then
        imgui.TextColored(header,'Global changes affect all jobs.')
    elseif target==2 then
        imgui.TextColored(header,'Job applies across its palettes.')
    end
    if not source or source==target then return end
    imgui.Separator()
    if empty then
        imgui.TextWrapped('Empty clears only the selected scope.')
    else
        local action=slot.keep and 'Copy' or 'Move'
        imgui.TextColored(header,action..' from '..Slot.names[source]..' to '..Slot.names[target])
        if imgui.Checkbox('Keep original (copy)',{slot.keep}) then slot.keep=not slot.keep end
        if not slot.keep and source==1 then
            imgui.TextWrapped('Other jobs will lose this global binding.')
        elseif not slot.keep and source==2 and target==3 then
            imgui.TextWrapped('Other palettes will lose this job binding.')
        end
        if slot.keep and source>target then
            imgui.TextWrapped('The original still takes priority here.')
        elseif source==3 and target==1 and slot.layers[2][slot.key] then
            imgui.TextWrapped('A Job binding still takes priority here.')
        end
    end
    local other=Slot.occupied(slot,target)
    if other then
        local entry=other.Entries and other.Entries[1] or other
        imgui.TextColored(header,Slot.names[target]..' already has a binding')
        imgui.PushTextWrapPos(0)
        imgui.TextUnformatted(entry.Label or entry.ActionType)
        imgui.PopTextWrapPos()
        if imgui.Checkbox(empty and 'Confirm removal' or 'Replace existing binding',{slot.confirmed==target}) then
            slot.confirmed=slot.confirmed~=target and target or nil
        end
    end
end

local exposed = {};

function exposed:Close()
    state = { IsOpen = { false } };
end

function exposed:GetActive()
    return (state.IsOpen[1] == true);
end

function exposed:GetMacroState()
    if (state.IsOpen[1] == true) then
        return state.MacroState;
    end
    return 0;
end

local petControls = { 'Scope', 'Type', 'PetJob', 'PetFilter', 'Action' };
local normalControls = { 'Scope', 'Type', 'Action', 'Pet' };

function exposed:HandleButton(button, pressed)
    if (pressed) then
        if (button == state.RepeatButton) then
            if (state.RepeatDelay > 0.05) then
                state.RepeatDelay = state.RepeatDelay - 0.05;
            end
            state.RepeatTime = os.clock();
        else
            state.RepeatButton = button;
            state.RepeatTime = os.clock();
            state.RepeatDelay = 0.3;
        end
        
        if (state.Tab == 1) then
            if (button == 'BindingUp') then
                if (state.SelectedIndex > 1) then
                    state.SelectedIndex = state.SelectedIndex - 1;
                end
            end

            local pet = state.EditorKind == 'Pet command';
            local controls = pet and petControls or normalControls;
            local last = pet and #petControls or state.Pets and 4 or state.EditorKind == 'Macro' and 2 or 3;
            if button == 'BindingDown' and state.SelectedIndex < last then
                state.SelectedIndex = state.SelectedIndex + 1;
            elseif button == 'BindingNext' then
                AdvanceCombo(controls[state.SelectedIndex]);
            elseif button == 'BindingPrevious' then
                DecrementCombo(controls[state.SelectedIndex]);
            end
        end

        if (button == 'BindingTab') then
            if (state.Tab == 1) then
                state.ForceTab = 2;
            else
                state.ForceTab = 1;
            end
        end

        if (button == 'BindingConfirm') then
            if (AttemptBind()) then
                state = { IsOpen = { false } };
            end
        end
        if (button == 'BindingCancel') then
            state = { IsOpen = { false } };
        end
    elseif (button == state.RepeatButton) then
        state.RepeatButton = nil;
    end
end

local function OpenEntry(macroState, macroButton, hotkey, binding, stack, scope)
    if not binding then
        state = {
            IsOpen = { true },
            SelectedIndex = 1,
            Tab = 1,
            ForceTab = 1,
            MacroState = macroState,
            MacroButton = macroButton,
            Hotkey = hotkey,
            ActionResources = T{},
            Combos = {
                ['Scope'] = T{ 'Global', 'Job', 'Palette' },
                ['Type'] = ActionTypes,
                ['Action'] = T{ },
            },
            Components = {
                Cost = true,
                Cross = true,
                Fade = true,
                Recast = true,
                Name = true,
                Trigger = true,
                ReadyPulse = false,
                SkillchainIcon = true,
                SkillchainAnimation = true,
                Hotkey = false,
            },
            Indices = {
                ['Scope'] = 3,
                ['Type'] = 1,
            },
            CostOverride = { '' },
            MacroText = { '' },
            MacroLabel = { '' },
        };
        if stack then
            state.Stack, state.Indices.Scope = stack, scope;
            state.Indices.Type = TypeIndex.Empty;
            state.Fallback = Adaptive.Defaults();
            Update.Type('Empty');
        else
            Update.Type('Ability');
            state.Fresh = true;
        end
        return;
    end

    state = {
        IsOpen = { true },
        SelectedIndex = 1,
        MacroState = macroState,
        MacroButton = macroButton,
        Hotkey = hotkey,
        Tab = 1,
        ForceTab = 1,
        ActionResources = T{},
        Combos = {
            ['Scope'] = T{ 'Global', 'Job', 'Palette' },
            ['Type'] = ActionTypes,
            ['Action'] = T{ },
        },
        Components = {
            Cost = binding.ShowCost,
            Cross = binding.ShowCross,
            Fade = binding.ShowFade,
            Recast = binding.ShowRecast,
            Name = binding.ShowName,
            Trigger = binding.ShowTrigger,
            ReadyPulse = binding.ShowReadyPulse,
            SkillchainIcon = binding.ShowSkillchainIcon,
            SkillchainAnimation = binding.ShowSkillchainAnimation,
            Hotkey = binding.ShowHotkey,
        },
        Indices = {
            ['Scope'] = scope or binding.Scope
        },
        CostOverride = { '' },
        MacroText = { '' },
        Stack = stack,
        Fallback = Adaptive.Defaults(binding.Fallback),
        EquipFirst = binding.EquipFirst == true,
        MacroLabel = { binding.Label },
        MacroImage = { binding.Image }
    };
    UpdateMacroImage();

    local kind = binding.ActionType;
    state.Indices.Type = TypeIndex[kind];
    if Setup[kind] then
        Setup[kind](true, binding);
    elseif state.Indices.Type then
        LoadActions(kind, binding.Id);
    end

    if binding.ActionType == 'Emote' then state.CostOverride = nil; end
    if (type(binding.CostOverride) == 'table') then
        local output = '';
        for _,item in ipairs(binding.CostOverride) do
            if (output ~= '') then
                output = output .. ',';
            end
            output = output .. tostring(item);
        end
        state.CostOverride = { output };
    end

    if (type(binding.Macro) == 'table') then
        local output = '';
        for _,line in ipairs(binding.Macro) do
            if (output ~= '') then
                output = output .. '\n';
            end
            output = output .. line;
        end
        state.MacroText = { output };
    end
    if kind == 'Ability' and (binding.Id == Beast.ability or binding.Id == Ammo.reward) then
        local choice = binding.JugId or binding.RewardFood;
        BuildPets(binding.Id, choice);
        if Ammo.valid(binding.Id, choice) then
            state.PetChoice = choice;
            state.MacroText = { binding.Id == Ammo.reward and '/ja "Reward" <me>' or '/ja "Call Beast" <me>' };
        end
    end
    state.EditorKind = state.Combos.Type[state.Indices.Type];
end

local function SelectEntry(stack, index)
    stack.index, stack.error, stack.drag = index, nil, nil;
    stack.reveal, stack.invalidRow = index, nil;
    OpenEntry(state.MacroState, state.MacroButton, state.Hotkey,
        stack.entries[index], stack, state.Indices.Scope);
end

local function Capture(stack)
    stack.entries[stack.index] = ReadEntry() or false;
end

local function MoveEntry(stack, from, to)
    if from == to or to < 1 or to > #stack.entries then return; end
    Capture(stack);
    table.insert(stack.entries, to, table.remove(stack.entries, from));
    SelectEntry(stack, to);
end

local function AddFamily(stack, family)
    local rows = {};
    for _,id in ipairs(family.Ids) do
        local res = AshitaCore:GetResourceManager():GetSpellById(id);
        if not res then stack.error = 'Spell data unavailable.'; return; end
        local name, command, image = SpellDefaults(res);
        rows[#rows+1] = {
            ActionType='Spell', Id=id, Macro=T{command}, Label=name, Image=image,
            ShowCost=true, ShowCross=true, ShowFade=true, ShowRecast=true, ShowName=true,
            ShowTrigger=true, ShowSkillchainIcon=true, ShowSkillchainAnimation=true,
        };
    end
    Capture(stack);
    -- Expanding an existing tier keeps its custom macro and appearance.
    local first = stack.index;
    local current = stack.entries[first];
    local replace = not current;
    if current and current.ActionType == 'Spell' then
        for i,row in ipairs(rows) do
            if row.Id == current.Id then
                rows[i], replace = current, true;
                break;
            end
        end
    end
    if replace then table.remove(stack.entries, first);
    else first = #stack.entries + 1; end
    for i,entry in ipairs(rows) do table.insert(stack.entries, first+i-1, entry); end
    SelectEntry(stack, first);
end

local function FamilyPicker(stack)
    if imgui.Button('Add spell family') then
        stack.filter[1], stack.focusSearch = '', true;
        imgui.OpenPopup('##family');
    end
    imgui.ShowHelp('Expand the selected spell or add a new family, highest tier first. Includes unlearned spells.');
    if imgui.BeginPopup('##family') then
        if stack.focusSearch then
            imgui.SetKeyboardFocusHere(0);
            stack.focusSearch = nil;
        end
        imgui.SetNextItemWidth(235);
        imgui.InputTextWithHint('##familyfilter', 'Find a spell family', stack.filter, 64, 0);
        local query = stack.filter[1]:lower();
        imgui.BeginChild('##familylist', { 235, 210 }, 0);
        local chosen, matched;
        for _,family in ipairs(Families.List()) do
            if family.Name:lower():find(query,1,true) then
                matched = true;
                if imgui.Selectable(family.Name .. ' (' .. #family.Ids .. ')', false) then chosen = family; end
            end
        end
        if not matched then imgui.TextWrapped('No matching spell families.'); end
        imgui.EndChild();
        if chosen then AddFamily(stack, chosen); imgui.CloseCurrentPopup(); end
        imgui.EndPopup();
    end
end

local fields = {
    Spell={Job=true,Level=true,Unknown=true,Cost=true,Recast=true,Buff=true},
    Item={Job=true,Level=true,Missing=true,Recast=true},
    Ability={Unknown=true,Cost=true,Recast=true},
    ['Pet command']={Unknown=true,Cost=true,Recast=true},
    PetAmmo={Job=true,Level=true,Unknown=true,Missing=true,Recast=true},
    Weaponskill={Unknown=true,Cost=true},
    Trust={Unknown=true,Cost=true,Recast=true},
    Command={Cost=true}, Macro={Cost=true},
};
local function PriorityPanel(stack)
    imgui.BeginChild('##priorities', { 302, 505 }, ImGuiChildFlags_Borders);
    imgui.TextColored(header, 'Priority order   (drag :: to move)');
    imgui.ShowHelp('The first matching action wins. Select a row to edit it on the left. Drag :: to reorder.');
    stack.context = stack.context or {};
    if Adaptive.Context(stack.context) then
        imgui.TextColored(activeHeader, string.format('Main Lv.%d   Sub Lv.%d',
            stack.context.MainJobLevel, stack.context.SubJobLevel));
    else
        imgui.TextColored(header, 'Waiting for job data');
    end
    imgui.Separator();
    local selectRow, target, left, top, right, bottom;
    imgui.BeginChild('##rows', { 0, 146 }, ImGuiChildFlags_Borders);
    for i,entry in ipairs(stack.entries) do
        imgui.PushID('priority' .. i);
        imgui.Button('::');
        if imgui.IsItemActive() and imgui.IsMouseDragging(0) then stack.drag = i; end
        local hovered = imgui.IsItemHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem);
        local handleX, handleY, handleBottom;
        if stack.drag then
            handleX, handleY = imgui.GetItemRectMin();
            handleBottom = select(2, imgui.GetItemRectMax());
        end
        imgui.SameLine();
        local name = entry and entry.Label or '';
        if i == stack.index then name = state.MacroLabel and state.MacroLabel[1] or ''; end
        if name == '' then
            name = i == stack.index and state.Combos.Type[state.Indices.Type] or (entry and entry.ActionType or 'Empty');
        end
        if imgui.Selectable(string.format('%d. %s', i, name), i == stack.index) then selectRow = i; end
        if stack.drag and (hovered or imgui.IsItemHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem)) then
            target = i;
            left, top, bottom = handleX, handleY, handleBottom;
            right = imgui.GetItemRectMax();
        end
        if stack.reveal == i then
            imgui.SetScrollHereY(0.5);
            stack.reveal = nil;
        end
        imgui.PopID();
    end
    if target and target ~= stack.drag and imgui.IsMouseDown(0) then
        -- MoveEntry removes the source first, so downward drops land below the target.
        local edge = stack.drag < target and bottom or top;
        local draw = imgui.GetWindowDrawList();
        draw:AddRectFilled({left, top}, {right, bottom}, imgui.GetColorU32({1, 0.75, 0.35, 0.22}), 3);
        draw:AddLine({left, edge}, {right, edge}, imgui.GetColorU32({1, 0.78, 0.38, 1}), 3);
    end
    imgui.EndChild();
    stack.drop = target;
    if stack.drag and not imgui.IsMouseDown(0) then
        if target then MoveEntry(stack, stack.drag, target); end
        stack.drag = nil;
    elseif selectRow and selectRow ~= stack.index then
        Capture(stack);
        SelectEntry(stack, selectRow);
        stack.reveal = nil; -- Clicked rows are already visible.
    end
    imgui.BeginDisabled(stack.index == 1);
    if imgui.Button('Up') then MoveEntry(stack, stack.index, stack.index-1); end
    imgui.EndDisabled();
    imgui.SameLine();
    imgui.BeginDisabled(stack.index == #stack.entries);
    if imgui.Button('Down') then MoveEntry(stack, stack.index, stack.index+1); end
    imgui.EndDisabled();
    imgui.SameLine();
    if imgui.Button('Remove') then
        table.remove(stack.entries, stack.index);
        if #stack.entries == 0 then stack.entries[1] = false; end
        SelectEntry(stack, math.min(stack.index, #stack.entries));
    end
    if imgui.Button('Add action') then
        Capture(stack);
        if stack.entries[stack.index] then
            stack.entries[#stack.entries+1] = false;
            SelectEntry(stack, #stack.entries);
        else
            stack.error = 'Choose an action on the left first.';
            stack.invalidRow = stack.index;
        end
    end
    imgui.SameLine();
    FamilyPicker(stack);
    imgui.Separator();
    if imgui.Checkbox('Follow action icon and label', {not stack.fixed}) then stack.fixed = not stack.fixed; end
    imgui.ShowHelp('Off keeps the first row icon and label. Costs and recasts always follow the selected action.');
    imgui.Separator();
    imgui.TextColored(header, string.format('Row %d of %d', stack.index, #stack.entries));
    imgui.SameLine();
    imgui.Text('Use next when');
    if stack.index == #stack.entries then
        imgui.ShowHelp('Skipping the last row leaves this button unavailable.');
    end
    local kind = state.Combos.Type[state.Indices.Type];
    if state.PetChoice then kind = 'PetAmmo'; end
    for _,rule in ipairs(Adaptive.Rules) do
        local key = rule[1];
        local equipmentRule = kind == 'Item' and (key == 'Level' or key == 'Job');
        if fields[kind] and fields[kind][key] and (not equipmentRule or EquipFirst.Supports(GetBindResource()))
            and imgui.Checkbox(rule[2], {state.Fallback[key]}) then
            state.Fallback[key] = not state.Fallback[key];
        end
    end
    if kind == 'Command' or kind == 'Macro' then imgui.TextWrapped('Commands and macros match any job. Place a general fallback last.'); end
    if kind == 'Emote' then imgui.TextWrapped('Emotes match any job. Unlocks are not checked.'); end
    imgui.EndChild();
end

function exposed:Render()
    if (state.RepeatButton ~= nil) and (os.clock() > (state.RepeatTime + state.RepeatDelay)) then
        self:HandleButton(state.RepeatButton, true);
    end

    if (state.IsOpen[1]) then
        if (imgui.Begin(string.format('%s v%s Binding', addon.name, addon.version), state.IsOpen, ImGuiWindowFlags_AlwaysAutoResize)) then
            imgui.BeginGroup();
            if imgui.Checkbox('Adaptive binding', {state.Stack ~= nil}) then
                if state.Stack then
                    state.Stack = nil;
                else
                    local stack = { entries={false}, index=1, filter={''} };
                    if state.Fresh then
                        SelectEntry(stack, 1);
                    else
                        state.Stack, state.Fallback = stack, Adaptive.Defaults();
                        Capture(stack);
                    end
                end
            end
            imgui.ShowHelp('Bind saves the priority list. Turn off to bind only the selected row.');
            if imgui.BeginTabBar('##TabBar', ImGuiTabBarFlags_NoCloseWithMiddleMouseButton) then

                if imgui.BeginTabItem('Binding##BindingTab', 0, (state.ForceTab == 1) and 6 or 4) then
                    state.Tab = 1;
                    if (state.ForceTab == 1) then
                        state.ForceTab = nil;
                    end
                    imgui.BeginChild('BindingChild', { 253, state.EditorKind == 'Pet command' and 500 or 452 }, ImGuiChildFlags_Borders);
                    imgui.TextColored(header, 'Combo Type');
                    imgui.TextUnformatted(Combos.GetLayerLabel(state.MacroState));
                    imgui.TextColored(header, 'Macro Button');
                    imgui.TextUnformatted(Combos.GetButtonLabel(state.MacroButton));
                    if draftEdit then
                        imgui.TextUnformatted(draftEdit.label)
                        imgui.ShowHelp('Bind stages the change. Save in the palette editor to apply it.')
                    end
                    ComboBox('Scope', 'Scope', state.SelectedIndex == 1 and activeHeader or header);
                    imgui.ShowHelp(scopeHelp[state.Indices.Scope]..' Changing scope moves the binding unless you keep the original.')
                    ComboBox('Action Type', 'Type', state.SelectedIndex == 2 and activeHeader or header);
                    local kind = state.Combos.Type[state.Indices.Type];
                    if kind == 'Command' then
                        ComboBox('Command', 'Action', state.SelectedIndex == 3 and activeHeader or header);
                        CommandPreview();
                    elseif kind == 'Outfit' then
                        OutfitPicker();
                    elseif kind == 'Pet command' then
                        PetCommandPicker();
                    elseif #state.Combos.Action > 0 then
                        ComboBox('Action', 'Action', state.SelectedIndex == 3 and activeHeader or header);
                    elseif kind ~= 'Macro' then
                        imgui.TextColored(state.SelectedIndex == 3 and activeHeader or header, 'Action');
                        imgui.Text('N/A');
                    end
                    if kind == 'Emote' then EmoteOptions(); end
                    if not Setup[kind] then
                        if imgui.Checkbox('Show all', { state.ShowAll == true }) then
                            state.ShowAll = not state.ShowAll;
                            state.Scanning = kind == 'Item' and state.ShowAll;
                            if not state.Scanning then RefreshActions(kind); end
                        end
                        imgui.ShowHelp('Include actions you have not learned and usable items you do not own. Open Action to search. Your current selection stays available.');
                        if state.Scanning then
                            if Catalog.ScanItems() then
                                state.Scanning = false;
                                RefreshActions(kind);
                            else
                                imgui.Text('Indexing items...');
                            end
                        end
                    end
                    if kind == 'Item' and EquipFirst.Supports(GetBindResource()) then
                        if imgui.Checkbox('Equip first', { state.EquipFirst == true }) then
                            state.EquipFirst = not state.EquipFirst;
                        end
                        imgui.ShowHelp('Equip a ready copy first, then press again after the equip delay to run the macro. For charged items, Cost shows the selected copy\'s remaining charges.');
                    end
                    if state.Pets then PetPicker(); end
                    if kind ~= 'Command' and kind ~= 'Outfit' and not state.PetChoice then
                        imgui.TextColored(header, 'Macro');
                        if kind == 'Macro' then
                            imgui.TextDisabled('One command per line.');
                            imgui.ShowHelp('Runs your lines in order. No attack toggle or targeting changes. Standard macro waits still work.');
                        end
                        if state.MacroText then
                            local size = kind == 'Macro' and { -1, 152 } or kind == 'Pet command' and { -1, 64 } or { 237, 116 };
                            if imgui.InputTextMultiline('##MacroText', state.MacroText, 4096, size) then
                                state.Fresh = false;
                            end
                        else
                            imgui.Text('N/A');
                        end
                    end
                    imgui.TextColored(header, 'Label');
                    if (state.MacroLabel ~= nil) then
                        if imgui.InputText('##MacroLabel', state.MacroLabel, 32) then
                            state.Fresh = false;
                        end
                    else
                        imgui.Text('N/A');
                    end
                    imgui.EndChild();
                    imgui.EndTabItem();
                end                

                if imgui.BeginTabItem('Appearance##AppearanceTab', 0, (state.ForceTab == 2) and 6 or 4) then
                    state.Tab = 2;
                    if (state.ForceTab == 2) then
                        state.ForceTab = nil;
                    end
                    local layout = gSingleDisplay.Layout;
                    local width = 32;
                    local height = 32;
                    if layout then
                        width = layout.Icon.Width;
                        height = layout.Icon.Height;
                    end
                    imgui.BeginChild('AppearanceChild', { 253, 235 + height }, ImGuiChildFlags_Borders);
                    imgui.TextColored(header, 'Image');
                    imgui.ShowHelp('While the image file and size are correct, rendering here is done with ImGui instead of GdiPlus and may vary slightly in appearance.');
                    local posY = imgui.GetCursorPosY();
                    if (state.Texture ~= nil) then
                        imgui.Image(tonumber(ffi.cast("uint32_t", state.Texture)),
                        { width, height },
                        { 0, 0 }, { 1, 1 }, { 1, 1, 1, 1 }, { 0, 0, 0, 0 });
                    end
                    imgui.SetCursorPos({imgui.GetCursorPosX(), posY + height});
                    if (state.Combos.Type[state.Indices.Type] ~= 'Empty') then
                        imgui.InputText('##MacroImage', state.MacroImage, 256);
                        imgui.SameLine();
                        if (imgui.Button('Preview', { 60, 0 })) then
                            UpdateMacroImage();
                        end
                    end
                    imgui.TextColored(header, 'Components');
                    if (state.Combos.Type[state.Indices.Type] ~= 'Empty') then
                        imgui.BeginGroup();
                        CheckBox('Cost');
                        imgui.ShowHelp('Display action cost indicators.');
                        CheckBox('Cross');
                        imgui.ShowHelp('Displays a X over actions you don\'t currently know.');
                        CheckBox('Fade');
                        imgui.ShowHelp('Fades the icon for actions where cooldown is not 0 or cost is not met.');
                        CheckBox('Recast');
                        imgui.ShowHelp('Shows action recast timers.');
                        CheckBox('Hotkey');
                        imgui.ShowHelp('Shows hotkey label.');
                        imgui.EndGroup();
                        imgui.SameLine();
                        imgui.BeginGroup();
                        CheckBox('Name');
                        imgui.ShowHelp('Shows action names.');
                        CheckBox('Trigger');
                        imgui.ShowHelp('Shows an overlay when you activate an action.');
                        CheckBox('Ready Pulse', 'ReadyPulse');
                        imgui.ShowHelp('Pulses the icon brightness while the action is off cooldown and usable. Best on long-cooldown abilities like Steal, Mug, Provoke.');
                        CheckBox('SC Icon', 'SkillchainIcon');
                        imgui.ShowHelp('Overrides weaponskill icons when a skillchain would be formed.');
                        CheckBox('SC Animation', 'SkillchainAnimation');
                        imgui.ShowHelp('Animates a border around weaponskill icons when a skillchain would be formed.');
                        imgui.EndGroup();
                    else
                        imgui.Text('N/A');
                    end
                    imgui.TextColored(header, state.PetChoice and (state.PetAbility == Ammo.reward and 'Food count' or 'Jug count') or 'Cost Override');
                    if not state.PetChoice then
                        imgui.ShowHelp('Enter one item ID or several separated by commas to show their combined count. Equipment includes wardrobes. Other items include temporary items. Actions with fixed costs such as Angon already track their items.');
                    end
                    if state.PetChoice and state.PetAbility == Ammo.reward then
                        imgui.TextWrapped('Cost shows the remaining count for the selected food tier.');
                    elseif state.PetChoice then
                        imgui.TextWrapped('Cost shows your stock of ' .. Beast.byId[state.PetChoice].jug .. '.');
                    elseif (state.CostOverride ~= nil) then
                        imgui.InputText('##MacroCostOverride', state.CostOverride, 256);
                    else
                        imgui.Text('N/A');
                    end
                    imgui.EndChild();
                    imgui.EndTabItem();
                end
                
                imgui.EndTabBar();
            end
            imgui.EndGroup();

            if state.Stack then
                imgui.SameLine();
                PriorityPanel(state.Stack);
            end
            ScopeControls()
            local stack = state.Stack;
            if stack then
                imgui.Separator();
                if stack.invalidRow == stack.index and GetBindResource() and
                    (state.EditorKind == 'Outfit' or state.MacroText and state.MacroText[1]:find('%S')) then
                    stack.error, stack.invalidRow = nil, nil;
                end
                if stack.error then
                    imgui.TextColored({1, 0.57, 0.45, 1}, stack.error);
                elseif stack.drag and stack.drop then
                    imgui.TextColored(activeHeader, string.format('Move row %d to position %d', stack.drag, stack.drop));
                else
                    imgui.Text('First match wins. Bind saves the whole list.');
                end
            end
            if imgui.Button('Cancel', { 60, 0 }) then
                state.IsOpen[1] = false;
            end
            local bindResource = GetBindResource();
            if bindResource ~= nil or state.EditorKind == 'Macro' then
                imgui.SameLine();
                if stack then
                    imgui.SetCursorPosX(imgui.GetCursorPosX() + math.max(0, imgui.GetContentRegionAvail() - 60));
                else
                    imgui.SetCursorPos({ 202, imgui.GetCursorPosY() });
                end
                imgui.BeginDisabled(not bindResource or (Slot.occupied(slot,state.Indices.Scope)~=nil and slot.confirmed~=state.Indices.Scope))
                if imgui.Button('Bind', { 60, 0 }) then
                    if (AttemptBind()) then
                        state = { IsOpen = { false } };
                    end
                end
                imgui.EndDisabled()
            end
        end
        imgui.End();
    end
    if draftEdit or (state.IsOpen[1] == false) then
        self.ForceDisplay = nil;
    else
        self.ForceDisplay = gSingleDisplay;
        self.ForceState = state.MacroState;
    end
end

function exposed:EditPalette(layer,button,editSlot,label,save,pages,context)
    self:Show(layer,button,{slot=editSlot,save=save,label=label,pages=pages,context=context})
end

function exposed:Show(macroState, macroButton, draft)
    draftEdit=draft
    local hotkey = Combos.GetButtonAlias(macroState, macroButton);
    if hotkey == nil then
        state = { IsOpen = { false } };
        return;
    end
    slot=draft and draft.slot or gBindings:ActiveSlot(hotkey)
    local binding=require('palettes').copy(slot.binding)
    if binding and binding.ActionType == 'Adaptive' then
        local stack = { entries={}, index=1, filter={''}, fixed=binding.FixedDisplay };
        for i,entry in ipairs(binding.Entries) do stack.entries[i] = entry; end
        OpenEntry(macroState, macroButton, hotkey, stack.entries[1], stack, slot.source);
    else
        OpenEntry(macroState, macroButton, hotkey, binding, nil, slot.source);
    end
end

function exposed:UpdatePalette()
    self:Show(state.MacroState, state.MacroButton);
end

return exposed;