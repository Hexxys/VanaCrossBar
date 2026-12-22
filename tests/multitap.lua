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

single:Destroy();
assert(destroyed == created - 16); -- Double display owns the remaining elements.
print('Multi-tap regression tests passed.');
