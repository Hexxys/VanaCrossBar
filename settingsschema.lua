-- Shared by normal login and the read-only preview of a saved character.
local Combos = require('combos')
return function(values,defaultSettings)
    -- The multi-tap fork still uses the upstream 2.21 settings schema.
    local version = 2.21;
    local changed = false;
    if (values.Version ~= version) then
        if (values.SwapToSingleDisplay ~= nil) then
            if (values.SwapToSingleDisplay == true) then
                values.LTRTMode = 'Single';
            else
                values.LTRTMode = 'FullDouble';
            end
            values.SwapToSingleDisplay = nil;
        end

        if (type(values.Version) ~= 'number') or (values.Version < 2.0) then
            for key,val in pairs(values) do
                local newVal = defaultSettings[key];
                if newVal then
                    values[key] = newVal;
                else
                    values[key] = nil;
                end
            end
            Message('Settings from a prior incompatible version detected.  Updating settings.')
        end
        values.Version = version;
        changed = true;
    end

    if (values.MaxTapLayers == nil) then
        if (values.EnableDoubleTap == false) then
            values.MaxTapLayers = 1;
        elseif (values.EnableTripleTap == true) then
            values.MaxTapLayers = 3;
        else
            values.MaxTapLayers = 2;
        end
        changed = true;
    else
        local clamped = Combos.ClampTapLayers(values.MaxTapLayers);
        if (clamped ~= values.MaxTapLayers) then
            values.MaxTapLayers = clamped;
            changed = true;
        end
    end

    local doubleTapEnabled = (values.MaxTapLayers >= 2);
    if (values.EnableDoubleTap ~= doubleTapEnabled) then
        values.EnableDoubleTap = doubleTapEnabled;
        changed = true;
    end

    return changed
end
