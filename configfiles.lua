-- Write complete files beside the destination, then replace in one Windows operation.
local ffi=require('ffi')
ffi.cdef[[
int __stdcall MoveFileExA(const char*, const char*, unsigned long);
int __stdcall CopyFileA(const char*, const char*, int);
typedef struct {
    unsigned long attributes, times[6], sizeHi, sizeLo, reserved[2];
    char name[260], shortName[14];
} VCB_FindData;
void* __stdcall FindFirstFileA(const char*, VCB_FindData*);
int __stdcall FindNextFileA(void*, VCB_FindData*);
int __stdcall FindClose(void*);
unsigned long __stdcall GetLastError(void);
]]
local win=ffi.load('kernel32')
local M={}

function M.replace(path,data)
    assert(loadstring(data),'Invalid binding data')
    local temp=path..'.writing'
    local f=assert(io.open(temp,'wb'))
    local result=f:write(data)
    assert(f:close() and result,'Cannot write '..temp)
    assert(win.MoveFileExA(temp,path,9)~=0,'Cannot replace '..path)
end

local function copyTree(from,to)
    local fs=ashita.fs
    assert(not fs.exists(to) and fs.create_directory(to),'Cannot create '..to)
    local fd=ffi.new('VCB_FindData[1]')
    local h=win.FindFirstFileA(from..'\\*',fd)
    if h==ffi.cast('void*',-1) then
        assert(win.GetLastError()==2,'Cannot read '..from)
        return
    end
    local ok,err=pcall(function()
        repeat
            local name=ffi.string(fd[0].name)
            if name~='.' and name~='..' then
                local a,b=from..'\\'..name,to..'\\'..name
                assert(bit.band(fd[0].attributes,0x400)==0,'Linked folder or file: '..a)
                if bit.band(fd[0].attributes,16)~=0 then copyTree(a,b)
                else assert(win.CopyFileA(a,b,1)~=0,'Cannot import '..a) end
            end
        until win.FindNextFileA(h,fd)==0
        assert(win.GetLastError()==18,'Incomplete directory listing: '..from)
    end)
    win.FindClose(h)
    assert(ok,err)
end

function M.migrate(root)
    local from,to=root..'tCrossBar',root..'VanaCrossBar'
    if ashita.fs.exists(to) or not ashita.fs.exists(from) then return false end
    local temp=to..'.import-'..os.time()
    copyTree(from,temp)
    assert(win.MoveFileExA(temp,to,0)~=0,'Could not finish import. Existing files preserved.')
    return true
end
return M
