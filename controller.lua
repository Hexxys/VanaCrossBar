local Combos = require('combos');
local imgui = require('imgui');
local controller = {
    dInputCB = false,
    xInputCB = false,
    -- Raw physical buttons routed to macros on the current trigger layer.
    HeldButtons = {},
    BindMenuState = {
        Active = false,
        Pending = false,
        Timer = 0,
    },
    ComboState = {
        CurrentMode = 0,
        Left = false,
        Right = false,
        TapCount = 0,
        TapDeadline = 0,
    },
};

local ComboMode = Combos.Mode;

local bindCommands = {
    'BindingUp',
    'BindingDown',
    'BindingNext',
    'BindingPrevious',
    'BindingConfirm',
    'BindingCancel',
    'BindingTab'
};

local inventoryPassControls = {
    ['L2'] = true,
    ['R2'] = true,
    ['ZL'] = true,
    ['ZR'] = true
};

local inventoryPassMenus = {
    ['menu    inventor'] = true,
    ['menu    bank    '] = true,
};

local pGameMenu = ashita.memory.find('FFXiMain.dll', 0, "8B480C85C974??8B510885D274??3B05", 16, 0);
local function GetMenuName()
    local subPointer = ashita.memory.read_uint32(pGameMenu);
    local subValue = ashita.memory.read_uint32(subPointer);
    if (subValue == 0) then
        return '';
    end
    local menuHeader = ashita.memory.read_uint32(subValue + 4);
    local menuName = ashita.memory.read_string(menuHeader + 0x46, 16);
    return string.gsub(menuName, '\x00', '');
end

function controller:GetMacroState()
    return self.ComboState.CurrentMode;
end

function controller:HandleInput(e)
    local fButton = self.Layout.Buttons[e.button];
    if (type(fButton) == 'function') then
        fButton(e);
    end
end

function controller:InitializeControls()
    --Initialize any blank controls..
    local changed = false;
    if (type(gSettings.Controls) ~= 'table') then
        gSettings.Controls = {};
        changed = true;
    end
    if (gSettings.Controls[controller.Layout.Name] == nil) then
        gSettings.Controls[controller.Layout.Name] =  {};
        changed = true;
    end

    local controls = gSettings.Controls[self.Layout.Name];
    for binding,button in pairs(self.Layout.Defaults) do
        if (controls[binding] == nil) then
            controls[binding] = button;
            changed = true;
        end
    end

    if (changed) then
        settings.save();
    end
end

function controller:SetLayout(layoutName)
    self.HeldButtons = {};
    gBindingGUI:Close();
    self.BindMenuState.Active = false;
    if self.dInputCB == true then
        ashita.events.unregister('dinput_button', 'dinput_button_cb');
        self.dInputCB = false;
    end

    if self.xInputCB == true then
        ashita.events.unregister('xinput_button', 'xinput_button_cb');
        self.xInputCB = false;
    end

    local controllerLayout = LoadFile_s(GetResourcePath('controllers/' .. layoutName));
    if (controllerLayout ~= nil) then
        controllerLayout.Name = layoutName;
        self.Layout = controllerLayout;
        
        if (self.Layout ~= nil) then
            self:InitializeControls();

            if (self.Layout.DirectInput == true) then
                ashita.events.register('dinput_button', 'dinput_button_cb', self.HandleInput:bind1(self));
                self.dInputCB = true;
            end
            if (self.Layout.XInput == true) then
                ashita.events.register('xinput_button', 'xinput_button_cb', self.HandleInput:bind1(self));
                self.xInputCB = true;
            end
        end
    end
end

function controller:Busy(now)
    local s=self.ComboState
    return s.Left or s.Right or s.PrevPalette or s.NextPalette or self.BindMenuState.Active
        or self.BindMenuState.Pending or (s.TapDeadline or 0)>now
        or (s.Chord and s.Chord.Deadline>now) or (self.RunningMacros or 0)>0
end

function controller:Tick()
    local isComboPressed = (self.ComboState.Left == true) and (self.ComboState.Right == true) and (self.ComboState.PrevPalette == true) and (self.ComboState.NextPalette == true);

    if isComboPressed == true then
        if (self.BindMenuState.Pending == false) then
            self.BindMenuState.Pending = true;
            self.BindMenuState.Timer = os.clock() + gSettings.BindMenuTimer;
        elseif (self.BindMenuState.Timer ~= nil) and (os.clock() > self.BindMenuState.Timer) then
            if (gBindingGUI:GetActive()) then
                gBindingGUI:Close();
                self.BindMenuState.Active = false;
            elseif (not self.BindMenuState.Active) then
                if (gSingleDisplay) then
                    self.BindMenuState.Active = true;
                else
                    Error('Cannot open bind menu without a valid single display.  Please enter "/tc" to open the menu and select a valid layout.')
                end
            else
                self.BindMenuState.Active = false;
            end
            self.BindMenuState.Timer = nil;
        end
    else
        self.BindMenuState.Pending = false;
    end

    if (self.BindMenuState.Active == true) and (gBindingGUI:GetActive() == false) then
        if (imgui.Begin(string.format('%s v%s Binding', addon.name, addon.version), { true }, ImGuiWindowFlags_AlwaysAutoResize)) then
            imgui.Text('Press any macro combination to bind to it.');
            imgui.Text('Hold binding menu key combination to close this menu.');
            local macroState = self:GetMacroState();
            if (macroState ~= ComboMode.Inactive) then
                imgui.Separator();
                imgui.Text(string.format('Active Layer: %s [%s]', Combos.GetStateName(macroState), Combos.GetComboPrefix(macroState) or ''));
            end
            imgui.End();
        end
    end
end

function controller:ResetTapChains()
    local state = self.ComboState;
    state.Chord = nil;
    state.TapSide = nil;
    state.TapCount = 0;
    state.TapDeadline = 0;
end

-- Only one side can have a pending tap chain. Its lifetime is independent
-- of CurrentMode so activating a macro keeps the held layer available.
function controller:UpdateTrigger(side, pressed)
    local state = self.ComboState;
    local other = (side == 'Left') and 'Right' or 'Left';
    if state[side] == pressed then return; end
    -- A new layer must never inherit a press from the previous one.
    if next(self.HeldButtons) then self.HeldButtons = {}; end
    state[side] = pressed;
    local now = os.clock();
    if (not pressed) then
        state.CurrentMode = state[other] and Combos.GetTapState(other, 1) or ComboMode.Inactive;
        -- A full release arms one retry. An intervening solo tap consumes it.
        if not state[other] and state.Chord then
            if state.Chord.Released then
                state.Chord = nil;
            else
                state.Chord.Released = true;
            end
        end
    elseif (state[other]) then
        local previous = state.Chord;
        self:ResetTapChains();
        local rightFirst = (other == 'Right') and gSettings.EnablePriority;
        local base = rightFirst and ComboMode.BothTriggersRight or ComboMode.BothTriggersLeft;
        local count = 1;
        local limit = Combos.GetMaxComboLayers();
        if limit > 1 then
            if previous and previous.Released and previous.Base == base and now < previous.Deadline then
                count = math.min(previous.Count + 1, limit);
            end
            state.Chord = { Base = base, Count = count, Deadline = now + gSettings.TapTimer };
        end
        state.CurrentMode = Combos.GetBothState(base, count);
    else
        if (state.TapSide == side) and (now < state.TapDeadline) then
            state.TapCount = math.min(state.TapCount + 1, Combos.GetMaxTapLayers());
        else
            state.TapCount = 1;
        end
        state.TapSide = side;
        state.TapDeadline = now + gSettings.TapTimer;
        state.CurrentMode = Combos.GetTapState(side, state.TapCount);
    end
end

function controller:Trigger(button, pressed)
    if not pressed then self.HeldButtons[button] = nil; end
    local controls = gSettings.Controls[self.Layout.Name];

    if (gSettings.AllowInventoryPassthrough == true) then
        if inventoryPassControls[button] == true and inventoryPassMenus[GetMenuName()] == true then
            return false;
        end
    end

    if (button == controls.ComboLeft) then
        self:UpdateTrigger('Left', pressed);
        return true;
    elseif (button == controls.ComboRight) then
        self:UpdateTrigger('Right', pressed);
        return true;
    end

    if (button == controls.PreviousPalette) then
        self.ComboState.PrevPalette = pressed;
        if (pressed == true) and (self:GetMacroState() == 1) then
            self:ResetTapChains();
            gBindings:PreviousPalette();
        end
        if (self:GetMacroState() ~= 0) then
            return true;
        end
        
    elseif (button == controls.NextPalette) then
        self.ComboState.NextPalette = pressed;
        if (pressed == true) and (self:GetMacroState() == 2) then
            self:ResetTapChains();
            gBindings:NextPalette();
        end
        if (self:GetMacroState() ~= 0) then
            return true;
        end
    end

    --Don't trigger macros while binding GUI is active..
    if (gBindingGUI:GetActive()) then
        for _,command in ipairs(bindCommands) do
            if (button == controls[command]) then
                gBindingGUI:HandleButton(command, pressed);
                return true;
            end
        end
    elseif (self:GetMacroState() ~= 0) and (pressed == true) then
        for i = 1,8 do
            local str = string.format('Macro%d', i);
            if (button == controls[str]) then
                if (self.BindMenuState.Active == true) then
                    self:ResetTapChains();
                    gBindingGUI:Show(self:GetMacroState(), i);
                    return true;
                else
                    self.HeldButtons[button] = true;
                    gSingleDisplay:Activate(self:GetMacroState(), i);
                    return true;
                end
            end
        end

    end
end

return controller;