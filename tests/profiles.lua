-- Run with LuaJIT on Windows. Set ASHITA_LIBS to Ashita's addons/libs
-- if the framework checkout isn't next to the VanaCrossBar checkout.
package.path=package.path..';'..(os.getenv('ASHITA_LIBS') or '../Ashita-v4beta/addons/libs')..'/?.lua'
local ffi=require('ffi')
ffi.cdef[[int __stdcall RemoveDirectoryA(const char*);]]
local win=ffi.load('kernel32')
local function noop() end
function T(t)
    return setmetatable(t,{__index={contains=function(s,value)
        for _,v in ipairs(s) do if v==value then return true end end
        return false
    end}})
end
package.loaded.common=true
local fs=require('configfiles')
local function exists(p) return win.GetFileAttributesA(p)~=4294967295 end
local function mkdir(p) return win.CreateDirectoryA(p,nil)~=0 end
ashita={fs={exists=exists,create_directory=mkdir}}
function Error(msg) error(msg) end
local root=os.getenv('TEMP')..'\\vcb-profile-'..os.time()..'-'..tostring({}):sub(-7)
assert(mkdir(root))
local P=require('palettes')
local M=require('profiles')
local json=require('json')
addon={name='VanaCrossBar'}
AshitaCore={GetInstallPath=function() return root..'\\' end,
    GetResourceManager=function() return {GetString=function(_,k,n) return P.jobs[n] end} end}
local base=M.root()
assert(mkdir(root..'\\config') and mkdir(root..'\\config\\addons') and mkdir(base))
local folder=root..'\\My exports'
assert(mkdir(folder))
local char
local defaults={Controller='xbox',DoubleLayout='classic',SingleLayout='classic',DoubleScale=1,SingleScale=1,
    DpadOffsetX=0,MaxComboLayers=1,ShowCost=true}
gInitializer={SettingsDefaults=defaults}
defaults.SwapToSingleDisplay=false
local function values(x)
    local s=P.copy(defaults)
    s.SwapToSingleDisplay=nil
    s.Version,s.MaxTapLayers,s.DpadOffsetX=2.21,4,x
    s.Controls={xbox={ComboLeft='L2'}}
    s.SinglePosition={15.5,200}
    return s
end
local function literal(v)
    if type(v)=='string' then return string.format('%q',v) end
    if type(v)~='table' then return tostring(v) end
    local items={}
    for k,w in pairs(v) do items[#items+1]='['..literal(k)..']='..literal(w) end
    return '{'..table.concat(items,',')..'}'
end
local failReload=false
settings={
    settings_path=function() return char..'\\' end,
    process=function(s) return {},'settings = T'..literal(s) end,
    reload=function()
        if failReload then
            local mode=failReload
            failReload=false
            return mode=='silent'
        end
        gSettings=dofile(char..'\\settings.lua')
        return true
    end
}
function LoadFile_s(path) return dofile(path) end
function GetResourcePath(name) return name=='layouts/classic' or name=='controllers/xbox' end
local B=require('bindings')
gBindings=B
gController={Layout={Name='xbox'},Busy=function() return false end}
gSingleDisplay={Valid=true,UpdateBindings=noop}
gDoubleDisplay=gSingleDisplay
gBindingGUI={GetActive=function() return false end}
local function login(name,id,job,x)
    char=base..'\\'..name..'_'..id
    assert(mkdir(char) and mkdir(char..'\\bindings'))
    gSettings=values(x)
    fs.writeNew(char..'\\settings.lua','return '..literal(gSettings))
    B:LoadDefaults(name,id,job)
    return assert(M.target())
end
local function rejected(fn,...)
    local ok,err=pcall(fn,...)
    assert(not ok,'Expected rejection')
    return tostring(err)
end
local source=login('Source',100,1,-3)
local cmd={ActionType='Command',Label='Echo',Image='',Macro={'/echo "Hello"'}}
local item={ActionType='Item',Id=17040,Label='Test',Image='ITEM:17040',Macro={'/item "Test" <me>'},
    EquipFirst=true,Fallback={Missing=false,Recast=true}}
assert(B:BindGlobal('LT:1',cmd))
assert(B:BindPalette('RT:8',{ActionType='Adaptive',Entries={item,cmd},FixedDisplay=true}))
local smn=B:Draft('SMN')
smn.Palettes[2]={Name='Ifrit',Bindings={['LTRT2:3']=cmd}}
smn.Switching.Rules={P.rule('Avatar','Ifrit','Ifrit')}
assert(B:Commit('SMN',smn,B.revision))
source=M.target()
local path,info=M.export(source,folder)
assert(#info.jobs==2 and info.palettes==3 and info.bindings==3)
assert(M.export(source,folder)~=path)
local target=login('Target',200,1,7)
assert(B:Commit('RDM',P.empty(),B.revision))
assert(B:BindGlobal('RT:4',cmd))
fs.writeNew(char..'\\notes.txt','keep me')
target=M.target()
local original=fs.read(char..'\\settings.lua',65536)
local function untouched()
    assert(exists(char..'\\bindings\\RDM.lua'))
    assert(fs.read(char..'\\settings.lua',65536)==original)
    assert(fs.read(char..'\\notes.txt',128)=='keep me')
end
local reviewed=M.review(target,path)
assert(#reviewed.cleared==1 and reviewed.cleared[1]=='RDM')
local data=fs.read(path,1024*1024)
assert(not data:find('Source_100',1,true))
rejected(fs.writeNew,path,'bad')
assert(fs.read(path,1024*1024)==data)
for i,mutate in ipairs({
    function(t) t.settings.Controller='../other' end,
    function(t) t.jobs['../WAR']=t.jobs.WAR end,
    function(t) t.globals['LT:1'].ActionType="Command'; error('bad')" end,
    function(t) t.jobs.SMN.Switching.Rules[1].Target='Missing' end,
    function(t) t.settings.SingleLayout='missing' end,
    function(t) t.jobs={} end,
    function(t) t.version=9 end
}) do
    local doc=json.decode(data)
    mutate(doc)
    local bad=folder..'\\bad'..i..'.vcb.json'
    fs.writeNew(bad,json.encode(doc))
    rejected(M.review,target,bad)
end
fs.writeNew(folder..'\\broken.vcb.json','return os.exit()')
rejected(M.review,target,folder..'\\broken.vcb.json')
char=source.path
assert(not M.target())
rejected(M.install,reviewed)
char=target.path
untouched()
failReload=true
assert(rejected(M.install,reviewed):find('rolled back',1,true))
untouched()
rejected(M.install,reviewed) -- stale revision after rollback
target=M.target()
reviewed=M.review(target,path)
failReload='silent'
assert(rejected(M.install,reviewed):find('rolled back',1,true))
untouched()
target=M.target()
reviewed=M.review(target,path)
local backup=M.install(reviewed)
assert(exists(backup..'\\bindings\\RDM.lua') and fs.read(backup..'\\settings.lua',65536)==original)
assert(not exists(char..'\\bindings\\RDM.lua'))
assert(fs.read(char..'\\notes.txt',128)=='keep me')
assert(gSettings.DpadOffsetX==-3 and gSettings.Controls.xbox.ComboLeft=='L2')
assert(not B:ActiveSlot('RT:4').binding)
assert(B:ActiveSlot('LT:1').binding.Macro[1]==cmd.Macro[1])
local stack=B:ActiveSlot('RT:8').binding
assert(stack.FixedDisplay and stack.Entries[1].EquipFirst and stack.Entries[1].Fallback.Missing==false)
assert(B:Draft('SMN').Switching.Rules[1].Target=='Ifrit')
assert(exists(source.path..'\\bindings\\SMN.lua'))
-- Exercise the same folder navigation, cancellation and confirmation used in game.
local ui=setmetatable({},{__index=function() return noop end})
local hit,typed,seen,refreshed
function ui.GetContentRegionAvail() return 490,400 end
function ui.InputTextWithHint(_,_,buffer)
    if typed then buffer[1]=typed;typed=nil end
end
function ui.Button(label)
    seen[label]=true
    if hit and label:sub(1,#hit)==hit then hit=nil;return true end
end
ui.Selectable=ui.Button
function ui.TextUnformatted(text) seen[text]=true end
function ui.TextColored(_,text) seen[text]=true end
package.loaded.imgui=ui
package.loaded['state.player']={GetLoggedIn=function() return true end}
local gui=require('profilegui')
local function click(label,dirty)
    hit,seen=label,{}
    gui.render(dirty,function() refreshed=true end)
    assert(not hit,'Missing button '..tostring(label))
end
click(nil,true)
assert(not seen['Export to this folder'])
click('Drives')
assert(seen['Choose a drive'] and not seen['Export to this folder'])
typed=root
click('Go')
click('[Folder]  My exports')
click('[Import]  '..path:match('[^\\]+$'))
click()
assert(seen['Replace all settings'] and not refreshed)
click('Cancel')
assert(not refreshed)
click('Export to this folder')
assert(seen.Done)
click('[Import]  '..path:match('[^\\]+$'))
click('Replace all settings')
assert(refreshed and seen.Done)
-- A missing current job is explicitly reset to an empty Base palette.
local other=login('Third',300,3,6)
assert(B:BindPalette('RT:4',cmd))
local preview=M.review(M.target(),path)
assert(preview.cleared[1]=='WHM')
M.install(preview)
assert(B:Current()=='WHM' and not B:ActiveSlot('RT:4').binding)
assert(exists(other.path..'\\bindings\\WHM.lua'))
print('Profile browser, cancel, confirmation and missing current job passed.')
local function cleanup(p)
    assert(p:sub(1,#root)==root)
    for _,e in ipairs(fs.list(p)) do
        assert(not e.link)
        local child=p..'\\'..e.name
        if e.dir then cleanup(child) else assert(os.remove(child)) end
    end
    assert(win.RemoveDirectoryA(p)~=0)
end
cleanup(root)
print('Profile round trip, validation, stale preview, backup, full replacement and rollback passed.')
