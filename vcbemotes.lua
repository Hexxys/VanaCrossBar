-- These are client slash commands, not ability IDs. Save the command key
-- separately so sorting the picker or editing a macro cannot change its selection.
local M = { entries = {}, labels = {}, index = {} }
local function add(name, command, label, motion, hint)
    local i = #M.entries + 1
    M.entries[i] = {
        command = command, label = label or name, motion = motion, hint = hint,
        search = (name .. ' ' .. command):lower(),
    }
    M.labels[i], M.index[command] = name, i
end

-- Aliases are selectable in their own right. Only offer motion for gestures
-- with an animation and standard motion syntax.
local textOnly = {Dance=true, Doze=true, Grin=true, Muted=true, Slap=true, Smile=true, Stare=true}
local special = {
    Aim = 'Requires suitable ranged equipment and server support.',
    Bell = 'Requires an equipped bell. You can edit the bell argument in Macro.',
    Jump = 'Availability depends on your server.',
    Sit = 'Toggles sitting on the ground.',
}
for _, name in ipairs({
    'Aim', 'Amazed', 'Angry', 'Bell', 'Blush', 'Bow', 'Cheer', 'Clap', 'Comfort', 'Cry',
    'Dance', 'Dance 1', 'Dance 2', 'Dance 3', 'Dance 4', 'Disgusted', 'Doubt', 'Doze',
    'Farewell', 'Fume', 'Goodbye', 'Grin', 'Huh', 'Hurray', 'Joy', 'Jump', 'Kneel',
    'Laugh', 'Muted', 'No', 'Nod', 'Panic', 'Point', 'Poke', 'Praise', 'Psych', 'Salute',
    'Shocked', 'Sigh', 'Sit', 'Slap', 'Smile', 'Stagger', 'Stare', 'Sulk', 'Surprised',
    'Think', 'Toss', 'Upset', 'Wave', 'Welcome', 'Yes',
}) do
    add(name, '/' .. name:lower():gsub(' ', ''), nil, not (textOnly[name] or special[name]), special[name])
end

local jobs = {
    WAR='Warrior', MNK='Monk', WHM='White Mage', BLM='Black Mage', RDM='Red Mage',
    THF='Thief', PLD='Paladin', DRK='Dark Knight', BST='Beastmaster', BRD='Bard',
    RNG='Ranger', SAM='Samurai', NIN='Ninja', DRG='Dragoon', SMN='Summoner',
    BLU='Blue Mage', COR='Corsair', PUP='Puppetmaster', DNC='Dancer', SCH='Scholar',
    GEO='Geomancer', RUN='Rune Fencer',
}
for _, job in ipairs(require('palettes').jobs) do
    add('Job - ' .. job .. ' (' .. jobs[job] .. ')', '/jobemote ' .. job, job .. ' Emote', false,
        'Requires job emote support on your server and the corresponding unlock.')
end

for i, name in ipairs({
    'Wooden Stool', 'Imperial Chair', 'Decorative Chair', 'Ornate Stool', 'Refined Chair',
    'Portable Container', 'Chocobo Chair', 'Ephramadian Throne', 'Shadow Throne',
    'Leaf Bench', 'Astral Cube', 'Chocobo Chair II', 'Adenium Bench',
}) do
    local suffix = i == 1 and '' or ' ' .. (i - 1)
    add('Chair' .. suffix .. ' - ' .. name, '/sitchair' .. suffix, name, false,
        'Requires server support. Numbered chairs also require the corresponding key item.')
end
add('Custom text', '/emote', 'Emote', false)

return M
