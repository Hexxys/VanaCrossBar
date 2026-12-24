-- Offline integration across the actual element, updaters and macro dispatcher.
local function noop() end
local function zero() return 0 end
local function me(self) return self end
local function identity(_,v) return v end
T=function(t)
    return setmetatable(t,{__index={append=table.insert,contains=function(a,v)
        for _,x in ipairs(a) do if x==v then return true end end
        return false
    end}})
end
debug.setmetatable(noop,{__index={
    bind1=function(f,a) return function(...) return f(a,...) end end,
    bind2=function(f,b) return function(a,...) return f(a,b,...) end end,
    oncef=function(f) f() end,
}})
package.loaded.d3d8={D3DCOLOR_ARGB=zero}
package.loaded.ffi={new=function() return {} end}
package.loaded['gdifonts.include']={}
package.loaded['gdifonts.encoding']={UTF8_To_ShiftJIS=identity}
package.loaded['state.skillchain']={}
ashita={memory={find=zero,read_uint32=zero}}
gSettings={}
local game, jobs, spells, known, timers, actions = {},{MainJob=4,SubJob=3,MainJobLevel=75,SubJobLevel=37},{},{},{},{}
local cap, mp, sub, zoning, stock, tp = 75,500,3,0,2,1000
game.GetPlayer,game.GetParty,game.GetTarget,game.GetRecast=me,me,me,me
game.GetMemoryManager,game.GetResourceManager,game.GetChatManager=me,me,me
game.GetTargetIndex,game.GetIsSubTargetActive=zero,zero
function game:GetIsZoning() return zoning end
function game:GetLoginStatus() return 2 end
function game:GetMemberTargetIndex() return 1 end
function game:GetMainJob() return jobs.MainJob end
game.GetMemberMainJob=game.GetMainJob
function game:GetSubJob() return sub end
game.GetMemberSubJob=game.GetSubJob
function game:GetMainJobLevel() return jobs.MainJobLevel end
function game:GetSubJobLevel() return jobs.SubJobLevel end
game.GetMemberSubJobLevel=game.GetSubJobLevel
function game:GetMemberMainJobLevel() return cap end
function game:GetMemberMP() return mp end
function game:GetMemberTP() return tp end
function game:GetJobData() return jobs end
function game:GetLoggedIn() return true end
function game:GetBuffs() return {} end
function game:HasSpell(res) return known[res.Index] end
function game:KnowsSpell(res) return known[res.Index] end
function game:KnowsAbility(id) return known[id] end
function game:GetSpellById(id) return spells[id] end
function game:GetSpellTimer(id) return timers[id] or 0 end
function game:GetAbilityTimer() return timers.ja or 0 end
function game:GetAbilityById(id) return {Id=id,RecastTimerId=0,ManaCost=0,TPCost=0} end
function game:GetItemById(id) return {Id=id,Flags=0x200} end
function game:GetItemData() return {Locations={{Container=0,Index=1}}} end
function game:GetItemTable() return {Count=stock} end
function game:QueueCommand(_,cmd) actions[#actions+1]=cmd end
AshitaCore=game
package.loaded['state.player']=game
package.loaded['state.inventory']=game
gTextureCache={GetTexture=function(_,name) return {Texture=name,Width=32,Height=32} end}
local Element=require('element')
local function element()
    local e=Element:New('RTLT2:1',{Icon={Width=32,Height=32,OffsetX=0,OffsetY=0}})
    e.PositionX,e.PositionY=0,0
    return e
end
local function action(kind,id,name,flags)
    return {ActionType=kind,Id=id,Macro={name},Label=name,Image=name,Fallback=flags}
end
local function spell(id,name,level,whm,cost,buff)
    known[id]=true
    spells[id]={Index=id,LevelRequired={-1,-1,-1,whm or -1,level or -1},
        ManaCost=cost,JobPointMask=0,Requirements=buff or 0,Type=2}
    return action('Spell',id,name)
end
local function stack(...) return {ActionType='Adaptive',Entries={...}} end
local single,double=element(),element()
local function bind(b) single:UpdateBinding(b);double:UpdateBinding(b) end
local icon
local sprite={Draw=function(_,tx) icon=tx end}
local function check(name,ready)
    double:RenderIcon(sprite)
    assert(double.State.Name==name, double.State.Name..' instead of '..name)
    if name~='Unavailable' then assert(icon==name) end
    if ready~=nil then assert(double.State.Ready==ready) end
end
local function press(name)
    local n=#actions
    single:Activate()
    if name then assert(#actions==n+1 and actions[n+1]==name)
    else assert(#actions==n) end
end
local fire4=spell(4,'Fire IV',70,nil,120)
local fire3=spell(3,'Fire III',50,nil,80)
local fire2=spell(2,'Fire II',30,nil,40)
local fire=spell(1,'Fire',1,nil,10)
bind(stack(fire4,fire3,fire2,fire))
check('Fire IV',true);press('Fire IV')
cap=55
press(nil) -- changed since last render
check('Fire III',true);press('Fire III')
cap=35;check('Fire II',true)
known[2]=false;check('Fire',true)
local cachedKnowledge=game.KnowsSpell
function game:KnowsSpell(res) return res.Index==2 end
check('Unavailable',false);press(nil)
game.KnowsSpell=cachedKnowledge
cap=75;mp=30;check('Fire IV',false)
assert(double.State.Cost=='120')
fire4.Fallback={Cost=true}
bind(stack(fire4,fire))
check('Fire',true)
mp=500;timers[4]=180;check('Fire IV',false)
assert(double.State.Recast=='3')
fire4.Fallback={Recast=true}
bind(stack(fire4,fire))
check('Fire',true)
local sneak=spell(5,'Sneak',nil,20,12)
local oil=action('Item',10,'Silent Oil')
bind(stack(sneak,oil))
check('Sneak',true)
timers[5]=180
check('Sneak',false);press('Sneak')
cap=30
press(nil);check('Silent Oil',true);press('Silent Oil')
assert(double.State.Cost=='2')
stock=0;check('Unavailable',false);press(nil)
stock=2;zoning=1;check('Unavailable',false);press(nil)
zoning=0;sub=1;check('Unavailable',false);press(nil)
jobs.SubJob=1;cap=75;check('Silent Oil',true)
sneak.Fallback={Job=false}
bind(stack(sneak,oil));check('Unavailable',false);press(nil)
local special=spell(6,'Special',1,nil,1,16)
bind(stack(special,fire));check('Special',false)
special.Fallback={Buff=true}
bind(stack(special,fire));check('Fire',true)
local trust=spell(7,'Trust',1,nil,0)
trust.ActionType='Trust'
bind(stack(trust,fire));check('Trust',true)
known[7]=false;check('Fire',true)
local fixed=stack(fire4,fire)
fixed.FixedDisplay=true
bind(fixed)
cap=35
check('Fire IV',true)
assert(double.State.Cost=='10')
press('Fire')
cap=75
local cmd=action('Command',nil,'/echo fallback')
local ws=action('Weaponskill',9,'Blade',{Cost=true})
local ja=action('Ability',513,'Focus',{Recast=true})
known[9],known[513]=true,true
bind(stack(ja,ws,cmd))
check('Focus',true)
timers.ja=120;check('Blade',true)
tp=0;check('/echo fallback',true);press('/echo fallback')
known[513]=false;known[9]=false;tp=1000;check('/echo fallback')
cap=0;check('Unavailable',false);press(nil)
bind(cmd);check('/echo fallback',true);press('/echo fallback')
local attack=action('Command',nil,'Attack')
local status,target,server,login,index=0,12,100,2,1
game.GetEntity=me
function game:GetMemberServerId(slot) assert(slot==0);return 100 end
function game:GetMemberTargetIndex(slot) assert(slot==0);return index end
function game:GetServerId(i) assert(i==1);return server end
function game:GetStatus(i) assert(i==1);return status end
function game:GetTargetIndex(slot) assert(slot==0);return target end
local subtarget=0
function game:GetIsSubTargetActive() return subtarget end
function game:GetLoginStatus() return login end
for _,line in ipairs({'/attack','/attack <t>'}) do
    attack.Macro={line}
    bind(attack);check('Attack',true)
    press('/attack')
    press('/attack') -- first engage failed
    subtarget=1;press(nil)
    subtarget=0
    status=1
    press('/attack off')
    target=0
    press('/attack off') -- disengage without a selected target
    status=0
    press(nil)
    target=12
    press('/attack')
    assert(attack.Macro[1]==line)
end
cap=75
bind(stack(ja,attack));check('Attack',true)
status=1;press('/attack off') -- changed since last render
status=0;press('/attack')
bind(attack)
status=33;press(nil)
status=2;press(nil)
status=nil;press(nil)
status=1;zoning=1;press(nil)
zoning=0;server=101;press(nil)
server=100;index=0;press(nil)
index=1;login=0;press(nil)
login=2
-- The stored Engage only key stays compatible, but never becomes a name search.
attack.Macro={'/attack on'}
bind(attack);press(nil) -- already fighting
status=0;press('/attack')
subtarget=true;press(nil)
subtarget=false;target=0;press(nil)
target=12;bind(stack(ja,attack));press('/attack')
status=1;press(nil)
assert(attack.Macro[1]=='/attack on')
for _,line in ipairs({'/attack off','/attack <st>','/echo test'}) do
    attack.Macro={line}
    bind(attack);press(line)
end
attack.Macro={'/attack','/echo test'}
bind(attack)
local before=#actions
double:Activate()
assert(#actions==before+2 and actions[before+1]=='/attack' and actions[before+2]=='/echo test')
attack.Macro={'/attack on','/echo test'}
bind(attack)
before=#actions
double:Activate()
assert(#actions==before+2 and actions[before+1]=='/attack on' and actions[before+2]=='/echo test')
local raw=action('Macro',nil,'Raw')
for _,line in ipairs({'/attack','/attack <t>','/attack on','/echo hi'}) do
    raw.Macro={line}
    bind(raw);check('Raw',true);press(line)
    bind(stack(ja,raw));check('Raw',true);press(line)
end
raw.Macro={'/attack','/echo test'}
bind(raw)
before=#actions
double:Activate()
assert(#actions==before+2 and actions[before+1]=='/attack' and actions[before+2]=='/echo test')
print('Live attack state, legacy bindings, adaptive changes and custom command isolation passed.')
local wave=action('Emote',nil,'Wave')
wave.Emote='/wave'
wave.Macro={'/wave motion'}
bind(wave);check('Wave',true);press('/wave motion')
cap=75
bind(stack(ja,wave));check('Wave',true);press('/wave motion')
bind(nil);double:RenderIcon(sprite);press(nil)
single:Destroy();double:Destroy()
print('Adaptive levels, costs, recasts, subjobs, inventory, buffs, actions and cross-display activation passed.')
