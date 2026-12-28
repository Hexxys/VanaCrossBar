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
-- Execute the actual one-press path against a simulated delayed wardrobe swap.
local call=action('Ability',597,'Melodia')
call.JugId,call.Macro=17865,{}
local pet,zone,ammo,clock,step=0,230,17864,5
local equip='/equip ammo "Sng. Herb. Brth."'
local summon='/ja "Call Beast" <me>'
local msg
function Message(text) msg=text end
function Error(err) error(err) end
function game:GetMemberZone() return zone end
function game:GetPetTargetIndex() return pet end
function game:GetAbilityTimerId(slot) return slot==1 and 104 or 0 end
function game:GetAbilityById(id) return {Id=id,Name={'Call Beast'},RecastTimerId=104,ManaCost=0,TPCost=0} end
function game:GetItemById(id) return {Id=id,Name={'Sng. Herb. Brth.'},Slots=8,Level=43} end
function game:GetItemData() return {Locations={{Container=8,Index=1},{Container=3,Index=1}}} end
function game:GetItemTable() return {Id=17865,Count=stock} end
game.GetInventory=me
function game:GetEquippedItem(slot) assert(slot==3);return {Index=8*256+1} end
function game:GetContainerItem(bag,i) assert(bag==8 and i==1);return {Id=ammo,Count=stock} end
package.loaded['gdifonts.encoding'].ShiftJIS_To_UTF8=identity
local originalClock,originalSleep=os.clock,coroutine.sleep
function os.clock() return clock end
function coroutine.sleep(delay)
    coroutine.yield(delay)
end
local function run(...)
    clock=clock+3
    local n=#actions
    local thread=coroutine.create(function() single:Activate() end)
    local ok,delay=coroutine.resume(thread)
    local ticks=0
    while ok and coroutine.status(thread)=='suspended' do
        ticks=ticks+1
        assert(delay==0.1 and ticks<=20)
        clock=clock+delay
        if step then step(ticks) end
        ok,delay=coroutine.resume(thread)
    end
    assert(ok,delay)
    assert(#actions==n+select('#',...), 'unexpected command count')
    for i,expected in ipairs({...}) do assert(actions[n+i]==expected,actions[n+i]) end
    assert(gController.RunningMacros==0)
end
gController={RunningMacros=0}
jobs.MainJob,known[597],stock,timers.ja=9,true,4,0
bind(call);check('Melodia',true);assert(double.State.Cost=='4')
run(equip);assert(msg:find('cancelled'))
step=function(tick)
    if tick==1 then double:Activate() end
    if tick==3 then ammo=17865 end
end
run(equip,summon)
local sent=#actions
double:Activate();assert(#actions==sent and gController.RunningMacros==0)
run(summon)
ammo=17864
step=function() zone=zone+1;ammo=17865 end
run(equip)
ammo=17864
step=function() timers.ja=120;ammo=17865 end
run(equip)
timers.ja,ammo=0,17864
step=function() pet=55 end
run(equip)
check('Melodia',false);run()
pet=0;timers.ja=120;check('Melodia',false);run()
timers.ja=0;stock=0;check('Melodia',false);run()
bind(stack(call,cmd));check('/echo fallback',true)
stock=2;press(nil);check('Melodia',true)
cap=42;check('/echo fallback',true)
bind(call);check('Melodia',false);run()
cap=75;zoning=1;run()
zoning=0;known[597]=false;run()
known[597]=true;ammo=17865
bind(stack(call,cmd));check('Melodia',true);run(summon)
bind(action('Ability',597,'manual'));run('manual')
-- Reward follows the synced main level and the stock of the chosen tier.
local food=require('petammo')
assert(food.reward==590 and #food.foods==8)
local bins={[17016]=8,[17017]=2,[17021]=5,[17022]=9}
function game:GetItemData(id)
    if bins[id] then return {Locations={{Container=0,Index=id},{Container=8,Index=id},{Container=1,Index=id}}} end
end
function game:GetItemTable(bag,id)
    return {Id=id,Count=bag==0 and math.min(bins[id],1) or bag==8 and math.max(0,bins[id]-1) or 99}
end
function game:GetItemById(id)
    return {Id=id,Flags=0x800,Slots=8,Jobs=0xFFFFFFFF,Name={food.byId[id].name},Level=(id-17015)*12}
end
function game:GetAbilityById(id) return {Id=id,Name={'Reward'},RecastTimerId=103,ManaCost=0,TPCost=0} end
function game:GetAbilityTimerId(slot) return slot==1 and 103 or 0 end
function game:GetServerId(i) return i==1 and server or i+1000 end
function game:GetHPPercent(i) return i==42 and 0 or 75 end
function game:GetContainerItem() return {Id=ammo,Count=bins[ammo] or 0} end
local reward=action('Ability',590,'Reward')
reward.RewardFood,reward.Macro='highest',{}
local useReward='/ja "Reward" <me>'
local function preview(tier,n,ready)
    double:RenderIcon(sprite)
    assert(double.State.Name==tier and double.State.Cost==tostring(n) and double.State.Ready==ready,
        double.State.Name..' x'..double.State.Cost..' ready '..tostring(double.State.Ready))
end
known[590],pet,cap,ammo=true,5,75,17016
bind(reward);preview('Zeta',5,true)
step=function() ammo=17021 end
run('/equip ammo "Pet Food Zeta"',useReward)
run(useReward)
cap=71;preview('Beta',2,true)
cap=23;preview('Alpha',8,true)
cap=24;preview('Beta',2,true)
step=function() ammo=17017 end
run('/equip ammo "Pet Food Beta"',useReward)
bins[17017]=0;preview('Alpha',8,true)
bins[17016]=0;preview('Reward',0,false);run()
bins[17016]=8
local fixed=action('Ability',590,'Only Beta')
fixed.Macro,fixed.RewardFood={},17017
bind(fixed);preview('Only Beta',0,false);run()
bins[17017]=2
cap=23;preview('Only Beta',2,false);run()
cap=75;preview('Only Beta',2,true);run(useReward)
pet=0;preview('Only Beta',2,false);run()
pet=42;preview('Only Beta',2,false);run()
pet=5;timers.ja=180;preview('Only Beta',2,false);run()
timers.ja=0
bind(stack(reward,cmd));preview('Zeta',5,true)
local swap='/equip ammo "Pet Food Zeta"'
step=function() pet=6;ammo=17021 end
run(swap)
ammo=17016;step=function() cap=24 end
run(swap)
cap=75;step=function() ammo=17017 end
run(swap);assert(msg:find('cancelled'))
bins[17021]=0;preview('Beta',2,true);run(useReward)
local fixedDisplay=stack(reward,cmd)
fixedDisplay.FixedDisplay=true
bind(fixedDisplay);preview('Reward',2,true)
bins[17017],bins[17016]=0,0
bind(stack(fixed,cmd));check('/echo fallback',true)
reward.Label='Heal'
bind(reward);bins[17021]=3;preview('Heal',3,true)
known[590]=false;run()
bind(action('Ability',590,'manual reward'));run('manual reward')
print('Reward tiers, inventory and wardrobe counts, level sync, pet changes and guarded activation passed.')
os.clock,coroutine.sleep=originalClock,originalSleep
print('Call Beast timing, cancellation, stock, sync and adaptive activation passed.')
do
    local modifier,cost=0,2
    function game:GetAbilityById(id)
        return {Id=id,RecastTimerId=102,ManaCost=cost,TPCost=0}
    end
    function game:GetAbilityTimerId(slot) return slot==3 and 102 or 0 end
    function game:GetAbilityCalc2(slot) assert(slot==3);return modifier end
    local move=action('Pet command',1204,'Sheep Song',{Recast=true})
    move.Macro={'/pet "Sheep Song" <me>'}
    known[1204],known[584],pet=true,true,5
    local function ready(ticks,n,display,usable)
        timers.ja=ticks
        check('Sheep Song',usable)
        assert(double.State.Cost==n and double.State.Recast==display,
            tostring(double.State.Cost)..' recast '..tostring(double.State.Recast))
    end
    bind(move)
    ready(5400,'0/2','1:00',false)
    ready(3601,'0/2','31',false)
    ready(3600,'1/2','30',false)
    ready(1801,'1/2','1',false)
    ready(1800,'2/2','',true)
    ready(0,'3/2','',true)
    press(move.Macro[1])
    modifier=-30
    ready(2400,'1/2','20',false)
    ready(1200,'2/2','',true)
    modifier=0
    bind(stack(move,cmd))
    timers.ja=3600;check('/echo fallback',true)
    timers.ja=1800;check('Sheep Song',true)
    pet=0;check('/echo fallback',true)
    pet=5;known[1204]=false;check('/echo fallback',true)
    known[1204]=true
    move.ActionType='Ability'
    cost=1;bind(move);ready(3600,'1/1','',true)
    cost=3;bind(move);ready(3600,'1/3','1:00',false)
    cost=0;bind(move);ready(3600,'1/2','30',false)
    bind(action('Pet command',584,'Sic'))
    check('Sic',false);assert(double.State.Cost=='' and double.State.Recast=='1:00')
    timers.ja=0;check('Sic',true)
    print('Ready charge thresholds, modifiers, client overrides, pet loss, adaptive fallback and Sic passed.')
end
do
    local active,rage,ward='Garuda',0,0
    function game:GetName(i) assert(i==pet);return active end
    function game:GetAbilityById(id)
        return {Id=id,RecastTimerId=id==1107 and 174 or 173,ManaCost=id==1107 and 129 or 164,TPCost=0}
    end
    function game:GetAbilityTimerId(i) return ({[2]=173,[6]=174})[i] or 0 end
    function game:GetAbilityTimer(i) return i==2 and rage or i==6 and ward or 0 end
    local claws=action('Pet command',1110,'Predator Claws',{Recast=true,Cost=true})
    local haste=action('Pet command',1107,'Hastega')
    claws.Macro={'/pet "Predator Claws" <t>'}
    haste.Macro={'/pet "Hastega" <me>'}
    known[1110],known[1107],pet,mp=true,true,5,164
    bind(claws);check('Predator Claws',true)
    assert(double.State.Cost=='164' and double.State.Available)
    press(claws.Macro[1])
    mp=163;check('Predator Claws',false)
    assert(double.State.Available and double.State.CostMissing)
    mp=164;rage=1800;check('Predator Claws',false)
    assert(double.State.Recast=='30')
    bind(haste);check('Hastega',true)
    assert(double.State.Cost=='129' and double.State.Recast=='')
    press(haste.Macro[1])
    ward=720;check('Hastega',false)
    assert(double.State.Recast=='12')
    rage=0;bind(claws);check('Predator Claws',true)
    active='Shiva';check('Predator Claws',false);assert(not double.State.Available)
    active='Garuda';pet=0;check('Predator Claws',false)
    pet=5;known[1110]=false;check('Predator Claws',false)
    known[1110]=true;ward=0
    bind(stack(claws,haste,cmd));check('Predator Claws',true)
    rage=600;check('Hastega',true)
    rage=0;mp=129;check('Hastega',true)
    active='Fenrir';check('/echo fallback',true)
    haste.ActionType='Ability';bind(haste);check('Hastega',false)
    active='Garuda';check('Hastega',true)
    bins[17016]=2
    haste.CostOverride={17016}
    bind(haste);check('Hastega',true)
    mp=128;check('Hastega',false);assert(double.State.Cost=='2')
    print('Avatar changes, MP thresholds, independent Rage and Ward timers and adaptive choices passed.')
end
do
    local w=require('wardrobe')
    local called
    w.use=function(uid) called=uid end
    local o=action('Outfit',nil,'Travel')
    o.Outfit,o.Macro='w100-2',{}
    bind(o);check('Travel',true);press(nil)
    assert(called=='w100-2')
    called=nil
    bind(stack(o,cmd));check('Travel',true);press(nil)
    assert(called=='w100-2')
end
bind(nil);double:RenderIcon(sprite);press(nil)
single:Destroy();double:Destroy()
print('Adaptive levels, costs, recasts, subjobs, inventory, buffs, actions and cross-display activation passed.')
