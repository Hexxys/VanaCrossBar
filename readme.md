# tCrossBar
tCrossBar is an interface for binding and visualizing macros more easily.  It uses visual elements to display as much information as possible, and is highly customizable in appearance.  Many features are familiar from tHotBar, but the interface is based around controller usage.

## How To Install
Download the release zip. Extract directly to your Ashita directory(the folder with ashita-cli.exe in it!). Everything should fall into place. tRenderer is no longer a part of tCrossBar. You can just load the addon now.

## Initial Setup
Upon initial login, you can type **/tc** to open a configuration window and configure the addon.  You can use the scale slider to make the displays larger or smaller, but you must click apply each time you change it to preview the change.  If trying to view single display, use the 'Allow Drag' button under the 'Single Layout' header to force it visible.  After you are happy with your layouts, go to the second tab and select a device mapping.  At present, the dualsense mapping should be usable for most directinput controllers, the xbox mapping should be usable for most xinput controllers, and the switchpro mapping should only be used for a switch pro controller.  I am happy to work one on one with anyone who has a controller that needs specialized mapping to expand the amount of available mappings.  Once you've selected a mapping, you can use the third tab to tweak controls if you are not happy with the defaults.  Finally, close the configuration window and you're ready to get started.

## Making Macros
To open the binding interface, simply hold both combo keys and both palette swap keys until a small imgui window pops up.  The default configuration for any controller will have these as L1+L2+R1+R2.  Afterward, you can press any macro combination to create a macro for it.  The macro interface itself requires mouse and keyboard for full customization, but has basic controller support.  To use it with a controller, you can navigate between Scope, Action Type, and Action with dpad up/down.  You can change any of these with dpad left/right, and holding the button down will cycle more rapidly.  Pressing your gamepad's confirm button will bind the macro, and your cancel button will return you to the binding interface to select a different macro.  The top button in your 4 button grouping swaps tabs, but controller cannot modify any settings in the appearance tab directly.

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
- Mix spells, abilities, weaponskills, trusts, items and commands. Availability follows the selected resource even when you customize the macro. A general **Command** matches any job, so put it last. **Equip first** still takes separate presses to equip and use an item. Its equip delay keeps that copy selected.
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
tCrossBar supports both trigger-hold combinations and a configurable number of multi-tap trigger layers, each with up to 8 macro buttons. The combo keys can be bound to other buttons, but for simplicity's sake this section refers to them as **L2** (`LT`) and **R2** (`RT`), which are the default configuration.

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
Most of the options in the binding menu are self-explanatory, but scope may need a little further explanation.  When building your active macro set, tCrossBar will first look at your current palette and fill all squares it contains.  Then, if you have any empty squares, tCrossBar will look at your job bindings and fill them as able.  Finally, it will look at your global bindings and fill as able.  So, if you bind something to global, that slot will show up on all jobs and palettes until you override it with a job-specific or palette-specific macro.  If you bind something to job, it will show up on all palettes for that job until you override it with a palette-specific macro.

## Palettes
If you want multiple palettes of macros for a specific job, you can use typed commands to create and change them.  By default, every job contains an undeletable palette named Base.  Every time you change to a job, you will load onto the Base palette for that job.  These commands can be used from within tCrossBar macros, so you can do things like the oldschool SMN layout where your avatar summon would also swap to a palette for that avatar.  You can manually cycle palettes by holding a combo key and pressing the matching palette key.  By default, this would be R2>R1 for next palette, and L2>L1 for previous palette.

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
**Ashita/config/addons/tCrosstBar/resources**<br>
You can create this directory if it does not yet exist.  All image bindings will check config prior to checking the built in folder, so this allows you to use any file structure you want without worrying about colliding with the addon's resources.  The preferred method is to use action ID as the filename, but that is not required.  For example, to add a mighty strikes icon, you would use:<br>
**Ashita/config/addons/tCrossBar/resources/abilities/16.png**<br>
and you would enter the binding as:<br>
**abilities/16.png**<br>
You can also use the game's item resources directly, as tCrossBar will do when binding items.  To do this, simply enter the binding as **ITEM:28540** using the item id.  This can be found on FFXIAH.com or many other places.  This example would show a warp ring.  Status resources are supported similarly, using the notation STATUS:## with the status ID.

## Custom Layouts
If you want to adjust the layouts, the same thing applies!  Copy the included layout from:<br>
**Ashita/addons/tCrossBar/resources/layouts**<br>
to<br>
**Ashita/config/addons/tCrossBar/resources/layouts**<br>
prior to making changes.  Even if the original remains, layouts in config will always take priority.  Make sure to click 'refresh' in the config UI to detect new or altered layouts after editing files on disk.

## FAQ
### My settings reset when installing 2.0+.
This is expected. Settings, as configured through the '/tc' window, have been overhauled enough to be incompatible. You will need to configure them again. Note that bindings, your actual macros, will always remain compatible.

### tCrossBar crashes with a random error after upgrading to 2.0+.
Make sure you don't have any customized layouts from pre-2.0 in Ashita/addons/tCrossBar/resources/layouts. Layouts from prior to 2.0 are not compatible with 2.0+.

### My xbox controller isn't working right after upgrading to 2.0+.
Use the xbox_legacy controller profile until you've also upgraded to Ashita 4.16+.

#### More to come as common questions arise.
