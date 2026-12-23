-- The visible binding inherits from Palette, then Job, then Global.
-- Always look up ownership from the tables. Inactive pages have no display metadata.
local Slot = {}
Slot.names = {'Global','Job','Palette'}

function Slot.resolve(job,page,globals,key)
    if page.Bindings[key] then return page.Bindings[key],3 end
    if job.Default[key] then return job.Default[key],2 end
    if globals[key] then return globals[key],1 end
end

function Slot.new(job,page,globals,key)
    local binding,source=Slot.resolve(job,page,globals,key)
    return {key=key,source=source,binding=binding,layers={globals,job.Default,page.Bindings}}
end

function Slot.occupied(slot,target)
    if slot.source~=target then return slot.layers[target][slot.key] end
end

-- Call on a detached draft only. Empty clears the selected layer, never a move.
function Slot.apply(slot,target,value,keep,replace)
    local source,key=slot.source,slot.key
    if Slot.occupied(slot,target) and not replace then return false end
    local move=value and source and source~=target and not keep
    if move then slot.layers[source][key]=nil end
    slot.layers[target][key]=value
    return true,target==1 or (move and source==1) or false
end

return Slot
