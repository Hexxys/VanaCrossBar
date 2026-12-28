# VanaCrossBar

A controller crossbar for Ashita v4 with adaptive action priorities, multi-tap trigger layers and palettes that follow your job, pet, level and party.

[Download the latest release](https://github.com/Hexxys/VanaCrossBar/releases/latest) | [Summoner setup](#quick-start-for-summoner) | [Switching rules](#starting-palette-and-automatic-switching)

**Thorny + Hexxys**

VanaCrossBar is an independently maintained continuation of [tCrossBar](https://github.com/ThornyFFXI/tCrossBar), created by **ThornyFFXI**. Thorny developed the original controller interface, macro system and rendering engine. **Hexxys** maintains VanaCrossBar and its extensions. The [previous Hexxys fork](https://github.com/Hexxys/tCrossBar) remains available at v2.23.0.

## What's new in 3.6.0 (in development)

**Outfit** connects to the optional VanaWardrobe addon through its local v1 interface. Load both addons and save an outfit in VanaWardrobe. In a binding, choose **Action Type > Outfit**, then choose the saved look. **Clear style** and **Restore previous look** are available from the same picker. Use **Refresh outfits** after editing your library.

The binding tracks a stable outfit ID. Renaming the outfit preserves the binding and your chosen button label. A deleted or missing look produces a message. If VanaWardrobe is unavailable or incompatible, no command is substituted. Outfit actions apply appearance only. In adaptive lists they match any job, so place them last as a general fallback.

Transfer the outfit library separately from the VanaCrossBar profile. Use VanaCrossBar 3.6.0 or newer on both characters for profiles containing Outfit actions.

## What's new in 3.5.0

- **Bind Summoner commands and Blood Pacts.** Open **Pet command > Summoner** for Assault, Retreat, Release and separate Rage and Ward lists. Browse by avatar, pick **Available now** for your current avatar and ability list, or use **All avatars** to plan ahead.
- **Start with the right pet.** New Pet command bindings use the job being edited. If the enabled rules for a palette identify one avatar or Beastmaster family, **Browse** starts there. You can change either dropdown. Reopening a saved binding keeps its original action and macro.

- **Switch palettes by familiar or family.** In **Switching > Add from preset**, choose **Match active familiar** for individual pets or **Match familiar family** to share a palette. The presets cover the 27 Call Beast familiars in 14 groups. Hover over a family's help marker to see its members. Map only the rows you need, choose **Add to list**, then **Save job**.
- **Bind Beastmaster commands.** Choose **Pet command > Beastmaster** for Fight, Heel, Stay, Leave, Sic and individual [Ready moves](https://ffxi.gamerescape.com/wiki/Ready). **Available now** uses the character's ability list. Choose a family to plan ahead or **All families** to include client moves outside the jug catalog. Search by name or Ashita ability ID. Family lists can include moves specific to other pets or game versions.
- **See when each move is usable.** **Cost** shows charges held / needed. At 1/2, **Fade** dims the icon and **Recast** counts down until the second charge. A one-charge move can already light up. Sic uses a regular cooldown. These indicators also work on existing Ability bindings. A custom item cost overrides the charge text.

- **Choose pet food for Reward.** Open **Ability > Reward > Pet food**. **Use equipped food** keeps the ordinary editable macro and leaves Ammo alone. **Highest available** checks your current level, inventory and wardrobes each time you press the button. Choose a named biscuit to use only that tier. **Show all** includes tiers you do not own or cannot equip yet.
- **See what you will spend.** With **Highest available**, the default Reward label displays the chosen tier, such as **Beta**. Enter a different label to keep it fixed. **Cost** shows stock for that tier and **Recast** tracks Reward. The picker previews the choice even before you bind it.

- **Call a familiar by name.** In **My palettes** or Bind Mode, select **Ability** > **Call Beast**. Open **Familiar** and search by pet, jug name or item ID. The picker starts with jugs you have and can equip. Check **Show all** to plan ahead across the 27 listed familiars.
- **One press equips and calls.** For example, choosing **Lullaby Melodia** equips Singing Herbal Broth in Ammo, checks the slot, then uses Call Beast. If that jug is already equipped, the call goes straight through. The HUD label defaults to **Melodia** and can be edited. Enable **Cost** to see remaining jugs and **Recast** for the shared ability timer.
- **Keep your existing macro.** The default **Use equipped jug** leaves your manual Call Beast binding unchanged. Selecting a named familiar replaces the macro with a preview and sets the cost automatically. Switch back before saving to recover your manual draft. Use v3.5.0 or newer when transferring named familiar bindings.

For **Highest available** and specific biscuits, VanaCrossBar checks for a live pet and equips the chosen food only if needed. It confirms the exact item before using Reward. If your pet changes or the swap fails, the action stops. Your next press checks stock and level sync again. The selection covers [Reward biscuits](https://ffxi.gamerescape.com/wiki/Reward) from Alpha through Theta, subject to your client's equipment requirements. Use v3.5.0 or newer to transfer these bindings.

A named call stops if the jug is missing, another pet is active, the ability is unavailable, or the swap cannot be confirmed within two seconds. It never dismisses your pet, retries the call or restores previous ammo. With **Adaptive binding**, you can explicitly list alternative familiars in priority order. The missing item and level rules apply before activation. A failed swap never triggers another row.

[Call Beast mechanics](https://ffxi.gamerescape.com/wiki/Call_Beast) and [familiar and jug pairings](https://ffxi.gamerescape.com/wiki/Category:Familiars) are general FFXI references. Availability varies by server. Check your server's addon rules before use.

## What's new in 3.4.0

- **Write your own macro.** Choose **Macro** for a blank editor. VanaCrossBar runs each line as written, including a literal `/attack`. Standard macro waits still work.
- **Pick a built-in command.** Choose **Command** to browse combat actions and palette shortcuts in one searchable list. The preview shows what will happen when you press the button. **Toggle attack** sends `/attack` for your selected target when idle and `/attack off` when engaged.
- **Bind emotes directly.** In **My palettes** or Bind Mode, choose **Action Type > Emote**. Search **Action** by name or slash command, such as `wave`, `/dance2` or `Corsair`. Select **Motion only** on supported gestures to skip the usual chat message.
- **Choose a variant or write your own.** The list includes aliases, all 22 job emotes, chair variants and **Custom text**. For custom text, finish the `/emote` line in **Macro**. You can edit the label, icon and macro like any other binding.
- The picker shows the full FFXI list. Server support, unlocks and equipment can limit what works in game. Adaptive bindings treat emotes as commands, so place an emote last if it should serve as a fallback. Use v3.4.0 or newer to import profiles containing emotes or Macro bindings.

## What's new in 3.3.0

- **Copy settings between characters.** Log into the destination character and open **Copy settings** with `/vcb copy`. Choose a saved character by name and ID, preview the changes, then confirm. No export file is needed.
- **Import / Export.** Open `/vcb profiles` to save a character's complete VanaCrossBar profile to a folder you choose. Preview the jobs, palettes and binding count before replacing another character's settings. VanaCrossBar keeps a recovery copy of the original folder.

## What's new in 3.2.0

- **Adjustable Classic HUD graphics.** Under **Layouts > Offsets**, move the D-pad and face buttons independently. Both start at their original positions.
- **Cut, copy and paste bindings.** Move or copy a full binding, including adaptive entries and their priority order, then paste it across buttons, trigger layers, palettes or jobs.
- **Quick unbinding.** Right-click a button in **My palettes** in Visual or List view. Choose **Remove from Palette**, **Remove from Job** or **Remove from Global** to clear the binding shown. The menu shows which scope owns it and what will appear in its place. Save to apply or choose **Discard** to undo pending edits.

## What's new in 3.1.0

- **Edit by controller button.** In **My palettes**, switch between Visual and List views. Both follow your button mapping. VanaCrossBar remembers your view per character. The **Test** tab uses the same views for read-only previews.
- **Move bindings between scopes.** Change **Scope** to move a binding between Palette, Job and Global. Choose **Keep original (copy)** to keep both entries. VanaCrossBar asks before replacing an occupied slot.
- **See your inputs on the Classic HUD.** Holding LT + Up lights the Up segment on the left D-pad. Face buttons and multi-tap layers work the same way, even on empty slots. Turn off **Components > Controller feedback** to restore the original graphics.
- **Recognize your controller.** DualSense, Xbox, Switch Pro and Stadia have distinct artwork. For Steam Input with an Xbox mapping, enable **Controller > Use Steam button artwork**.
- **More room in My palettes.** The editor adapts to your screen and gives controls more space. Use **Create** to confirm a new palette. The Classic HUD also has larger face buttons and a darker DualSense D-pad.

## What's new in 3.0.0

- **Context-aware palettes.** Switch automatically by avatar, subjob, level, engagement, party size or zone. Pin a palette to keep it active through changes.
- **One rule list per job.** Add custom rules or preview a preset. New rules go at the bottom. Drag a rule higher to give it priority.
- **Visual palette editing.** Duplicate or rename palettes, edit another job, inspect inherited bindings and preview the controller's Next / Previous order.
- **Simulation.** Test rule outcomes and inspect the resulting bindings without running macros or changing the active palette.
- **First-run import.** Bring over your tCrossBar settings, bindings and custom resources. Adaptive actions, multi-tap layers, Equip first and existing `/tc` shortcuts still work.

## Install or upgrade

1. Download the **VanaCrossBar-vX.Y.Z.zip** asset from [Releases](https://github.com/Hexxys/VanaCrossBar/releases/latest). The packaged ZIP includes gdifonts. GitHub's source archives omit its contents.
2. Exit the game, back up your addon settings and extract the ZIP into the Ashita root. You should see `addons/VanaCrossBar/VanaCrossBar.lua`.
3. Replace the tCrossBar startup command with `/addon load vanacrossbar`, or load VanaCrossBar manually. **Load only one crossbar.** Both respond to the same controller inputs and `/tc` commands. A warning about a legacy folder can appear even when tCrossBar is unloaded.
4. Open `/vcb` and check **Layouts**, **Controller**, **Button map** and **My palettes**. Automatic switching starts off. Enable it for each job under **Switching** when ready.

### Import and rollback

On first load, VanaCrossBar copies `config/addons/tCrossBar` to `config/addons/VanaCrossBar` only if the destination folder is absent. This includes all character folders, bindings and custom resources under that settings tree. Files customized directly inside the installed addon folder are outside the import.

To roll back, unload VanaCrossBar and restore your old startup command. The original tCrossBar settings stay intact. Later edits to the two configurations are independent.

## Copy settings on the same PC

Log into the **destination** character, then open **Copy settings** in `/vcb` or use `/vcb copy`. Select the source character by name and ID. The list shows saved VanaCrossBar profiles from this installation and excludes your current character. Check the source, destination and any jobs that will be cleared before choosing **Copy and replace all settings**.

This is a one-time copy of the last saved settings, button mappings, HUD layout, global bindings and every saved job, including palettes and switching rules. The source stays unchanged. The same backup and rollback steps described below apply. To move a profile to another PC, use **Import / Export**.

## Transfer a character profile

1. Log into the source character. Save any unfinished palette edits and open **Import / Export** with `/vcb profiles`.
2. Use **Drives** and **Up** to browse, or paste an existing local folder path and choose **Go**. **Export to this folder** writes a new timestamped `.vcb.json` file. The default folder is `config/addons/VanaCrossBar/exports`. Existing exports are never overwritten.
3. Log into the destination character. Open the same folder and select the file to preview it. Check the character name and ID, the included jobs and the jobs that will be cleared. Choose **Cancel** to leave everything unchanged.
4. **Replace all settings** replaces that character's VanaCrossBar settings, HUD positions, controller mappings, global bindings, job bindings, palettes and switching rules. A missing job starts fresh. Settings take effect immediately. Other characters, other addons and shared resources stay untouched.

Only import profiles you trust. The file contains macro text, including any private messages or commands you saved. Review it before sharing. Install matching custom layouts, controllers and icons separately. Use relative icon paths. The browser supports local drive paths and profiles up to 8 MiB.

Before replacing the profile, VanaCrossBar saves the original character folder under `config/addons/VanaCrossBar/backups`. If reloading fails, it attempts to restore that folder automatically. For a manual rollback, close the game, move the current character folder aside, then copy the backup back under its original `Name_ID` folder name. Use the JSON browser only for exported files.

## Quick start for Summoner

1. Open `/vcb palettes`. Select **SMN** in **Job to edit**. Review the imported pages under **My palettes**. To start on Base, select it and choose **Set as starting palette**.
2. Open **Switching**, click **+ Add from preset** and choose **Match active avatar**. Review the matches. Spaces, hyphens and underscores are ignored for pet names. You can map Fire Spirit to FireSpirit, skip a row or create missing palettes.
3. Choose **Skip mapped palettes in Next / Previous** if you want to skip other avatars on the controller. If a gear script already sends `/tc palette change`, either retire those lines or enable **Ignore /tc palette change during automatic switching**. This filter covers every command of that form on this job, including macros. Use `/vcb palette change` for deliberate changes. Gear swaps remain with the gear script.
4. Choose **Add to list**, then **Test**. Toggle **Simulate** and try Pet present with Garuda, another avatar, and no pet. Inspect the resulting bindings. Turn off Simulate to see live conditions again.
5. Return to **Switching**, review the rule order and **Save job**. Close the editor. Summon and release an avatar. Use `/vcb why` to inspect the live decision.

### Binding Blood Pacts

On a palette mapped to Garuda, choose an empty button and set **Action Type** to **Pet command**. Check that **Job** shows Summoner and **Browse** shows Garuda. Under **Action**, search by name or Ashita ability ID. Choose **Predator Claws** to attack your current target or **Hastega** to buff the group. Save the binding and then choose **Save job**.

VanaCrossBar generates an editable /pet macro from the action's target flags. Offensive Wards such as Sleepga target enemies. Party buffs use &lt;me&gt;. Single-target moves such as Healing Ruby use the current target. **Default To &lt;st&gt;** opens an NPC cursor for enemies and a player cursor for single-target support.

Enable **Cost** for MP, **Recast** for the shared Rage or Ward timer, **Fade** for insufficient MP or cooldown, and **Cross** for unavailable actions. The HUD checks the active avatar and the client's ability list. Browsing a specific avatar can show moves unavailable at your current level or on your server. Saved Ability macros still run as written.

## Working with palettes

**Current job** and **Active palette** tell you which bindings you are using in game. **Job to edit** controls which settings you see. Selecting a palette under **My palettes** lets you inspect or edit it. To switch your crossbar to that palette, choose **Use now**. This is available on your current job after you save or discard any edits.

- Choose **New palette**, enter a name and click **Create**. Use **Duplicate** to start with a copy of another palette. Renaming updates rule references. Check any hand-written commands that use the old name.
- **Include in Next / Previous** controls which palettes the controller cycles through. For example, if you uncheck Util and save, the controller skips it. You can still select Util directly or use it in a rule. With automatic switching on, the automatic choice always comes first, even when unchecked.
- Drag the handles or use **Up** and **Down** to change the order. Check the preview below the checkbox before saving.
- To delete the starting palette, choose another starting palette first. To delete a palette used by a rule, update that rule first.

### Edit controller buttons

Select a **Trigger layer**. **Visual** shows the D-pad and face buttons in two groups. **List** shows the same buttons with **Set by** and **Action** columns. VanaCrossBar remembers your choice per character. Both views follow your controller and button mapping. For example, the top face button is Triangle on a stock DualSense, Y on Xbox and X on Switch Pro.

Visual view uses the active DualSense, Xbox, Switch Pro or Stadia mapping to draw the buttons. If Steam Input presents your controller as Xbox, enable **Controller > Use Steam button artwork** for Steam-style buttons. This setting leaves your controls and bindings unchanged.

On the **Classic** HUD, **Components > Controller feedback** highlights the physical D-pad direction or face button while you hold a macro combination. For example, LT + Up lights only the left D-pad on the double crossbar. This indicates input even on an empty slot. The **Trigger** overlay still shows action activation separately. Disable controller feedback to restore the original static graphics. Compact has no center graphics.

**Layouts > Offsets** adjusts the Classic D-pad and face buttons in screen pixels. Positive X moves right and positive Y moves down. Changes save immediately and apply to both single and double layouts, including held-button highlights and static graphics. Each **Reset** restores that group's original alignment (0, 0). Action icons and their click targets stay in place.

Hover for the full action name, binding scope and saved key. An asterisk marks an adaptive binding in Visual view. Its tooltip lists the priority order. Click any button under **My palettes** to edit it. The **Test** tab is read-only.

Right-click a binding and choose **Copy**. Select a destination palette, trigger layer or **Job to edit**, then right-click a button and choose **Paste**. The menu shows the copied action and where it came from. Paste always writes to the destination palette. It preserves inherited Job and Global bindings. If a palette binding already exists, choose **Replace binding** to confirm.

To move a binding, choose **Cut from Palette**, **Cut from Job** or **Cut from Global**. Cut puts the full binding on the clipboard and removes it from the indicated scope in your draft. Cutting a shared binding affects every palette or job that inherits it. Within a job, paste and save both changes together, or choose **Discard** to undo the move. Across jobs, save the cut first, switch **Job to edit**, then paste and save the destination before changing characters or unloading the addon.

Each paste is an independent copy. You can paste repeatedly, including after saving or discarding a draft. Save or discard pending edits before switching jobs in the editor. The clipboard stays inside VanaCrossBar and clears when you change characters or unload the addon.

Right-click a button or list row to **Edit** or **Remove** a binding. Empty slots offer **Bind**. Removing a palette override can reveal a job or global binding. Removing a shared binding affects every palette or job that inherits it. An adaptive binding is removed as a whole. To change a single entry, choose **Edit**.

**Scope** starts at the level shown by **Set by**. Changing it moves the binding. For example, change Hunter's Roll from **Palette** to **Job** and click **Bind**. After **Save job**, other palettes on that job inherit the roll unless they have their own override. The original palette entry is removed.

- Choose **Keep original (copy)** when you want a separate override and want to retain the original. A more specific binding still wins.
- If the destination is occupied, check the existing action and confirm replacement first.
- **Empty** clears only the selected scope. Removing a palette override can reveal an inherited job or global binding.
- **Show all** helps when editing a different job. The action catalog otherwise uses the currently loaded character.

**Bind** stages edits in My palettes. **Save job** applies the draft. When it includes global edits the button reads **Save job + global**. **Discard** drops all staged changes. Save or discard before changing the edited job. If your actual job or live bindings change, reload the draft before editing again. Unsaved changes do not survive addon unload.

### Starting palette and automatic switching

The **Starting palette** opens when you switch to the job. It defaults to the first imported palette. **Switch palettes automatically** is off by default. Turn it on to let the first matching enabled rule choose your palette. If none match, you return to the starting palette. If a higher-priority rule is waiting for game data, the current choice stays in place.

For example, a Summoner can start on Base, switch to Garuda while she is summoned, and return to Base when she leaves. **Use now** lets you switch to Util until the rules choose a different palette. **Pin palette** keeps Util active through rule changes. Choose **Resume rules** to return to the automatic choice.

**Switching** has one rule list. Choose **+ Add custom rule** to build a rule yourself or **+ Add from preset** to preview a set of rules. **Add to list** appends new rules at the bottom and enables automatic switching when you save. Existing rules keep their order. The preview counts duplicates and skips them. **Cancel preset** leaves your list and other edits alone.

For example, if the Garuda rule comes before the Combat rule, Garuda wins while you are fighting with Garuda summoned. Drag Combat above Garuda to give it priority. You can edit, move or remove rules from a preset individually.

- Choose **Match all** or **Match any** to combine conditions within a single rule.
- Conditions include subjob, effective main and subjob levels, engagement, party or alliance size, exact zone, pet presence and pet name. Party counts include yourself. Alliance size counts active members across all three groups. Engaged refers to the character's engagement state.
- The **Current zone** preset matches one zone. **Town and field** builds an editable Match any rule for common towns found by English name in the installed resources. Review the included zones before saving.
- **Test** uses the draft. Simulation changes only the preview. A different edited job still uses your current character's live data unless you simulate it.
- Advanced options include a stability delay (250 ms by default), an optional mode label, chat notices and the legacy command filter. Automatic switches wait for held triggers, pending multi-taps, bind mode, palette editing and active macros to finish. Switching pages never executes an action.

### Controls

| Command | Result |
|---|---|
| `/vcb` or `/vanacrossbar` | Open configuration. The old `/tc` alias still works. |
| `/vcb palettes` | Open My palettes. |
| `/vcb auto on` or `/vcb auto off` | Save the automatic switching preference for the current job. |
| `/vcb palette Util` | Use Util until the automatic choice changes. |
| `/vcb pin` or `/vcb pin Craft` | Hold the current or named palette through context changes. |
| `/vcb home` or `/vcb unpin` | Resume automatic switching, or return to the starting palette if switching is off. |
| `/vcb why` | Explain the active palette and automatic switching status. |

Choose **Command** in the binding editor and search for a palette name or shortcut. Use quotes around palette names with spaces. Pin and manual selection are session state, cleared on main job change or reload.

## Making Macros
To open the binding interface, simply hold both combo keys and both palette swap keys until a small imgui window pops up.  The default configuration for any controller will have these as L1+L2+R1+R2.  Afterward, you can press any macro combination to create a macro for it.  The macro interface itself requires mouse and keyboard for full customization, but has basic controller support.  To use it with a controller, you can navigate between Scope, Action Type, and Action with dpad up/down.  You can change any of these with dpad left/right, and holding the button down will cycle more rapidly.  Pressing your gamepad's confirm button will bind the macro, and your cancel button will return you to the binding interface to select a different macro.  The top button in your 4 button grouping swaps tabs, but controller cannot modify any settings in the appearance tab directly.

### Beastmaster example

Map **Sheep** to a palette and bind **Pet command > Browse > Sheep > Sheep Song** there. In **Test**, enable **Simulate** and set **Pet present** to **Yes**. Both **Sheep Familiar** and **Lullaby Melodia** should select it. If Melodia needs her own palette, put her individual rule above Sheep. The first matching rule wins. The generated rules compare pet names, so use a custom **Pet name** rule for unlisted pets.

Fight uses your target or opens an NPC targeting cursor with **Default To &lt;st&gt;**. Ready commands use your pet's target where applicable. You can edit the generated macro. For adaptive bindings, enable **On cooldown** to skip a move until it has enough charges. Availability follows the client without a fixed unlock level. Charge costs use client data first, with standard values for older moves if missing. An unknown cost displays a question mark. Use v3.5.0 or newer to transfer Pet command bindings.

### Command or Macro

Use **Command** to select a built-in action. **Engage only** and **Toggle attack** use the current target. Both skip engagement when there is no target or a subtarget cursor is active. **Engage only** does nothing if you are already fighting. **Disengage only** puts your weapon away. **Attack (pick target)** opens the targeting cursor and remains the default when **Default To &lt;st&gt;** is enabled. Use **Toggle attack** for one-button combat. The picker also lists palette controls and shortcuts for the job you are editing.

Use **Macro** for your own commands, one per line. There is no preset or automatic target selection. Enter a label for the HUD and use **Appearance** to choose an icon. Blank macros cannot be bound.

Existing one-line `/attack` and `/attack <t>` Command bindings keep the state-aware toggle. Other recognized presets stay under **Command**. Hand-written commands and multi-line scripts open as **Macro**. Your saved files only change when you save an edit.

### Adaptive bindings (v2.23.0)

One button can hold a priority list. The first matching row supplies the macro, icon, label, cost and recast. The list belongs to the same Global, Job or Palette scope as a normal binding and works on all trigger layers.

**Highest learned Fire tier**

1. Open an empty button in Bind Mode and check **Adaptive binding**.
2. Click **Add spell family**, search for **Fire** and select the family. The editor adds tiers in descending order. If you started on an existing Fire spell, expanding it preserves that tier's custom macro and appearance.
3. Select any row to edit its macro, target or **Appearance**. Drag **::** or use **Up** and **Down** to reorder. Click **Bind** to save the whole list.

The editor shows the main and subjob levels used by adaptive bindings. Under a level cap, a learned Fire II can take the place of Fire III or IV. When the cap lifts, higher tiers become eligible again. The family picker uses English names from the installed client and includes unlearned tiers. Remove unwanted tiers if your server differs. Fire and Firaga are separate families.

**Sneak or Silent Oil**

Select **Spell** and **Sneak** for the first row. For a self-cast, set the macro to `/ma "Sneak" <me>`. Choose **Add action**, then **Item** and **Silent Oil**, with `/item "Silent Oil" <me>`. Use **Show all** if either is missing from the filtered list. Choose Global if you want this across jobs and no higher-priority scope overrides it.

With the defaults, the oil is selected if neither job can cast Sneak at the current level or you haven't learned it. Running out of MP or waiting for Sneak to recharge keeps Sneak selected. Enable those fallback conditions on the **Sneak** row only if you want them to consume oil instead.

**Selection rules**

- Each row has its own **Use next when** options. Job restrictions, insufficient level, unknown actions and missing or depleted items default to advancing. Disable a relevant check to stop on that restriction and show the slot as unavailable.
- Recast, missing resources (MP, TP or tools) and supported spell buff checks default to keeping the current action selected. Enable a check to try the next row when it applies. These checks use the addon's existing game data and cannot predict every server restriction or target error.
- Mix spells, abilities, weaponskills, trusts, items and commands. Availability follows the selected resource even when you customize the macro. Commands and macros match any job, so place a general fallback last. **Equip first** still takes separate presses to equip and use an item. Its equip delay keeps that copy selected.
- Clear **Follow action icon and label** to pin the first row's icon and label. Cost and recast still track the selected action. Clear **Adaptive binding** and click **Bind** to keep only the selected row as a normal binding. **Cancel** discards editor changes.
- A press runs at most one selected macro. There is no automatic cast, retry or fallback after a failed command. When job data is unavailable or the selection changes between display and activation, the press does nothing. Check the updated icon before pressing again.

Existing single-action bindings work without conversion. Older versions cannot edit adaptive lists. Back up binding files before downgrading.

### Browsing actions
Choose **Ability**, **Item**, **Spell**, **Trust** or **Weaponskill**. The editor starts with the usual character and inventory filters. Check **Show all** to plan bindings ahead of time. Open **Action** and type part of a name or an exact resource ID to narrow the list. Duplicate names show IDs. The first full item lookup builds an index over several frames.

The full list comes from the installed client. It includes usable items and enchanted equipment, and may include actions unavailable on your server. Normal game requirements still apply. Changing action type or reopening the editor restores the default filter. The current binding remains editable even if you change jobs or no longer have the item.

### Equip first
Select an equippable **Item** and check **Equip first**. For example, press once to equip a Warp Cudgel in the main slot. After the equip delay, press again to use it. If a ready copy is already equipped, the first press runs your saved macro immediately. There is no timed follow-up or automatic gear restoration.

For charged equipment, the button checks individual copies in inventory and Mog Wardrobes. If the worn copy is depleted or cooling down, pressing the button equips a ready spare with the most charges. A swap replaces the matching item in its current slot when possible. Otherwise it uses the first compatible slot, preferring main, ear1 or ring1. Pressing during the equip delay leaves the new copy in place. When every charged copy is cooling down, your gear stays put and the button reports the shortest remaining cooldown.

Enable **Cost** to see the selected copy's remaining charges. Unlimited charges have no count. **Recast** shows the cooldown or equip delay. An unequipped spare with no cooldown still needs to be equipped before use. These changes apply to **Equip first** bindings automatically.

## Macro Combinations
VanaCrossBar supports both trigger-hold combinations and a configurable number of multi-tap trigger layers, each with up to 8 macro buttons. The combo keys can be bound to other buttons, but for simplicity's sake this section refers to them as **L2** (`LT`) and **R2** (`RT`), which are the default configuration.

### Supported Combinations
1. **L2 held down** (`LT`)
2. **R2 held down** (`RT`)
3. **L2 and R2 held down, L2 pressed first** (`LTRT`)
4. **L2 and R2 held down, R2 pressed first** (`RTLT` — only activates if **Combo Priority** is enabled under `/tc` → **Behavior**)
5. **L2 tapped `N` times and held on the `N`th tap** (`LT2`, `LT3`, `LT4`, … up to **Max Tap Layers**)
6. **R2 tapped `N` times and held on the `N`th tap** (`RT2`, `RT3`, `RT4`, … up to **Max Tap Layers**)
7. **Tap both triggers, release both, then hold both** (`LTRT2` or `RTLT2`). Repeat for higher layers.

For each combination, you have up to 8 macro keys (your D-pad directions and face buttons by default, configurable under `/tc` → **Binding**). To activate a macro—or select a slot while in Bind Mode—execute the combination and press the desired macro button.

### Multi-Tap Configuration & Behavior
* **Max Tap Layers** (`/tc` → **Behavior** → **Combo Behavior**, range `1`–`99`):
  * `1` disables multi-tap (single hold only).
  * `2` enables double-tap (`LT2`/`RT2`, matching the classic 6-combo setup).
  * `3` adds triple-tap (`LT3`/`RT3`), `4` adds 4x tap (`LT4`/`RT4`), and so on.
  * Tapping beyond **Max Tap Layers** clamps to the highest enabled layer rather than wrapping.
  * Changes apply immediately (higher-layer display groups are created on demand) without needing to re-apply your layout. Lowering **Max Tap Layers** does not delete bindings saved on higher layers; raising it again restores access to them.
* **Max Combo Layers** (`/tc` → **Behavior** → **Combo Behavior**, range `1`–`99`, default `1`) independently controls both-trigger layers. Set it to `2` for a second eight-button set. With **Combo Priority** enabled, lead with the same trigger each time to advance that order's chain. With priority off, either order advances the shared `LTRT` layers. Finish each pair within the Multi-Tap Timer measured from the previous pair. Keeping one trigger held while tapping the other stays on the base combo. Lowering the limit preserves saved bindings.
* **Multi-Tap Timer** (`/tc` → **Controller**, `0.10s`–`1.50s`, default `0.40s`):
  * Controls the maximum time allowed between consecutive taps of the same trigger to advance to the next layer.
* **Layer Indicator** (`/tc` → **Components** → **Layer Indicator**, enabled by default):
  * Displays the active layer prefix (e.g. `LT2`, `LT3`, `RT4`) on the Single Display whenever you hold tap layer `2+` or are in Bind Mode.
  * If **Palette(Single)** is also enabled and your job has multiple palettes, both are shown together (e.g. `Base (1/2) [LT3]`).
  * While Bind Mode is waiting for you to pick a slot, its ImGui window also displays `Active Layer: <Name> [<Prefix>]` as you hold a combination.
* **Gesture Isolation**:
  * Activating a macro, choosing a binding slot or swapping palettes clears pending taps while keeping your currently held layer active. Forming a pair clears single-trigger taps. An intervening solo tap clears the pair sequence.
  * Palette cycling (`L2+L1` / `R2+R1`) remains scoped to single-hold `LT` and `RT`.
* **Binding Keys & Compatibility**:
  * Bindings are stored using `<PREFIX>:<1-8>` keys (e.g. `LT:1`, `RT:7`, `LTRT:4`, `RTLT:2`, `LT2:3`, `LT3:5`, `RT4:8`), remaining fully compatible with existing binding files. Existing settings files without `MaxTapLayers` migrate automatically from `EnableDoubleTap` (and legacy `EnableTripleTap` if present).

## Binding Scope
VanaCrossBar checks each button in order. **Palette** applies to one palette, **Job** fills gaps across the job's palettes, and **Global** fills remaining gaps across all jobs for this character. Moving a shared binding to a narrower scope removes it from other palettes or jobs that inherited it. **Keep original (copy)** lets you keep the shared binding.

Regular controller Bind Mode saves immediately when you press **Bind**. The [palette editor](#edit-controller-buttons) lets you review multiple edits before saving.

## Palette commands

Use the original commands below or substitute `/vcb` for `/tc`. Hold the matching trigger and shoulder button to cycle (by default R2 + R1 for next and L2 + L1 for previous). With automatic switching on, the automatic choice appears once, followed by the other included palettes.

**/tc palette add [required: name]**
This will add a palette on your current job.

**/tc palette remove [required: name]**
This will delete a palette from your current job.  There is no way to recover bindings after doing this.

**/tc palette rename [required: old name] [required: new name]**
This will rename a palette, while preserving it's place in the order and bindings.

**/tc palette list**
This will print a list of palettes for your current job.

**/tc palette change [required: name]**
This instantly swaps to a specific palette.

**/tc palette next**
Change to next palette.

**/tc palette previous**
Change to previous palette.

**/tc palette last**
Change to the last palette to be active prior to the current one.

## Other Commands
**/tc hide**
Toggles hiding of UI on demand. Will not prevent activation of macros.

## Custom Icons
The binding menu allows you to enter an image path to use your own images for any ability you want.  If you want to replace existing icons, or add new icons, you should do so by adding them to the directory:<br>
**Ashita/config/addons/VanaCrossBar/resources**<br>
You can create this directory if it does not yet exist.  All image bindings will check config prior to checking the built in folder, so this allows you to use any file structure you want without worrying about colliding with the addon's resources.  The preferred method is to use action ID as the filename, but that is not required.  For example, to add a mighty strikes icon, you would use:<br>
**Ashita/config/addons/VanaCrossBar/resources/abilities/16.png**<br>
and you would enter the binding as:<br>
**abilities/16.png**<br>
You can also use the game's item resources directly, as VanaCrossBar will do when binding items.  To do this, simply enter the binding as **ITEM:28540** using the item id.  This can be found on FFXIAH.com or many other places.  This example would show a warp ring.  Status resources are supported similarly, using the notation STATUS:## with the status ID.

## Custom Layouts
If you want to adjust the layouts, the same thing applies!  Copy the included layout from:<br>
**Ashita/addons/VanaCrossBar/resources/layouts**<br>
to<br>
**Ashita/config/addons/VanaCrossBar/resources/layouts**<br>
prior to making changes.  Even if the original remains, layouts in config will always take priority.  Make sure to click 'refresh' in the config UI to detect new or altered layouts after editing files on disk.

## Source and credits

Clone with `git clone --recurse-submodules https://github.com/Hexxys/VanaCrossBar.git` to include the pinned [gdifonts](https://github.com/ThornyFFXI/gdifonts) dependency by ThornyFFXI. The release ZIP already includes it.

This project retains the original Git history and [tCrossBar MIT license](LICENSE). See also the [gdifonts license](https://github.com/ThornyFFXI/gdifonts/blob/e824d78ff2c2d601f8b6a504a56660f0b1274e59/LICENSE), included in the release ZIP. The inherited Ashita notice in [VanaCrossBar.lua](VanaCrossBar.lua) references the [GNU GPL v3](COPYING.GPLv3) or later. Original source notices are preserved.
