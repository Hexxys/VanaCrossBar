-- Optional VanaWardrobe integration. No files or addon globals are shared.
local wire=require('vwwire')
local M={}
local pending={}
local unavailable='No reply. Load VanaWardrobe with Outfit API v1 and try again.'

function M.valid(uid)
    return type(uid)=='string' and #uid<=40 and
        (uid=='clear' or uid=='restore' or uid:match('^w%d+%-%d+$')~=nil)
end

local function finish(r,err)
    pending[r.id]=nil
    r.done,r.error=true,err
    if err and r.action then Error(err) end
end

local function request(action)
    local r={id=wire.id(),action=action,expires=os.clock()+3,rows={}}
    pending[r.id]=r
    if not wire.send(wire.request,r.id,action and 'use' or 'list',action or '') then
        finish(r,unavailable)
    end
    return r
end

function M.list() return request() end
function M.use(uid)
    if not M.valid(uid) then Error('Invalid outfit binding.'); return end
    request(uid)
end

function M.receive(e)
    local id,verb,body=wire.read(e,wire.reply)
    local r=pending[id]
    if not r then return end
    if verb=='error' then finish(r,body:sub(1,200)); return end
    if r.action then
        if verb=='ok' then finish(r) end
    elseif verb=='list' or verb=='more' then
        for line in body:gmatch('[^\n]+') do
            local uid,name=line:match('^(w%d+%-%d+) (.+)$')
            if not M.valid(uid) or #name>48 or name:find('##',1,true) or #r.rows>=1000 then
                finish(r,'Invalid outfit list.'); return
            end
            r.rows[#r.rows+1]={uid=uid,label=name,search=name:lower()}
        end
        if verb=='list' then finish(r) end
    end
end

function M.tick()
    if not next(pending) then return end
    local now=os.clock()
    for _,r in pairs(pending) do if now>=r.expires then finish(r,unavailable) end end
end

return M
