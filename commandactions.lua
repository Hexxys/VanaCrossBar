-- Both the editor and the dispatcher recognize the original one-line attack binding.
local M = {}
-- Keep the stored preset keys compatible with existing profiles. Shorthand can
-- interpret "on" as a partial target name, so never send it when engaging.
M.engage, M.disengage = '/attack', '/attack off'
local toggle = { name='Toggle attack', macro='/attack', label='Attack', legacy='/attack <t>', toggle=true }
local engageOnly = { name='Engage only', macro='/attack on', label='Engage', engageOnly=true }
local combat = {
    toggle,
    engageOnly,
    { name='Disengage only', macro=M.disengage, label='Disengage', help='Stop attacking and sheathe your weapon.' },
    { name='Attack (pick target)', macro='/attack <st>', label='Attack', help='Open the targeting cursor to choose an enemy.' },
}
local palettes = {
    { name='Return home', macro='/vcb home', label='Home', help='Return to the automatic choice or starting palette.' },
    { name='Next palette', macro='/vcb palette next', label='Next' },
    { name='Previous palette', macro='/vcb palette previous', label='Previous' },
    { name='Last used palette', macro='/vcb palette last', label='Last' },
    { name='Pin current palette', macro='/vcb pin', label='Pin' },
    { name='Unpin palette', macro='/vcb unpin', label='Unpin' },
    { name='Enable auto switching', macro='/vcb auto on', label='Auto on' },
    { name='Disable auto switching', macro='/vcb auto off', label='Auto off' },
    { name='Explain active palette', macro='/vcb why', label='Why' },
}

-- Build once per editor selection. An old Command with no exact match is
-- user-authored text, even when its first line happens to be a preset.
function M.options(pages, binding, pickTarget)
    local actions, labels = {}, {}
    local selected, wanted
    if binding then
        if type(binding.Macro) ~= 'table' or #binding.Macro ~= 1 then return end
        wanted = binding.Macro[1]
    else
        wanted = pickTarget and '/attack <st>' or toggle.macro
    end
    local function add(group, entry)
        local i = #actions + 1
        actions[i] = {group=group, macro=entry.macro, label=entry.label, help=entry.help,
            toggle=entry.toggle, engageOnly=entry.engageOnly, search=(entry.name .. ' ' .. entry.macro):lower()}
        labels[i] = entry.name
        if wanted == entry.macro or wanted == entry.legacy then selected = i end
    end
    for _,entry in ipairs(combat) do add('Combat', entry) end
    for _,entry in ipairs(palettes) do add('Palettes', entry) end
    for _,p in ipairs(pages) do
        add('Named palettes', {name='Switch to ' .. p.Name, macro='/vcb palette change "' .. p.Name .. '"', label=p.Name})
        add('Named palettes', {name='Pin ' .. p.Name, macro='/vcb pin "' .. p.Name .. '"', label='Pin ' .. p.Name})
    end
    return actions, labels, selected
end

-- Read the local player's state at activation. Never alternate based on the last
-- press: a failed engage, a target dying or a manual disengage would desync it.
local function attack(canDisengage)
    local mem = AshitaCore:GetMemoryManager()
    if not mem then return end
    local player, party, entity = mem:GetPlayer(), mem:GetParty(), mem:GetEntity()
    if not player or not party or not entity or player:GetLoginStatus() ~= 2 then return end
    local zoning = player:GetIsZoning()
    if zoning ~= 0 and zoning ~= false then return end
    local me, id = party:GetMemberTargetIndex(0), party:GetMemberServerId(0)
    if not me or me <= 0 or me >= 0x900 or not id or id == 0 or entity:GetServerId(me) ~= id then return end

    local status = entity:GetStatus(me)
    if status == 1 and canDisengage then return M.disengage end
    if status == 0 then
        local target = mem:GetTarget()
        if not target then return end
        local subtarget = target:GetIsSubTargetActive()
        if subtarget ~= 0 and subtarget ~= false then return end
        if (target:GetTargetIndex(0) or 0) > 0 then return M.engage end
    end
end

function M.macro(lines)
    if #lines ~= 1 then return lines end
    local isToggle = lines[1] == toggle.macro or lines[1] == toggle.legacy
    if not isToggle and lines[1] ~= engageOnly.macro then return lines end
    local command = attack(isToggle)
    return command and {command} or {}
end

return M
