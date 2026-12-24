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
unsigned long __stdcall GetFileAttributesA(const char*);
unsigned long __stdcall GetLogicalDrives(void);
int __stdcall CreateDirectoryA(const char*,void*);
void* __stdcall CreateFileA(const char*,unsigned long,unsigned long,void*,unsigned long,unsigned long,void*);
int __stdcall WriteFile(void*,const void*,unsigned long,unsigned long*,void*);
int __stdcall FlushFileBuffers(void*);
int __stdcall CloseHandle(void*);
]]
local win=ffi.load('kernel32')
local M={}

local function stage(path,data)
    assert(loadstring(data),'Invalid binding data')
    local temp=path..'.writing'
    local f=assert(io.open(temp,'wb'))
    local result=f:write(data)
    if not f:close() or not result then
        os.remove(temp)
        error('Cannot write '..temp)
    end
    return temp
end

function M.replace(path,data)
    local temp=stage(path,data)
    if win.MoveFileExA(temp,path,9)==0 then
        os.remove(temp)
        error('Cannot replace '..path)
    end
end

-- Global moves span two files. Stage both before installing either. Retain the
-- previous global file for recovery if Windows refuses the second replacement.
function M.replacePair(globalPath,globalData,jobPath,jobData)
    local restore=globalPath..'.rollback'
    local first=stage(globalPath,globalData)
    local ok,second=pcall(stage,jobPath,jobData)
    if not ok then os.remove(first); error(second) end
    if win.CopyFileA(globalPath,restore,1)==0 then
        os.remove(first)
        os.remove(second)
        error('Cannot back up globals. Check '..restore)
    end
    if win.MoveFileExA(first,globalPath,9)==0 then
        os.remove(first)
        os.remove(second)
        os.remove(restore)
        error('Cannot replace '..globalPath)
    end
    if win.MoveFileExA(second,jobPath,9)==0 then
        os.remove(second)
        assert(win.MoveFileExA(restore,globalPath,9)~=0,'Restore globals from '..restore..' before reloading.')
        error('Could not save job. Restored global bindings.')
    end
    os.remove(restore)
end

-- Used by the in-game browser and by full-profile replacement.
function M.drives()
    local mask=win.GetLogicalDrives()
    local entries={}
    for i=0,25 do
        if bit.band(mask,bit.lshift(1,i))~=0 then
            entries[#entries+1]={name=string.char(65+i)..':\\',dir=true}
        end
    end
    return entries
end

function M.list(folder)
    local fd=ffi.new('VCB_FindData[1]')
    local h=win.FindFirstFileA(folder..'\\*',fd)
    local entries={}
    if h==ffi.cast('void*',-1) then
        assert(win.GetLastError()==2,'Cannot read '..folder)
        return entries
    end
    repeat
        local name=ffi.string(fd[0].name)
        if name~='.' and name~='..' then
            local a=fd[0].attributes
            entries[#entries+1]={name=name,dir=bit.band(a,16)~=0,link=bit.band(a,0x400)~=0}
        end
    until win.FindNextFileA(h,fd)==0
    local err=win.GetLastError()
    win.FindClose(h)
    assert(err==18,'Incomplete directory listing: '..folder)
    return entries
end

local function copyTree(from,to,skip,prefix)
    assert(win.CreateDirectoryA(to,nil)~=0,'Cannot create '..to)
    for _,entry in ipairs(M.list(from)) do
        local name=entry.name
        local a,b=from..'\\'..name,to..'\\'..name
        local key=(prefix or '')..name:lower()
        assert(not entry.link,'Linked folder or file: '..a)
        if entry.dir then copyTree(a,b,skip,key..'\\')
        elseif not (skip and skip[key]) then assert(win.CopyFileA(a,b,1)~=0,'Cannot copy '..a) end
    end
end

function M.read(path,limit)
    local f=assert(io.open(path,'rb'))
    local bytes=f:read(limit+1)
    f:close()
    assert(bytes and #bytes<=limit,'Empty or oversized file.')
    return bytes
end

-- CREATE_NEW never truncates an existing export, even on a name collision.
function M.writeNew(path,data)
    local handle=win.CreateFileA(path,0x40000000,0,nil,1,0x80,nil)
    assert(handle~=ffi.cast('void*',-1),'Cannot create '..path)
    local written=ffi.new('unsigned long[1]')
    local ok=win.WriteFile(handle,data,#data,written,nil)~=0 and written[0]==#data and win.FlushFileBuffers(handle)~=0
    win.CloseHandle(handle)
    if not ok then os.remove(path); error('Write failed: '..path) end
end

-- Build a sibling tree first. Keep unrelated files and remove only known
-- settings/bindings, including job files absent from the incoming profile.
function M.install(target,backup,skip,files,reload)
    local pending=backup..'.pending'
    for _,folder in ipairs({target,backup:match('^(.*)\\[^\\]+$')}) do
        local attr=win.GetFileAttributesA(folder)
        assert(attr~=4294967295 and bit.band(attr,0x410)==16,'Invalid or linked folder: '..folder)
    end
    copyTree(target,pending,skip)
    for relative,data in pairs(files) do
        local path=pending..'\\'..relative
        assert(loadstring(data),'Could not serialize '..relative)
        M.writeNew(path,data)
        assert(M.read(path,#data)==data,'Failed to verify '..relative)
    end
    local function move(a,b) return win.MoveFileExA(a,b,8)~=0 end
    assert(move(target,backup),'Cannot back up character folder. Nothing replaced.')
    if not move(pending,target) then
        assert(move(backup,target),'Restore the previous folder from '..backup)
        error('Install failed. Original folder restored.')
    end
    local ok,err=pcall(reload,false)
    if not ok then
        assert(move(target,pending) and move(backup,target),'Restore the previous folder from '..backup)
        assert(pcall(reload,true),'Original folder restored. Reload VanaCrossBar.')
        error('Import rolled back: '..tostring(err))
    end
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
