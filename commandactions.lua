-- Both the editor and the dispatcher recognize the original one-line attack binding.
local M = {}
local toggle = { name='Toggle attack', macro='/attack', label='Attack', legacy='/attack <t>' }
M.presets = {
    toggle,
    { name='Engage only', macro='/attack on', label='Engage' },
    { name='Disengage only', macro='/attack off', label='Disengage' },
    { name='Attack (pick target)', macro='/attack <st>', label='Attack' },
}

-- Read the local player's state at activation. Never alternate based on the last
-- press: a failed engage, a target dying or a manual disengage would desync it.
local function attack()
    local mem = AshitaCore:GetMemoryManager()
    if not mem then return end
    local player, party, entity = mem:GetPlayer(), mem:GetParty(), mem:GetEntity()
    if not player or not party or not entity or player:GetLoginStatus() ~= 2 then return end
    local zoning = player:GetIsZoning()
    if zoning ~= 0 and zoning ~= false then return end
    local me, id = party:GetMemberTargetIndex(0), party:GetMemberServerId(0)
    if not me or me <= 0 or me >= 0x900 or not id or id == 0 or entity:GetServerId(me) ~= id then return end

    local status = entity:GetStatus(me)
    if status == 1 then return '/attack off' end
    if status == 0 then
        local target = mem:GetTarget()
        if target and (target:GetTargetIndex(0) or 0) > 0 then return '/attack on' end
    end
end

function M.macro(lines)
    if #lines ~= 1 or (lines[1] ~= toggle.macro and lines[1] ~= toggle.legacy) then return lines end
    local command = attack()
    return command and {command} or {}
end

return M
