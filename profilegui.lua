-- The folder list is refreshed only on navigation, refresh and export.
local im=require('imgui')
local profiles=require('profiles')
local fs=require('configfiles')
local M={}
local state
local accent={0.42,0.93,0.82,1}
local amber={1,0.76,0.42,1}
local function wrap(text)
    im.PushTextWrapPos(0)
    im.TextUnformatted(text)
    im.PopTextWrapPos()
end

local function attempt(fn)
    state.message=nil
    local ok,result=pcall(fn)
    if not ok then
        state.failed=true
        state.message=tostring(result):gsub('^.-%.lua:%d+: ','')
    else
        state.failed=false
        state.message=result
    end
end

local function browse(path)
    path=path:gsub('/','\\'):gsub('^"(.*)"$','%1'):gsub('\\+$','')
    if path:match('^%a:$') then path=path..'\\' end
    assert(path:match('^%a:\\') and not path:sub(3):find('[:*?"<>|%c]'),'Enter a local folder, including the drive letter.')
    for part in path:gmatch('[^\\]+') do
        assert(not part:find('[%. ]$'),'Use the full path without relative folder names.')
    end
    local default=profiles.root()..'\\exports'
    local entries={}
    if path~=default or ashita.fs.exists(path) then
        for _,entry in ipairs(fs.list(path)) do
            if not entry.link and (entry.dir or entry.name:lower():match('%.vcb%.json$')) then
                table.insert(entries,entry)
            end
        end
    end
    table.sort(entries,function(a,b)
        if a.dir~=b.dir then return a.dir end
        return a.name:lower()<b.name:lower()
    end)
    state.folder,state.input,state.entries,state.drives=path,{path},entries,nil
end

local function open(path)
    attempt(function() browse(path) end)
end

local function summary(info)
    return string.format('%d jobs    %d palettes    %d bindings',#info.jobs,info.palettes,info.bindings)
end

local function review(info,refresh)
    local source=info.source
    im.TextColored(amber,'Replace all settings for '..info.target.folder..'?')
    if source then
        wrap('Copy from    '..source.name..'  (ID '..source.id..')')
        wrap('Copy to      '..info.target.name..'  (ID '..info.target.id..')')
    else wrap(info.path) end
    im.Spacing()
    wrap(summary(info))
    if info.bindings==0 then
        im.TextColored(amber,'This profile has no bindings. All current bindings will be cleared.')
    end
    wrap('Included jobs    '..table.concat(info.jobs,', '))
    if #info.cleared>0 then wrap('Jobs that will be cleared    '..table.concat(info.cleared,', ')) end
    im.Separator()
    wrap('Replaces controls, layout settings, global bindings and every job on this character. A backup of the previous character folder will be kept.')
    if source then wrap('The source stays unchanged. This is a one-time copy.')
    else wrap('Only import trusted profiles. Macros can run commands when activated.') end
    im.Spacing()
    if im.Button(source and 'Copy and replace all settings' or 'Replace all settings') then
        attempt(function()
            state.review=nil
            local backup=profiles.install(info)
            refresh()
            local result=source and ('Copied settings from '..source.folder..' to ') or 'Imported settings for '
            return result..info.target.folder..'. Previous folder saved to '..backup
        end)
    end
    im.SameLine()
    if im.Button('Cancel') then state.review=nil end
end

local function browser(target)
    im.TextColored(accent,'Profile folder')
    im.SetNextItemWidth(math.max(120,im.GetContentRegionAvail()-68))
    im.InputTextWithHint('##profileFolder','Paste a folder path',state.input,512,0)
    im.SameLine()
    if im.Button('Go') then open(state.input[1]) end
    if im.Button('Default folder') then open(profiles.root()..'\\exports') end
    im.SameLine()
    if im.Button('Drives') then
        state.entries,state.drives,state.input,state.message=fs.drives(),true,{state.folder},nil
    end
    im.SameLine()
    if im.Button('Up') then
        local parent=state.folder:match('^(.*)\\[^\\]+$')
        if parent then open(parent) end
    end
    im.SameLine()
    if im.Button('Refresh') then open(state.folder) end
    if state.input[1]~=state.folder then
        wrap('Choose Go to open the typed folder.')
        return
    end
    im.Spacing()
    if not state.drives and im.Button('Export to this folder') then
        attempt(function()
            local folder=state.folder
            if folder==profiles.root()..'\\exports' and not ashita.fs.exists(folder) then
                assert(ashita.fs.create_directory(folder),'Cannot create the export folder.')
            end
            local path,info=profiles.export(target,folder)
            browse(folder)
            return 'Exported '..summary(info)..'\n'..path
        end)
    end
    im.Spacing()
    im.TextColored(accent,state.drives and 'Choose a drive' or 'Browse folders or select a profile to import')
    im.BeginChild('profileFiles',{0,184},ImGuiChildFlags_Borders)
    if #state.entries==0 then wrap('No subfolders or .vcb.json files here.') end
    for i,entry in ipairs(state.entries) do
        local label=(entry.dir and '[Folder]  ' or '[Import]  ')..entry.name
        if im.Selectable(label..'###file'..i,false) then
            local path=state.folder:gsub('\\$','')..'\\'..entry.name
            if state.drives then open(entry.name)
            elseif entry.dir then open(path)
            else attempt(function() state.review=profiles.review(target,path) end) end
            break
        end
    end
    im.EndChild()
end

local function characters(target)
    wrap('Choose a character to preview their saved settings. Check the ID if more than one character has the same name.')
    if im.Button('Refresh characters') then state.characters=nil end
    if not state.characters then
        state.characters={}
        attempt(function() state.characters=profiles.characters(target) end)
    end
    im.Separator()
    if #state.characters==0 then
        wrap('No other saved VanaCrossBar profiles found.')
        return
    end
    im.TextColored(accent,string.format('%-16s %-12s %s','Copy from','Character ID','Saved jobs'))
    im.BeginChild('copySources',{0,208},ImGuiChildFlags_Borders)
    for _,source in ipairs(state.characters) do
        local row=string.format('%-16s %-12s %d',source.name,source.id,#source.jobs)
        if im.Selectable(row..'###source'..source.folder,false) then
            attempt(function() state.review=profiles.reviewCharacter(target,source.folder) end)
            break
        end
    end
    im.EndChild()
end

function M.reset() state=nil end

function M.render(dirty,refresh,copy)
    local target=profiles.target()
    if not target or not require('state.player'):GetLoggedIn() then
        M.reset()
        wrap('Log in and finish zoning to transfer settings.')
        return
    end
    if not state or state.target~=target.path or state.copy~=copy then
        local folder=profiles.root()..'\\exports'
        state={target=target.path,copy=copy,folder=folder,input={folder},entries={}}
        if not copy then open(folder) end
    end
    if state.review and target.revision~=state.review.target.revision then state.review=nil end
    im.TextColored(accent,copy and 'Copy settings' or 'Import / Export')
    if not state.review then
        wrap((copy and 'Destination    ' or 'Current character    ')..target.name..'  (ID '..target.id..')')
    end
    if dirty or gBindingGUI:GetActive() then
        wrap('Save or discard your pending edits before transferring settings.')
        return
    end
    if gController:Busy(os.clock()) then
        wrap('Release the controller and wait for macros to finish.')
        return
    end
    if state.review then review(state.review,refresh)
    elseif copy then characters(target)
    else
        wrap('Includes settings, controller mappings, global bindings and all saved jobs. Shared layouts, controller files and custom icons stay on this PC.')
        im.Separator()
        browser(target)
    end
    if state.message then
        im.Spacing()
        im.TextColored(state.failed and amber or accent,state.failed and 'Transfer failed' or 'Done')
        wrap(state.message)
    end
end
return M
