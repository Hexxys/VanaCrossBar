local imgui = require('imgui')
local Combos = require('combos');
local header = {0.42,0.93,0.82,1}
local state
local palettes=require('palettegui')
local sections={'Palettes','Switching','Test','Layouts','Components','Behavior','Controller','Binding','Copy settings','Import / Export','About'}
local function profileSection()
    return state.Section=='Copy settings' or state.Section=='Import / Export'
end
local function sidebar(height)
    imgui.PushStyleVar(ImGuiStyleVar_ItemSpacing,{10,8})
    imgui.BeginChild('navigation',{158,height},ImGuiChildFlags_Borders)
    for i,name in ipairs(sections) do
        if i==1 or i==4 or i==7 or i==9 or i==11 then
            if i~=1 then imgui.Separator() end
            imgui.TextColored(header,({[1]='PALETTES',[4]='CROSSBAR',[7]='INPUT',[9]='PROFILES',[11]='PROJECT'})[i])
        end
        local label=name=='Binding' and 'Button map' or name=='Palettes' and 'My palettes' or name
        if imgui.Selectable(label,state.Section==name) and name~=state.Section then
            if state.DragTarget then state.DragTarget.AllowDrag=false; state.DragTarget=nil end
            if profileSection() then require('profilegui').reset() end
            state.Section=name
        end
    end
    if palettes.busy() then imgui.Separator(); imgui.TextWrapped('Unsaved palette edits') end
    imgui.EndChild()
    imgui.PopStyleVar()
    imgui.SameLine(0,14)
end

local scaling = require('scaling');
state = {
    IsOpen = { false }
};
local ltrtmodes = T{
    'FullDouble',
    'HalfDouble',
    'Single'
}
local validControls = T{
    { Name='Macro1', Description='Triggers the top macro of the left grouping.' },
    { Name='Macro2', Description='Triggers the right macro of the left grouping.' },
    { Name='Macro3', Description='Triggers the bottom macro of the left grouping.' },
    { Name='Macro4', Description='Triggers the left macro of the left grouping.' },
    { Name='Macro5', Description='Triggers the top macro of the right grouping.' },
    { Name='Macro6', Description='Triggers the right macro of the right grouping.' },
    { Name='Macro7', Description='Triggers the bottom macro of the right grouping.' },
    { Name='Macro8', Description='Triggers the left macro of the right grouping.' },
    { Name='ComboLeft', Description='Used to activate macro combinations.' },
    { Name='ComboRight', Description='Used to activate macro combinations.' },
    { Name='PreviousPalette', Description='Swaps to previous palette if pressed with ComboLeft held down and ComboRight released.' },
    { Name='NextPalette', Description='Swaps to next palette if pressed with ComboRight held down and ComboLeft released.' },
    { Name='BindingUp', Description='Changes to previous field in binding menu.' },
    { Name='BindingDown', Description='Changes to next field in binding menu.' },
    { Name='BindingNext', Description='Changes value forward in binding menu.' },
    { Name='BindingPrevious', Description='Changes value backwards in binding menu.' },
    { Name='BindingConfirm', Description='Confirms current settings in binding menu.' },
    { Name='BindingCancel', Description='Cancels current settings in binding menu and returns to macro select screen.' },
    { Name='BindingTab', Description='Changes tab in binding menu.' },
};

local function GetDefaultPosition(layout)
    if ((scaling.window.w == -1) or (scaling.window.h == -1) or (scaling.menu.w == -1) or (scaling.menu.h == -1)) then
        return { 0, 0 };
    else
        --Centered horizontally, vertically just above chat log.
        return {
            (scaling.window.w - layout.Panel.Width) / 2,
            scaling.window.h - (scaling.scale_height(136) + layout.Panel.Height)
        };
    end
end

local function GetLayouts()
    local layouts = T{};
    local layoutPaths = T{
        string.format('%sconfig/addons/%s/resources/layouts/', AshitaCore:GetInstallPath(), addon.name),
        string.format('%saddons/%s/resources/layouts/', AshitaCore:GetInstallPath(), addon.name),
    };

    for _,path in ipairs(layoutPaths) do
        if not (ashita.fs.exists(path)) then
            ashita.fs.create_directory(path);
        end
        local contents = ashita.fs.get_directory(path, '.*\\.lua');
        for _,file in pairs(contents) do
            file = string.sub(file, 1, -5);
            if not layouts:contains(file) then
                layouts:append(file);
            end
        end
    end

    state.Layouts = layouts;
    state.SingleLayout = 1;
    state.SingleScale = { gSettings.SingleScale };
    state.DoubleLayout = 1;
    state.DoubleScale = { gSettings.DoubleScale };
    for index,layout in ipairs(state.Layouts) do
        if (gSettings.SingleLayout == layout) then
            state.SingleLayout = index;
        end
        if (gSettings.DoubleLayout == layout) then
            state.DoubleLayout = index;
        end
    end
end

local function GetControllers()
    local controllers = T{};
    local controllerPaths = T{
        string.format('%sconfig/addons/%s/resources/controllers/', AshitaCore:GetInstallPath(), addon.name),
        string.format('%saddons/%s/resources/controllers/', AshitaCore:GetInstallPath(), addon.name),
    };

    for _,path in ipairs(controllerPaths) do
        if not (ashita.fs.exists(path)) then
            ashita.fs.create_directory(path);
        end
        local contents = ashita.fs.get_directory(path, '.*\\.lua');
        for _,file in pairs(contents) do
            file = string.sub(file, 1, -5);
            if not controllers:contains(file) then
                controllers:append(file);
            end
        end
    end

    state.Controllers = controllers;
    state.SelectedController = 1;
    for index,controller in ipairs(state.Controllers) do
        if (gSettings.Controller == controller) then
            state.SelectedController = index;
        end
    end
end

local function CheckBox(text, member)
    if (imgui.Checkbox(string.format('%s##Config_%s', text, text), { gSettings[member] })) then
        gSettings[member] = not gSettings[member];
        settings.save();
    end
end

local function offsetRow(label, group)
    local xKey, yKey = group .. 'OffsetX', group .. 'OffsetY'
    local x, y = { gSettings[xKey] or 0 }, { gSettings[yKey] or 0 }
    imgui.AlignTextToFramePadding()
    imgui.TextUnformatted(label)
    imgui.SameLine(imgui.CalcTextSize('Face buttons') + 24)
    imgui.TextUnformatted('X')
    imgui.SameLine()
    imgui.SetNextItemWidth(106)
    local changedX = imgui.InputInt('##' .. xKey, x, 1, 5)
    imgui.SameLine()
    imgui.TextUnformatted('Y')
    imgui.SameLine()
    imgui.SetNextItemWidth(106)
    local changedY = imgui.InputInt('##' .. yKey, y, 1, 5)
    imgui.SameLine()
    local reset = imgui.Button('Reset##' .. group .. 'Offsets')
    if reset or changedX or changedY then
        gSettings[xKey] = reset and 0 or x[1]
        gSettings[yKey] = reset and 0 or y[1]
        settings.save()
    end
end

local function ControllerBindingCombo(member, helpText)
    imgui.TextColored(header, member);
    local controls = gSettings.Controls[gSettings.Controller];
    if (imgui.BeginCombo('##VanaCrossBarControlsSelect' .. member, controls[member], ImGuiComboFlags_None)) then
        for _,control in ipairs(gController.Layout.ButtonMap) do
            if (imgui.Selectable(control, control == controls[member])) then
                controls[member] = control;
            end
        end
        imgui.EndCombo();
    end
    imgui.ShowHelp(helpText);
end

local exposed = {};

function exposed:Render()
    if (state.IsOpen[1]) then
        -- Give the two diamonds room while keeping the footer on smaller displays.
        local width=math.max(540,math.min(676,scaling.window.w-222))
        local height=math.max(368,math.min(700,scaling.window.h-82))
        imgui.PushStyleVar(ImGuiStyleVar_WindowPadding,{14,12})
        if (imgui.Begin(string.format('%s v%s Configuration', addon.name, addon.version), state.IsOpen, ImGuiWindowFlags_AlwaysAutoResize)) then
            imgui.PushStyleColor(ImGuiCol_FrameBg,{0.14,0.21,0.27,1})
            imgui.PushStyleColor(ImGuiCol_Header,{0.12,0.36,0.36,1})
            imgui.PushStyleColor(ImGuiCol_CheckMark,header)
            sidebar(height)
            imgui.BeginChild('view'..state.Section,{width,height},0)
            if state.Section=='Palettes' or state.Section=='Switching' or state.Section=='Test' then
                imgui.PushStyleVar(ImGuiStyleVar_ItemSpacing,{10,7})
                imgui.PushStyleVar(ImGuiStyleVar_FramePadding,{8,5})
                imgui.PushStyleVar(ImGuiStyleVar_FrameRounding,4)
                palettes.render(state.Section)
                imgui.PopStyleVar(3)
            elseif profileSection() then
                require('profilegui').render(palettes.busy(),function()
                    GetControllers()
                    GetLayouts()
                end,state.Section=='Copy settings')
            elseif state.Section=='About' then
                imgui.TextColored(header,'VanaCrossBar  '..addon.version)
                imgui.Text('Thorny + Hexxys')
                imgui.Separator()
                imgui.TextWrapped('Based on tCrossBar by Thorny. The original controller, macro and rendering systems are his work. Independently maintained and extended by Hexxys.')
                imgui.Text('Original: github.com/ThornyFFXI/tCrossBar')
                imgui.Text('Project: github.com/Hexxys/VanaCrossBar')
                imgui.Text('gdifonts by ThornyFFXI')
                imgui.TextWrapped('MIT License | Copyright (c) 2023 ThornyFFXI. See LICENSE and individual source notices.')
                imgui.Separator()
                imgui.TextWrapped('Open /vcb palettes to set up automatic switching. Use /vcb why to explain the active palette, /vcb pin to keep it and /vcb home to resume. The /tc alias still works.')
            else
                if state.Section=='Layouts' then
                    imgui.TextColored(header, 'Single Layout');
                    if (imgui.BeginCombo('##VanaCrossBarSingleLayoutSelectConfig', state.Layouts[state.SingleLayout], ImGuiComboFlags_None)) then
                        for index,layout in ipairs(state.Layouts) do
                            if (imgui.Selectable(layout, index == state.SingleLayout)) then
                                state.SingleLayout = index;
                            end
                        end
                        imgui.EndCombo();
                    end
                    imgui.SliderFloat('##SingleScale', state.SingleScale, 0.5, 3, '%.2f', ImGuiSliderFlags_AlwaysClamp);
                    if (gSingleDisplay.Valid) then
                        local button = string.format('%s##MoveToggleSingle', (state.DragTarget == gSingleDisplay) and 'End Drag' or 'Allow Drag');
                        if (imgui.Button(button)) then
                            if (state.DragTarget == gSingleDisplay) then
                                state.DragTarget.AllowDrag = false;
                                state.DragTarget = nil;
                            else
                                if (state.DragTarget ~= nil) then
                                    state.DragTarget.AllowDrag = false;
                                end
                                state.DragTarget = gSingleDisplay;
                                state.DragTarget.AllowDrag = true;
                            end
                        end
                        imgui.ShowHelp('Allows you to drag the single display.', true);
                        imgui.SameLine();
                        if (imgui.Button('Reset##ResetSingle')) then
                            gSettings.SinglePosition = GetDefaultPosition(gSingleDisplay.Layout);
                            gSingleDisplay:UpdatePosition();
                            settings.save();
                        end
                        imgui.ShowHelp('Resets single display to default position.', true);
                        imgui.SameLine();
                    end
                    if (imgui.Button('Apply##ApplySingle')) then
                        local layout = state.Layouts[state.SingleLayout];
                        if (layout == nil) then
                            Error('You must select a valid layout to apply it.');
                        else
                            gSettings.SingleLayout = layout;
                            gSettings.SingleScale = state.SingleScale[1];
                            gInitializer:ApplyLayout();
                            gSettings.SinglePosition = GetDefaultPosition(gSingleDisplay.Layout);
                            gSingleDisplay:UpdatePosition();
                            gBindings:Update();
                            settings.save();
                        end
                    end
                    imgui.ShowHelp('Applies the selected layout to your single display.', true);

                    imgui.TextColored(header, 'Double Layout');
                    if (imgui.BeginCombo('##VanaCrossBarDoubleLayoutSelectConfig', state.Layouts[state.DoubleLayout], ImGuiComboFlags_None)) then
                        for index,layout in ipairs(state.Layouts) do
                            if (imgui.Selectable(layout, index == state.DoubleLayout)) then
                                state.DoubleLayout = index;
                            end
                        end
                        imgui.EndCombo();
                    end
                    imgui.SliderFloat('##DoubleScale', state.DoubleScale, 0.5, 3, '%.2f', ImGuiSliderFlags_AlwaysClamp);
                    if (gDoubleDisplay.Valid) then
                        local button = string.format('%s##MoveToggleDouble', (state.DragTarget == gDoubleDisplay) and 'End Drag' or 'Allow Drag');
                        if (imgui.Button(button)) then
                            if (state.DragTarget == gDoubleDisplay) then
                                state.DragTarget.AllowDrag = false;
                                state.DragTarget = nil;
                            else
                                if (state.DragTarget ~= nil) then
                                    state.DragTarget.AllowDrag = false;
                                end
                                state.DragTarget = gDoubleDisplay;
                                state.DragTarget.AllowDrag = true;
                            end
                        end
                        imgui.ShowHelp('Allows you to drag the double display.', true);
                        imgui.SameLine();
                        if (imgui.Button('Reset##ResetDouble')) then
                            gSettings.DoublePosition = GetDefaultPosition(gDoubleDisplay.Layout);
                            gDoubleDisplay:UpdatePosition();
                            settings.save();
                        end
                        imgui.ShowHelp('Resets double display to default position.', true);
                        imgui.SameLine();
                    end
                    if (imgui.Button('Apply##ApplyDouble')) then
                        local layout = state.Layouts[state.DoubleLayout];
                        if (layout == nil) then
                            Error('You must select a valid layout to apply it.');
                        else
                            gSettings.DoubleLayout = layout;
                            gSettings.DoubleScale = state.DoubleScale[1];
                            gInitializer:ApplyLayout();
                            gSettings.DoublePosition = GetDefaultPosition(gDoubleDisplay.Layout);
                            gDoubleDisplay:UpdatePosition();
                            gBindings:Update();
                            settings.save();
                        end
                    end
                    imgui.ShowHelp('Applies the selected layout to your double display.', true);
                    imgui.Spacing()
                    imgui.Separator()
                    imgui.TextColored(header, 'Offsets')
                    imgui.TextWrapped('Move the center graphics on both Classic layouts. Positive X moves right and positive Y moves down, in pixels.')
                    offsetRow('D-pad', 'Dpad')
                    offsetRow('Face buttons', 'Buttons')
                    imgui.Spacing()
                    imgui.Separator()
                    imgui.TextColored(header, 'Layout Files');
                    if (imgui.Button('Refresh')) then
                        GetLayouts();
                    end
                    imgui.ShowHelp('Reloads available layouts from disk.', true);
                end

                if state.Section=='Components' then
                    imgui.BeginGroup();
                    CheckBox('Empty', 'ShowEmpty');
                    imgui.ShowHelp('Display empty macro elements.');
                    CheckBox('Frame', 'ShowFrame');
                    imgui.ShowHelp('Display frame for macro elements.');
                    CheckBox('Cost', 'ShowCost');
                    imgui.ShowHelp('Display action cost indicators.');
                    CheckBox('Trigger', 'ShowTrigger');
                    imgui.ShowHelp('Shows an overlay when you activate an action.');
                    CheckBox('Controller feedback', 'ShowControllerFeedback');
                    imgui.ShowHelp('Light up held D-pad and face buttons on the Classic crossbar. Turn off to restore the original graphics.');
                    CheckBox('Ready Pulse', 'ShowReadyPulse');
                    imgui.ShowHelp('Master toggle for the ready-pulse effect. Each macro must also have Ready Pulse enabled in its bindings to actually pulse.');
                    CheckBox('SC Icon', 'ShowSkillchainIcon');
                    imgui.ShowHelp('Overrides weaponskill icons when a skillchain would be formed.');
                    CheckBox('SC Animation', 'ShowSkillchainAnimation');
                    imgui.ShowHelp('Animates a border around weaponskill icons when a skillchain would be formed.');
                    imgui.EndGroup();
                    imgui.SameLine();
                    imgui.BeginGroup();
                    CheckBox('Cross', 'ShowCross');
                    imgui.ShowHelp('Displays a X over actions you don\'t currently know.');
                    CheckBox('Fade', 'ShowFade');
                    imgui.ShowHelp('Fades the icon for actions where cooldown is not 0 or cost is not met.');
                    CheckBox('Recast', 'ShowRecast');
                    imgui.ShowHelp('Shows action recast timers.');
                    CheckBox('Hotkey', 'ShowHotkey');
                    imgui.ShowHelp('Shows hotkey labels.');
                    CheckBox('Name', 'ShowName');
                    imgui.ShowHelp('Shows action names.');
                    CheckBox('Palette(Single)', 'ShowSinglePalette');
                    imgui.ShowHelp('Shows selected palette on single display.');
                    CheckBox('Palette(Double)', 'ShowPalette');
                    imgui.ShowHelp('Shows selected palette on double display.');
                    CheckBox('Layer Indicator', 'ShowLayerIndicator');
                    imgui.ShowHelp('Shows the active trigger layer (e.g. LT2, LT3) on single display when on tap layer 2+ or in bind mode.');
                    imgui.EndGroup();
                end

                if state.Section=='Behavior' then
                    imgui.TextColored(header, 'Macro Elements');
                    CheckBox('Clickable', 'ClickToActivate');
                    imgui.ShowHelp('Makes macros activate when their icon is left clicked.');
                    imgui.TextColored(header, 'Trigger Duration');
                    local buff = { gSettings.TriggerDuration };
                    if imgui.SliderFloat('##TriggerDurationSlider', buff, 0.01, 1.5, '%.2f', ImGuiSliderFlags_AlwaysClamp) then
                        gSettings.TriggerDuration = buff[1];
                        settings.save();
                    end
                    imgui.ShowHelp('Determines how long the activation flash occurs for when ShowTrigger is enabled.')
                    imgui.TextColored(header, 'Hide UI');
                    CheckBox('While Zoning', 'HideWhileZoning');
                    imgui.ShowHelp('Hides UI while you are zoning or on title screen.');
                    CheckBox('During Cutscenes', 'HideWhileCutscene');
                    imgui.ShowHelp('Hides UI while the game event system is active.');
                    CheckBox('While Map Open', 'HideWhileMap');
                    imgui.ShowHelp('Hides UI while the map is the topmost menu.');
                    CheckBox('While Chat Expanded', 'HideWhileChat');
                    imgui.ShowHelp('Hides UI while the chat window is expanded.');
                    imgui.TextColored(header, 'Combo Behavior');
                    CheckBox('Combo Priority', 'EnablePriority');
                    imgui.ShowHelp('When enabled, pressing L2 then R2 will be a separate set from pressing R2 then L2.  When disabled, order won\'t matter.');
                    imgui.TextColored(header, 'Max Tap Layers');
                    local maxTapBuff = { Combos.GetMaxTapLayers() };
                    if imgui.InputInt('##MaxTapLayers', maxTapBuff, 1, 1) then
                        local clamped = Combos.ClampTapLayers(maxTapBuff[1]);
                        if (clamped ~= gSettings.MaxTapLayers) then
                            gSettings.MaxTapLayers = clamped;
                            gSettings.EnableDoubleTap = (clamped >= 2);
                            settings.save();
                        end
                    end
                    imgui.ShowHelp('Maximum trigger tap layers per side (1 = single hold only / multi-tap disabled, 2 = double tap LT2/RT2, 3 = triple tap LT3/RT3, etc.). Extra taps clamp to this limit.');
                    imgui.TextColored(header, 'Max Combo Layers');
                    local comboLayers = { Combos.GetMaxComboLayers() };
                    if imgui.InputInt('##MaxComboLayers', comboLayers, 1, 1) then
                        gSettings.MaxComboLayers = Combos.ClampTapLayers(comboLayers[1]);
                        settings.save();
                    end
                    imgui.ShowHelp('Tap both triggers, release both, then hold both within the Multi-Tap Timer. Set 1 to disable. Combo Priority separates left-first and right-first layers.');
                    CheckBox('Always Show Double', 'ShowDoubleDisplay');
                    imgui.ShowHelp('When enabled, your L2 and R2 macros will be shown together while no combo keys are pressed.');
                    imgui.TextColored(header, 'Binding Menu');
                    CheckBox('Default To <st>', 'DefaultSelectTarget');
                    imgui.ShowHelp('When enabled, new bindings that can target anything besides yourself will default to <st>.');
                    imgui.TextColored(header, 'LT-RT Display');
                    imgui.ShowHelp('Determines what should be displayed when using the single LT or single RT macro.');
                    if (imgui.BeginCombo('##VanaCrossBarLTRTMode', gSettings.LTRTMode, ImGuiComboFlags_None)) then
                        for _,text in ipairs(ltrtmodes) do
                            if (imgui.Selectable(text, gSettings.LTRTMode == text)) then
                                gSettings.LTRTMode = text;
                                settings.save();
                            end
                        end
                        imgui.EndCombo();
                    end

                end

                if state.Section=='Controller' then
                    imgui.TextColored(header, 'Device Mapping');
                    if (imgui.BeginCombo('##VanaCrossBarControllerSelectConfig', state.Controllers[state.SelectedController], ImGuiComboFlags_None)) then
                        for index,controller in ipairs(state.Controllers) do
                            if (imgui.Selectable(controller, index == state.SelectedController)) then
                                state.SelectedController = index;
                            end
                        end
                        imgui.EndCombo();
                    end
                    if (imgui.Button('Refresh')) then
                        GetControllers();
                    end
                    imgui.ShowHelp('Reloads available device mappings from disk.', true);
                    imgui.SameLine();
                    if (imgui.Button('Apply')) then
                        local controller = state.Controllers[state.SelectedController];
                        if (controller == nil) then
                            print(chat.header(addon.name) .. chat.error('You must select a valid controller to apply it.'));
                        else
                            gSettings.Controller = controller;
                            gController:SetLayout(controller);
                            settings.save();
                        end
                    end
                    imgui.ShowHelp('Loads the selected device mapping.', true);
                    if (gSettings.Controller or ''):lower()=='xbox' then
                        CheckBox('Use Steam button artwork', 'SteamButtonArt')
                        imgui.ShowHelp('For Steam Input with the Xbox mapping. Changes only the graphics in Visual view.')
                    end
                    CheckBox('Inventory Passthrough', 'AllowInventoryPassthrough');
                    imgui.ShowHelp('When enabled, L2/R2/ZL/ZR will be passed to the game when inventory is the topmost menu.');
                    imgui.TextColored(header, 'Bind Menu Timer');
                    local buff = { gSettings.BindMenuTimer };
                    if imgui.SliderFloat('##BindMenuDurationSlider', buff, 0.1, 1.5, '%.2f', ImGuiSliderFlags_AlwaysClamp) then
                        gSettings.BindMenuTimer = buff[1];
                        settings.save();
                    end
                    imgui.ShowHelp('Determines how long the activation combo must be pressed to open or close binding menu.')
                    imgui.TextColored(header, 'Multi-Tap Timer');
                    local buff = { gSettings.TapTimer };
                    if imgui.SliderFloat('##TapTimerSlider', buff, 0.1, 1.5, '%.2f', ImGuiSliderFlags_AlwaysClamp) then
                        gSettings.TapTimer = buff[1];
                        settings.save();
                    end
                    imgui.ShowHelp('Maximum time between consecutive L2 or R2 taps to advance to the next tap layer (when Max Tap Layers > 1).')
                end
                if state.Section=='Binding' then
                    imgui.BeginChild('##VanaCrossBarControllerBindingChild', { 258, 350 });
                    for _,control in ipairs(validControls) do
                        ControllerBindingCombo(control.Name, control.Description);
                    end
                    imgui.EndChild();
                end

            end
            imgui.EndChild()
            imgui.PopStyleColor(3)
        end
        imgui.End()
        imgui.PopStyleVar()
    end

    if state.IsOpen[1] then
        self.ForceDisplay = state.DragTarget;
    else
        self.ForceDisplay = nil;
        if (state.DragTarget ~= nil) then
            state.DragTarget.AllowDrag = false;
            state.DragTarget = nil;
        end
    end
end

function exposed:Editing()
    return state.IsOpen[1] and (state.Section=='Palettes' or state.Section=='Switching')
end

function exposed:Show(section)
    if profileSection() then require('profilegui').reset() end
    GetControllers();
    GetLayouts();
    state.Section=section or state.Section or 'Layouts'
    if state.DragTarget then state.DragTarget.AllowDrag=false end
    state.IsOpen = { true };
    state.DragTarget = nil;
end

return exposed;