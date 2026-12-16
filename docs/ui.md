# Gameplay interface

## Editing in Studio

Open `StarterGui > AbilityHUD > MenuBackdrop > MenuWindow > Pages`. Set `MenuBackdrop.Visible` to true and make only the page you want to edit visible. Loadout is visible by default. Hide MenuBackdrop again when finished. The client closes the window at startup.

- Edit the shared title, divider and close button in `MenuWindow`. The sliding panel lives in `MenuBackdrop > Submenu > Panel`. Show Submenu and one group at a time to preview its buttons. Keep the button names used by `MenuSections.luau`. Edit the visible captions in Label.
- Under `Pages > Inventory`, edit Entries and Inspection for items, Attributes and Equipment for stats, Trees, Graph and TreeDetails for skills, or Cards for contracts. Show only the columns you are editing. The filter switches live in `ItemControls > Filters`. The progress chips live in InventoryStats.
- Preview a repeating element under `AbilityHUD > Templates` by showing Templates and one child at a time. ItemRow is selected by default. For example, move Metadata in ItemRow to reposition the rarity line on every item. ContractCard, SkillNode and AbilityRow work the same way. Hide Templates after editing. The client fills these copies with player data. The shared ability list lives under `MenuWindow > AbilityList`.
- Edit the full options grid directly in Options. The hidden SingleSectionBounds frame defines the position and size for a single expanded category. Edit the stamina bar in `Hotbar > Stamina > Fill`. Its width changes with stamina.
- Loadout switches between the Editor and an Equipped summary in slot order. Inventory opens All items, Attributes, Skill trees or Contracts. In All items, open Filter to include any selected types and require every selected status. Reset filters clears all switches without changing the sort order. Attributes shows stats, resources and equipped gear. Contract cards link directly to the corresponding tree. See [progression](progression.md) for a playtest walkthrough. Abilities filters the current ability pool by Equipped or Available (unequipped). Options displays All settings or one of Controls, Camera, Effects and Interface.
- Edit Options under `Pages > Options`. Edit SettingLabel for the caption. The client fills ValueLabel. Button names match keys in `src/client/PlayerOptions.luau` followed by Button.
- Select a row to cycle values. Changes apply locally for the session, including across respawns. Restore defaults resets the options without touching equipped abilities. Focus and shoulder changes also work through the Loadout button and Left Alt while shift lock is active.
- Edit the navigation buttons in `SideMenu > TabPanel`. Turn on TabPanel.Visible to preview them. A page named Inventory pairs with InventoryButton. Keep the same naming pattern for new pages and give each button a Label and Outline.
- Tab toggles Loadout, I toggles Inventory and B toggles Abilities. The active button and Done close the window. The arrow controls the side panel independently.
- Press either Shift key to toggle Shift Lock. With Auto-sprint off, hold either Ctrl key while moving to sprint.
- Options > Controls includes Auto-sprint (off by default) and Double-tap WASD to sprint (on by default). Double-tap the same W, A, S or D key within 0.3 seconds, then keep at least one movement key held. With Auto-sprint on, regular movement sprints and either Ctrl or an enabled double-tap switches to walking.
- Edit health in `Hotbar > HealthBar`. The client updates HealthLabel and HealthTrack > HealthFill.
- For a new ability, duplicate a button in `Loadout > AbilityLibrary` and name it with the ability ID. Keep the buttons the same size. The HUD arranges unequipped abilities alphabetically in two columns and adjusts the scroll height.
- For a new slot, duplicate its buttons under `Hotbar > AbilitySlots` and `Loadout > EquippedSlots` and use the slot key. Adjust the EquippedSlots scrolling canvas as needed.
- Edit the selection area in `Loadout > AbilityPreview`. Move or resize each AbilityIcon frame to position its icon. The client fills it from `AbilityHUD > AbilityIcons`.
- Under `StarterGui > ShiftLock > Dot`, temporarily lower BackgroundTransparency to preview the crosshair. Restore it to 1 after editing.

Save the place. To keep a Studio edit across Rojo syncs, right-click each changed ScreenGui and use Save to File in XML model format to replace its matching file under `src/ui` before reconnecting. Rojo can overwrite edits made only in Studio.

## Switching styles

New sessions and **Restore defaults** use Amber. Open Options and select **Theme** to switch between Amber and Graphite. The choice lasts through respawns until you leave. Graphite uses dark grey panels, amber selection, Roboto Condensed and circular navigation icons. Amber retains the original palette, typography and text tabs.

`src/shared/GraphiteTheme.luau` and `src/shared/AmberTheme.luau` hold the palettes and type settings. `src/shared/AmberStyles.luau` creates and caches a native StyleSheet for each theme as needed. The Amber prefix on component tags is shared by both themes. The XML models store tags, layout and content. The HUD and shift lock controllers link their ScreenGuis automatically at runtime.

For an edit-mode preview after a fresh Rojo build, run this once in the Studio command bar.

```lua
local styles = require(game.ReplicatedStorage.Shared.AmberStyles)
styles.link(game.StarterGui.AbilityHUD)
styles.link(game.StarterGui.ShiftLock)
styles.select("Amber") -- or "Graphite"
```

In Properties, add one matching tag to each object. Reset any local overrides on the properties the rule controls. For example, an `AmberPrimaryButton` TextButton has a grey background in Graphite and bronze in Amber, with 15 px amber Roboto Condensed text. Add an `AmberRadius4` UICorner child for a 4 px radius. Set the button's size, position, caption and behavior separately.

| Instance | Example tags |
|---|---|
| Frame | `AmberWindow`, `AmberDivider`, `AmberHealthFill` |
| TextLabel | `AmberPageTitle`, `AmberBody`, `AmberKeybind` |
| TextButton | `AmberPrimaryButton`, `AmberAbilitySlot`, `AmberNavigationButton` |
| UIStroke | `AmberAccentOutline`, `AmberBronzeOutline` |

For another ScreenGui, call `styles.link(screenGui)` from its client controller. This replaces any existing stylesheet link on that screen. Use `object:GetStyled("BackgroundColor3")` to read the displayed value and `object:ResetPropertyToDefault("BackgroundColor3")` to end a temporary override. Keep permanent rule edits in the source modules. Restart Play to reload them.

For a new navigation tab, duplicate OptionsButton with its Label and Outline. The HUD calls `theme.applyTab(button, active)` to switch between charcoal with ivory text and warm brown with amber text.

| Role | Original Amber color |
|---|---|
| Background | `#101317` |
| Controls | `#28272B` |
| Dividers | `#60492E` |
| Text | `#F3EFE6` |
| Secondary text | `#B7B9BA` |
| Selection and bindings | `#FFAD41` |
| Health | `#B54B49` |

Keep ready slots quiet. During cooldown, dim the icon and show remaining seconds with a shrinking line. Pair color with a text hint for slot compatibility.

## Credits and source files

Icons made by Lorc and Delapouite for [Game Icons](https://game-icons.net), licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). See the [original license](../assets/icons/license.txt). The HUD uses resized monochrome silhouettes.

| Ability | Artist | Original SVG |
|---|---|---|
| Punch | Lorc | [punch](../assets/icons/ffffff/transparent/1x1/lorc/punch.svg) |
| Dash | Lorc | [sprint](../assets/icons/ffffff/transparent/1x1/lorc/sprint.svg) |
| Haste | Lorc | [wingfoot](../assets/icons/ffffff/transparent/1x1/lorc/wingfoot.svg) |
| Focus | Lorc | [meditation](../assets/icons/ffffff/transparent/1x1/lorc/meditation.svg) |
| Leap | Delapouite | [jump-across](../assets/icons/ffffff/transparent/1x1/delapouite/jump-across.svg) |

The original masks from `BuildAbilityIcons.ps1` were converted to editable frames under `AbilityHUD > AbilityIcons`. Edit the matching template there. Regenerating the ability mask module alone no longer changes the HUD. Update the footer and credits when adding artists.

Graphite's main tabs use Lorc's sword-clash and cog and Delapouite's backpack and skills. Both themes use submenu icons by Lorc (checked-shield, open-book) and Delapouite (pencil, backpack, chest-armor, health-potion, stack, gamepad, photo-camera, sparkles, window) under the same license. Run `BuildAbilityIcons.ps1 -Navigation` to rasterize the SVGs into `NavigationMasks.luau`.
