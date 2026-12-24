-- Run from the repository root with luajit tests/multitap.lua.
-- Substitute only the host, rendering primitives, and macro execution.
local now, created, destroyed = 0, 0, 0;
local activated, selected;
local function noop() end
os.clock = function() return now; end
ashita = { memory = { find = function() return 0; end } };
T = function(t) return setmetatable(t, { __index = { append = table.insert } }); end
package.loaded.imgui = {};
package.loaded.d3d8 = { D3DCOLOR_ARGB = noop };
package.loaded.ffi = { new = function() return {}; end };
package.loaded['gdifonts.include'] = { create_object = function() return {}; end };
local Element = {};
function Element:New(alias)
    created = created + 1;
    return setmetatable({ alias = alias }, { __index = self });
end
function Element:UpdateBinding(binding) self.binding = binding; end
function Element:SetPosition(pos) self.x = pos[1] + self.OffsetX; end
function Element:HitTest(x) return self.x == x; end
function Element:Activate() activated = self.alias; end
function Element:Destroy() destroyed = destroyed + 1; end
Element.RenderIcon, Element.RenderText = noop, noop;
package.loaded.element = Element;

local combos = require('combos');
local aliases = {};
for state = 1, combos.GetStateCount(99) do
    for i = 1, 8 do
        local alias = combos.GetButtonAlias(state, i);
        assert(alias and not aliases[alias]);
        aliases[alias] = true;
    end
end
assert(aliases['RT99:8'] and aliases['LT99:1'] and aliases['RTLT:4']);

gSettings = {
    SinglePosition = { 0, 0 }, DoublePosition = { 0, 0 }, ClickToActivate = true,
    MaxTapLayers = 99, TapTimer = 0.4, EnablePriority = true,
    Controls = { test = { ComboLeft = 'L', ComboRight = 'R', Macro1 = 'A', NextPalette = 'N' } },
};
gBindings = { GetFormattedBindings = function() return {}; end, NextPalette = noop };
gBindingGUI = {
    GetActive = function() return false; end,
    Show = function(_, state, index) selected = combos.GetButtonAlias(state, index); end,
};
gController = require('controller');
gController.Layout = { Name = 'test' };
gSingleDisplay = require('singledisplay');
gDoubleDisplay = require('doubledisplay');
local single, double = gSingleDisplay, gDoubleDisplay;
local layout = { Elements = {}, Palette = {}, FixedObjects = {}, Panel = { Width = 20, Height = 10 } };
for i = 1, 16 do layout.Elements[i] = { OffsetX = i, OffsetY = 0 }; end
single.Sprite = { Begin = noop, End = noop };
single:Initialize(layout);
assert(created == 32);
single:UpdateBindings({ ['RT99:8'] = 'first' });
local last = single:GetElementByMacro(200, 8);
assert(created == 40 and last.binding == 'first');
single:UpdateBindings({ ['RT99:8'] = 'second' });
assert(single:GetElementByMacro(200, 8) == last and last.binding == 'second' and created == 40);
double.Sprite = { Begin = noop, End = noop };
double:Initialize(layout);

local function press(button, state)
    assert(gController:Trigger(button, true));
    assert(gController:GetMacroState() == state, button .. ' expected state ' .. state);
end
local function release(button)
    assert(gController:Trigger(button, false));
end
local function tap(button, state)
    press(button, state);
    release(button);
end
local function click(display, x)
    local event = { x = x, y = 1, message = 513 };
    display:HandleMouse(event);
    assert(event.blocked);
end

gSettings.MaxTapLayers = 3;
tap('L', 1);
assert(gController:Busy(now) and not gController:Busy(now+gSettings.TapTimer))
tap('L', 5);
tap('L', 7);
press('L', 7);
press('A', 7);
assert(activated == 'LT3:1');
release('L');
tap('L', 1);
press('L', 5);
single:Render(5);
click(single, 3);
assert(activated == 'LT2:3' and gController:GetMacroState() == 5);
release('L');
tap('L', 1);
click(double, 10);
assert(activated == 'RT:2');
tap('L', 1);
tap('R', 2);
tap('R', 6);
press('R', 8);
gController.BindMenuState.Active = true;
press('A', 8);
assert(selected == 'RT3:1' and activated == 'RT:2');
gController.BindMenuState.Active = false;
release('R');
press('R', 2);
press('N', 2);
release('R');
tap('R', 2);
now = now + gSettings.TapTimer;
press('R', 2);
press('L', 4);
release('R');
assert(gController:GetMacroState() == 1);
release('L');
press('L', 1);
press('R', 3);
release('L');
release('R');
gSettings.EnablePriority = false;
press('R', 2);
press('L', 3);
release('L');
release('R');
gSettings.MaxTapLayers = 1;
tap('R', 2);
tap('R', 2);

-- Two-trigger taps have their own limit and require a full release.
local function chord(first, second, expected)
    press(first, first == 'L' and 1 or 2);
    press(second, expected);
end
local function lift()
    release('L');
    release('R');
end
for layer = 2,99 do
    for base = 3,4 do
        local mode = combos.GetBothState(base, layer);
        assert(combos.GetTapCount(mode) == layer);
        local key = combos.GetButtonAlias(mode, 1);
        assert(not aliases[key]);
        aliases[key] = true;
    end
end
gController:ResetTapChains();
chord('R','L',3); lift();
chord('R','L',3); lift();
gSettings.MaxComboLayers = 2;
chord('L','R',3); lift();
assert(gController:Busy(now))

chord('R','L',201); lift();
chord('R','L',201);
press('A',201);
assert(activated == 'LTRT2:1');
lift();
gSettings.EnablePriority = true;
chord('R','L',4); lift();
chord('R','L',202);
gController.BindMenuState.Active = true;
press('A',202);
assert(selected == 'RTLT2:1');
gController.BindMenuState.Active = false;
lift();
chord('R','L',4);
release('L'); press('L',4); lift();
now = now + gSettings.TapTimer;
chord('R','L',4); lift();
chord('L','R',3); lift();
tap('L',1);
chord('L','R',3); lift();
gSettings.MaxComboLayers = 3;
chord('L','R',201); lift();
chord('L','R',203);
assert(combos.GetComboPrefix(203) == 'LTRT3');
single:Render(203);
click(single, 3);
assert(activated == 'LTRT3:3');
lift();
chord('L','R',3); lift();
gController:ResetTapChains();

-- Exercise mouse routing through the actual frame and mouse callbacks.
local events = {};
ashita.events = { register = function(name, _, fn) events[name] = fn; end };
package.loaded['state.player'] = { UpdateBLUSpells = noop };
gConfigGUI = { Render = noop };
gBindingGUI.Render = noop;
require('callbacks');
local function checkClick(x, expected)
    activated = nil;
    local down = { x = x, y = 1, message = 513 };
    local up = { x = x, y = 1, message = 514 };
    events.mouse(down);
    events.mouse(up);
    assert(activated == expected, 'Unexpected activation: ' .. tostring(activated));
    assert((down.blocked == true) == (expected ~= nil));
    assert((up.blocked == true) == (expected ~= nil));
end

gSettings.ShowDoubleDisplay = false;
gSettings.LTRTMode = 'Single';
press('L', 1);
events.d3d_present();
checkClick(3, 'LT:3');
checkClick(19, nil);
release('L');
events.d3d_present();
checkClick(3, nil);
assert(single.LastRenderState == nil);

gSettings.ShowDoubleDisplay = true;
events.d3d_present();
checkClick(19, nil);
checkClick(10, 'RT:2');
gSettings.LTRTMode = 'HalfDouble';
press('L', 1);
events.d3d_present();
checkClick(3, 'LT:3');
checkClick(10, nil);
release('L');
press('R', 2);
events.d3d_present();
checkClick(3, nil);
checkClick(10, 'RT:2');
gSettings.LTRTMode = 'FullDouble';
events.d3d_present();
checkClick(3, 'LT:3');
checkClick(10, 'RT:2');
release('R');
single:Render(1);
single:Render(0);
assert(single.LastRenderState == nil);

-- Feed physical XInput events through the live frame callback and Classic
-- layout. Only the pressed bank should contain white button fills.
local classic = dofile('resources/layouts/classic.lua')
single.Layout, double.Layout = classic.Single, classic.Double
local tx = { Rect={right=32,bottom=32}, Scale={x=1.25,y=1.25} }
local lit, sprites, centers, circles, spritePos
for _,display in ipairs({single,double}) do
    display.Layout.Textures = { Dpad=tx, Buttons=tx }
    display.Sprite.Draw = function(_,_,_,_,_,_,pos)
        sprites=sprites+1
        spritePos[sprites]={pos.x,pos.y}
    end
end
local ui=package.loaded.imgui
local draw=setmetatable({}, {__index=function() return noop end})
function ui.GetBackgroundDrawList() centers=centers+1; return draw end
function ui.GetColorU32(c) return c end
function draw:AddCircleFilled(p,r,c)
    circles[#circles+1]=p
    if c[1]>0.9 then table.insert(lit,p) end
end
function draw:AddRectFilled(a,b,c)
    if c[1]>0.9 then table.insert(lit,{(a[1]+b[1])/2,(a[2]+b[2])/2}) end
end
local function frame(count,expected)
    lit,sprites,centers,circles,spritePos={},0,0,{},{}
    events.d3d_present()
    assert(centers==count and #lit==expected)
end
local function input(button,pressed)
    local e={button=button,state=type(pressed)=='number' and pressed or (pressed and 1 or 0)}
    gController:HandleInput(e)
    assert(e.blocked)
end
local xbox=dofile('resources/controllers/xbox.lua')
xbox.Name='xbox'
gController.Layout=xbox
gSettings.Controls.xbox={}
for k,v in pairs(xbox.Defaults) do gSettings.Controls.xbox[k]=v end
gSettings.ShowControllerFeedback=true
gController:ResetTapChains()
local lt,rt,up,a=32,33,0,12
-- Xbox draws one D-pad disc followed by the four face buttons per bank.
local function checkBanks(first,last,dx,dy,bx,by)
    assert(#circles==(last-first+1)*5)
    for bank=first,last do
        local i=(bank-first)*5
        local x=388*bank
        assert(circles[i+1][1]==x+80+dx and circles[i+1][2]==77+dy)
        assert(circles[i+2][1]==x+254+bx and circles[i+4][1]==x+254+bx)
        assert(circles[i+3][2]==77+by and circles[i+5][2]==77+by)
    end
end
-- Old settings and explicit zeros both preserve the original layout.
gSettings.ShowName=false
frame(4,0)
checkBanks(0,1,0,0,0,0)
gSettings.ShowName=true
frame(4,0)
checkBanks(0,1,0,0,0,0)
gSettings.DpadOffsetX,gSettings.DpadOffsetY=-3,4
gSettings.ButtonsOffsetX,gSettings.ButtonsOffsetY=5,-2
local position=require('buttonglyphs').hudPosition
local pos={}
local graphic={ControllerGraphic=true,Texture='Dpad',OffsetX=90,OffsetY=85.5}
position(graphic,{50,30},pos)
assert(pos.x==137 and pos.y==119.5)
graphic.ControllerGraphic=nil
position(graphic,{50,30},pos)
assert(pos.x==140 and pos.y==115.5)
frame(4,0)
checkBanks(0,1,-3,4,5,-2)
gConfigGUI.ForceDisplay=single
frame(2,0)
checkBanks(0,0,-3,4,5,-2)
gConfigGUI.ForceDisplay=nil
gSettings.ShowControllerFeedback=false
frame(0,0)
assert(sprites==4)
for i,p in ipairs(spritePos) do
    local o=classic.Double.FixedObjects[i]
    local pad=o.Texture=='Dpad'
    assert(p[1]==o.OffsetX+(pad and -3 or 5) and p[2]==o.OffsetY+(pad and 4 or -2))
end
gSettings.ShowControllerFeedback=true
input(lt,true);input(up,true)
frame(4,1)
assert(activated=='LT:1' and lit[1][1]==77 and lit[1][2]<81)
now=now+2
frame(4,1) -- Holds persist independently of action flash duration.
input(a,true)
frame(4,2)
checkBanks(0,1,-3,4,5,-2)
input(up,false)
frame(4,1)
assert(lit[1][1]==259 and lit[1][2]>75)
gConfigGUI.ForceDisplay=single
frame(2,0)
gConfigGUI.ForceDisplay=nil
input(rt,true)
frame(2,0) -- A held across a layer change cannot light the new layer.
input(a,false);input(up,true)
frame(2,1)
assert(activated=='LTRT:1')
input(lt,false)
frame(4,0)
input(up,false)
gSettings.LTRTMode='HalfDouble'
gSettings.Controls.xbox.Macro1,gSettings.Controls.xbox.Macro3='Dpad_Down','Dpad_Up'
input(up,true)
frame(2,1)
checkBanks(1,1,-3,4,5,-2)
assert(activated=='RT:3' and lit[1][1]==465 and lit[1][2]<81)
gSettings.ShowControllerFeedback=false
frame(0,0)
assert(sprites==2)
gSettings.ShowControllerFeedback=true
input(up,false);input(rt,false)
gSettings.LTRTMode='Single'
input(lt,true);input(up,true)
frame(2,1)
input(up,false)
frame(2,0)
input(lt,false)
frame(4,0)
gSettings.DpadOffsetX,gSettings.DpadOffsetY=0,0
gSettings.ButtonsOffsetX,gSettings.ButtonsOffsetY=0,0
frame(4,0)
checkBanks(0,1,0,0,0,0)
-- The DualSense reports a single hat value, including transitions between
-- directions without returning to neutral. Test the real DirectInput path.
local ps=dofile('resources/controllers/dualsense.lua')
ps.Name='dualsense'
gController.Layout=ps
gSettings.Controls.dualsense=ps.Defaults
local point
function draw:PathLineTo(p) point=p end
function draw:PathFillConvex(color)
    if color[1]>0.9 then table.insert(lit,point) end
end
input(54,128);input(32,0)
frame(2,1)
assert(lit[1][2]<77)
input(32,9000)
frame(2,1)
assert(lit[1][1]>80)
input(32,-1)
frame(2,0)
input(49,128)
frame(2,1)
assert(lit[1][2]>77)
input(54,0)
frame(4,0)
input(49,0)
print('Classic HUD holds, releases, remaps, previews, layer and bank isolation passed.')

single:Destroy();
assert(destroyed == created - 16); -- Double display owns the remaining elements.
print('Multi-tap regression tests passed.');
