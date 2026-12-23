-- Synthetic Windows migration test. Never touches Game or an existing directory.
local ffi=require('ffi')
ffi.cdef[[
unsigned long __stdcall GetFileAttributesA(const char*);
int __stdcall CreateDirectoryA(const char*,void*);
int __stdcall RemoveDirectoryA(const char*);
]]
local win=ffi.load('kernel32')
local function mkdir(p) return win.CreateDirectoryA(p,nil)~=0 end
ashita={fs={exists=function(p) return win.GetFileAttributesA(p)~=4294967295 end,create_directory=mkdir}}
local M=require('configfiles')
local root=os.getenv('TEMP')..'\\vcb-test-'..os.time()..'-'..tostring({}):sub(-7)
assert(mkdir(root))
local function read(p)
    local f=assert(io.open(p,'rb'))
    local s=f:read('*a'); f:close(); return s
end
local old=root..'\\tCrossBar'
local new=root..'\\VanaCrossBar'
assert(mkdir(old) and mkdir(old..'\\resources') and mkdir(old..'\\resources\\controllers'))
local file='\\resources\\controllers\\test.lua'
M.replace(old..file,'return 11')
assert(M.migrate(root..'\\'))
assert(read(new..file)=='return 11' and read(old..file)=='return 11')
M.replace(new..file,'return 12')
assert(not M.migrate(root..'\\') and read(new..file)=='return 12')
assert(not pcall(M.replace,new..file,'broken {') and read(new..file)=='return 12')
-- Failure after installing globals must restore their original bytes.
local globals,job=root..'\\globals.lua',root..'\\SMN.lua'
M.replace(globals,'return 1')
M.replacePair(globals,'return 2',job,'return 3')
assert(read(globals)=='return 2' and read(job)=='return 3')
assert(not pcall(M.replacePair,globals,'return 4',job,'bad {'))
assert(read(globals)=='return 2' and read(job)=='return 3')
-- The second target is an existing directory. Windows refuses to replace it.
local success,reason=pcall(M.replacePair,globals,'return 5',old,'return 6')
assert(not success and reason:find('Restored global bindings',1,true))
assert(read(globals)=='return 2')
assert(os.remove(globals) and os.remove(job))
for _,path in ipairs({old,new}) do
    assert(os.remove(path..file))
    for _,suffix in ipairs({'\\resources\\controllers','\\resources',''}) do
        assert(win.RemoveDirectoryA(path..suffix)~=0)
    end
end
assert(win.RemoveDirectoryA(root)~=0)
print('Windows migration, nested resources, non-overwrite and atomic replacement passed.')
