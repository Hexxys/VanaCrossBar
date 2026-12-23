--[[
* Addons - Copyright (c) 2021 Ashita Development Team
* Contact: https://www.ashitaxi.com/
* Contact: https://discord.gg/Ashita
*
* This file is part of Ashita.
*
* Ashita is free software: you can redistribute it and/or modify
* it under the terms of the GNU General Public License as published by
* the Free Software Foundation, either version 3 of the License, or
* (at your option) any later version.
*
* Ashita is distributed in the hope that it will be useful,
* but WITHOUT ANY WARRANTY; without even the implied warranty of
* MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
* GNU General Public License for more details.
*
* You should have received a copy of the GNU General Public License
* along with Ashita.  If not, see <https://www.gnu.org/licenses/>.
--]]

addon.name      = 'VanaCrossBar';
addon.author    = 'Thorny + Hexxys';
addon.version   = '3.2.0';
addon.desc      = 'A controller crossbar with adaptive bindings and context-aware palettes.';
addon.link      = 'https://github.com/Hexxys/VanaCrossBar';

require('common');
local jit = require('jit');
jit.off();
local chat = require('chat');
local gdi  = require('gdifonts.include');

function Error(text)
    local color = ('\30%c'):format(68);
    local highlighted = color .. string.gsub(text, '$H', '\30\01\30\02');
    highlighted = string.gsub(highlighted, '$R', '\30\01' .. color);
    print(chat.header(addon.name) .. highlighted .. '\30\01');
end


function Message(text)
    local color = ('\30%c'):format(106);
    local highlighted = color .. string.gsub(text, '$H', '\30\01\30\02');
    highlighted = string.gsub(highlighted, '$R', '\30\01' .. color);
    print(chat.header(addon.name) .. highlighted .. '\30\01');
end

ashita.events.register('load', 'load_cb', function ()
    local root=AshitaCore:GetInstallPath()
    local manager=rawget(_G,'AddonManager') or addon.manager
    local known,loaded=pcall(function() return manager and manager:IsLoaded('tcrossbar') end)
    if known and loaded then
        Error('Unload tCrossBar first, then reload VanaCrossBar. Initialization stopped.')
        return
    end
    if ashita.fs.exists(root..'addons/tCrossBar/tCrossBar.lua') then
        Message('Legacy tCrossBar detected. Load only VanaCrossBar, including in startup scripts.')
    end
    local ok,imported=pcall(function()
        return require('configfiles').migrate(root:gsub('/','\\')..'config\\addons\\')
    end)
    if not ok then Error('Migration stopped. Original files preserved. '..tostring(imported)); return end
    if imported then Message('Imported tCrossBar profiles and custom resources. Original files preserved.') end
    gdi:set_auto_render(false);
    gInitializer     = require('initializer');
    require('callbacks');
    require('commands');
end);

--[[
* event: unload
* desc : Event called when the addon is being unloaded.
--]]
ashita.events.register('unload', 'unload_cb', function ()
    gdi:destroy_interface();
end);