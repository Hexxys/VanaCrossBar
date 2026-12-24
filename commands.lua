ashita.events.register('command', 'command_cb', function (e)
    local args = e.command:args();
    local alias=(args[1] or ''):lower()
    if alias~='/tc' and alias~='/vcb' and alias~='/vanacrossbar' then
        return;
    end
    e.blocked = true;

    local cmd=(args[2] or ''):lower()
    if cmd=='home' or cmd=='pin' or cmd=='unpin' or cmd=='auto' or cmd=='why' then
        gBindings:Control(cmd,args[3])
        return
    end
    if cmd=='copy' and alias~='/tc' then gConfigGUI:Show('Copy settings'); return end
    if cmd=='profiles' then gConfigGUI:Show('Import / Export'); return end
    if cmd=='palettes' then gConfigGUI:Show('Palettes'); return end
    if cmd=='palette' and alias=='/tc' and (args[3] or ''):lower()=='change' then
        local _,_,job=gBindings:Current()
        if job.Switching.On and job.Switching.IgnoreLegacy then return end
    end
    if (#args == 1) then
        gConfigGUI:Show();
        return;
    end

    if (#args > 1) and (string.lower(args[2]) == 'bindmode') then        
        if (gBindingGUI:GetActive()) then
            gBindingGUI:Close();
            gController.BindMenuState.Active = false;
        elseif (not gController.BindMenuState.Active) then
            if (gSingleDisplay) then
                gController.BindMenuState.Active = true;
            else
                Error('Cannot open bind menu without a valid single display.  Please enter "/tc" to open the menu and select a valid layout.')
            end            
        else
            gController.BindMenuState.Active = false;
        end
    end

    if (#args > 1) and (string.lower(args[2]) == 'palette') then
        gBindings:HandleCommand(args);
        return;
    end
    
    if (#args > 1) and (string.lower(args[2]) == 'hide') then
        gToggleHide = not gToggleHide;
        Message(string.format("Display is now $H%s$R.", gToggleHide and "hidden" or "visible"));
        return;
    end
end);