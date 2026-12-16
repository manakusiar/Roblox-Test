# Ability structure

See [equipment grants](equipment.md), [skill trees](skill-trees.md) and [attributes](attributes.md). Losing the last progression grant clears the assigned slot. Temporary blocking of a retained grant is a separate operation. Ability definitions can scale individual properties from character attributes.

This design applies to players, NPCs and enemies. Use the [ability template](#ability-template) to document a new ability. The field names and examples are proposals for future implementation.

## How abilities fit together

**The slot owns the input. The ability declares which slots it can occupy.** If Primary holds Slash, left click uses Slash. If the character assigns Fireball to Primary instead, the same click casts Fireball.

| Concept | What it stores |
|---|---|
| Registry | Shared definitions for every ability, automatically registered by stable ID |
| Ability pool | The abilities a character currently has access to and every source granting each one |
| Loadout | The ability ID assigned to each slot, including assignments that have become unavailable |
| Controller | The character's current cast, ongoing effects, cooldowns and charges |

### Player auras

Set `Aura = "Fire"` in a Timed or Concentration definition for the active duration. Use `WindupAura = "Fire"` for the casting windup. Both fields are optional. Instant actions without a windup need a separate burst effect.

Use `Aura = "AnimeShield"` for the two-layer shield centered on HumanoidRootPart. It is cosmetic and does not absorb damage.

For a new look, put disabled ParticleEmitter templates or Attachments containing disabled emitters in `ReplicatedStorage > Shared > AbilityAuras` and add a preset in `Presets` alongside them. Each layer maps body part names to ZOffset values. Use `true` to preserve each emitter's original depth. Optional `InitialBurst` emits that many particles per emitter on activation. For example, a preset for two hands could use the existing template.

```luau
FireHands = {
    { Template = "FireAura", Parts = { ["Left Arm"] = -1, ["Right Arm"] = -1 } },
},
```

Reference the preset by name, e.g. `WindupAura = "FireHands"`. A preset can layer several emitters. The client shares a single copy per character, part and layer across abilities using that preset. The server's existing cast and effect attributes control visibility. No extra remote or per-frame loop is needed.

### Ability registry

At startup, discover definition modules, validate each definition and index it by stable ID. Report duplicate IDs and invalid fields with the module name. Expose read-only definitions through `Get(id)`, `GetAll()`, `GetByTag(tag)` and `GetBySlot(slot)`. The server looks up execution behavior by the same ID.

Player input and AI both request a slot. The server resolves the assignment, checks whether it can be used and runs its behavior. AI can supply a target or direction without simulating a keypress.

## Ability definition

A definition describes behavior shared by all characters. Keep character-specific values, such as remaining cooldown and current weapon damage, outside the shared definition.

| Proposed field | What to document |
|---|---|
| `Id` | Stable, unique identifier used by assignments and grants |
| `Name`, `Description`, `Icon` | What players see in the library and hotbar |
| `Kind` | Active or passive |
| `AllowedSlots` | Compatible slot types. List every valid option |
| `Tags` | Categories used by effects and modifiers, such as Fire or Melee |
| `Requirements` | Conditions for use, such as an equipped sword or a valid target |
| `Targeting` | Required input, such as self, direction, position or target character |
| `Stats` | Base values, units, scaling rules and applicable equipment or character modifiers |
| `Cost`, `Cooldown`, `Charges` | Optional activation cost, cooldown in seconds and any charge rules |
| `SpellType` | Active, Timed or Concentration for castable spells. Omit for passives |
| `Activation` | Trigger, optional windup, effect and duration. Timed and Concentration spells require a positive duration |
| `Movement` | Movement restrictions during windup and concentration |
| `Cancellation` | Who or what can interrupt it, during which stages, and what happens to costs and effects |

### Active abilities, passives and perks

- **Active abilities** use an assigned action slot. Document how pressing, holding or releasing the input affects execution.
- **Passive abilities** use separate, configurable passive slots. Document the event or condition that triggers them and when their effects end.
- **Perks** are passive buffs or stat increases gained through skill trees. They apply while learned, use no ability slot and have no ability `Kind`.

## Slot and assignment rules

The server controls which slots exist and how many are enabled. These limits can change through configuration. Assigning an ability cannot create a slot. Primary uses left mouse button and Special uses R. Other bindings and exact capacities remain open.

Example compatibility for active abilities

| Ability | Primary | Secondary | Utility | Skill | Special |
|---|:---:|:---:|:---:|:---:|:---:|
| Slash | Yes | Yes | — | — | — |
| Fireball | Yes | Yes | — | Yes | — |
| Teleport | — | — | Yes | Yes | — |
| Meteor | — | — | — | — | Yes |

For a new assignment, the server checks that the slot exists and is enabled, the ability is in the character's pool, the slot is compatible and the change is permitted during gameplay. Duplicate assignments are disabled by default and can be enabled by configuration.

For a swap, validate both destinations before changing either one. In the example above, swapping Slash in Primary with Teleport in Utility fails and leaves both slots unchanged.

Code and the future loadout UI use the same assignment rules. The UI can highlight compatible slots using the definition's allowed slots.

## Grants and equipment changes

Learned spells, innate abilities, equipped weapons, armor and accessories all contribute to the same pool. Equipping an item adds choices without changing the character's assignments.

Track each grant by source. If a character has learned Fireball and a staff also grants it, removing the staff removes only that grant. Fireball stays in the pool. Recalculate any stats affected by the staff.

Access and equipment requirements are separate checks. A character might permanently know a sword technique but still need a compatible sword to use it.

### Example — Slash in Primary

Assume the sword is the only source of Slash. The character uses Slash, then removes the sword during cooldown.

| Event | Primary assignment | Available | Ready to use |
|---|---|---|---|
| Slash equipped and ready | Slash | Yes | Yes |
| Slash used | Slash | Yes | No, cooling down |
| Sword removed | Empty | No | No |
| Sword restored before cooldown ends | Empty | Yes | No, cooling down |
| Reassigned after cooldown | Slash | Yes | Yes |

If another grant remains, keep the assignment. A temporary unmet equipment requirement disables that assignment and shows a reason. Restoring an item never overwrites a replacement.

Cooldowns continue while an ability is unavailable, moved or unequipped. A character cannot reset a cooldown by rearranging slots.

## Execution and stats

When a slot is requested, check its assignment, current access and requirements. Then check temporary blockers such as cooldowns, insufficient resources, stun or conflicting actions. Return a reason when activation fails so AI and the UI can respond.

Each ability specifies how the character's loadout affects its values. For example, Slash might use equipped sword damage and Strength, while Fireball might use Magic and bonuses to Fire abilities. Record the calculation and units for each affected value. Two characters using the same definition can have different damage, range, costs and cooldowns.

Abilities have no levels. Skill-tree perks can modify damage, range, speed, casting speed and other character or spell stats. Calculate the character's values separately from the shared definition.

### Stat modifier stacking

Equipment, perks, passive abilities and temporary buffs use the same calculation. Identical bonuses from different equipped items stack according to their operator.

1. Add flat bonuses to the base stat.
2. Sum all percentage increases and apply the total once to the result.
3. Apply each multiplier in turn.

`Final = (Base + sum of flat bonuses) × (1 + sum of percentage increases) × product of multipliers`

With a base stat of 100, two rings granting `+20%` each give 140. Two rings granting `×1.2` each give 144. With a flat bonus of 20 and both pairs of modifiers, the result is `(100 + 20) × (1 + 0.20 + 0.20) × 1.2 × 1.2 = 241.92`.

### Ability controller

Each character has one server-controlled cast at a time. Track ongoing effects separately so a Timed buff can remain active through another cast. Passive triggers do not occupy the cast slot.

1. **Validate** the request, including whether another spell occupies the cast slot. A rejected request spends nothing.
2. **Start casting** by claiming the cast slot and paying any resource cost once, before windup. Spells are free by default.
3. **Wind up** for the spell's configured time, accounting for casting speed. Skip this stage for instant casts.
4. **Resolve** the spell by applying its effect. Use the spell type to determine when to release the cast slot and start cooldown.

| Spell type | Effect | Cast slot released | Cooldown begins |
|---|---|---|---|
| Active | Perform a single action, such as launching a projectile | On resolution | On resolution |
| Timed | Apply or refresh one effect for a set duration | On resolution | When the effect ends without replacement |
| Concentration | Sustain the effect for a set duration, usually with reduced movement speed | When the effect ends | When the effect ends |

For example, Haste with a 0.3-second windup, 5-second Timed effect and 12-second cooldown frees the caster at 0.3 seconds. Its cooldown starts at 5.3 seconds and ends at 17.3 seconds. A Concentration spell with the same timings blocks other spells until 5.3 seconds.

### Recasting a Timed spell

The caster can cast the same Timed spell again while its effect is active. Apply the usual validation, cost and windup. When the recast resolves, replace the previous effect with one fresh instance at full duration. Cancel the previous expiration timer and remove its modifiers without starting cooldown. The effects never stack.

For example, if Haste starts at 0.3 seconds and a recast resolves at 4 seconds, the speed bonus stays at one stack. The effect now expires at 9 seconds, when the 12-second cooldown begins.

### Windup interruption

Only abilities explicitly configured with `InterruptsWindup = true` can interrupt windups with a stun. This capability should be rare. Manual cancellation during windup follows the same rule as interruption. Release the cast slot immediately, skip resolution and start the full cooldown. The current controller keeps the activation cost. An interrupted refresh leaves the previous effect to expire without starting a second cooldown.

### Concentration controls

The player chooses **Hold** or **Toggle** in settings. Both modes use the same server-side cast rules.

- **Hold** starts the cast on press. Release during windup to cancel the cast or during the effect to end concentration.
- **Toggle** starts the cast on press. Press the same binding again to cancel windup or end concentration.

Treat the stop input as a request to end the current cast, so the restriction on new casts cannot block it. Manual cancellation and natural expiration both remove the effect and movement restrictions, release the cast slot and start the full cooldown. Clean up effects and event connections when the character is destroyed.

### Unequipping equipment

Equipment edits respect the combat, cast and combo locks. Removing the last progression source clears assignments and ends dependent effects. A temporary unmet requirement blocks new activations while the grant remains.

For example, a sword strike that grants a five-second speed buff still hits if the sword is removed during windup, but grants no buff. Removing the sword during the buff ends it immediately.

## Ability template

Copy this section for each new ability. Mark undecided values as TBD and omit fields that do not apply.

### Ability name

| Decision | Details |
|---|---|
| Stable ID and kind | |
| Player-facing description and icon | |
| Grant sources | |
| Compatible slots | |
| Tags | |
| Equipment and other requirements | |
| Trigger and targeting | |
| Base stats, units and scaling | |
| Cost, cooldown, charges and timing | |
| Spell type, windup, resolution and effect duration | |
| Movement during windup and concentration | |
| Can this spell's stun interrupt a windup? Default is no | |
| Cancellation, refunds and cleanup | |
| One-time effects and equipment-dependent timed effects | |
| Visual and audio feedback | |

## Dynamic loadouts

Open **Loadout** above the hotbar. Drag Leap from the library onto LMB to replace Punch. Drag an equipped card back to the library to unequip it. To move Haste, clear Dash from Q first, then drag Haste from E to Q. Compatible occupied slots swap when both destinations are valid. Amber outlines show valid drop targets.

Press **B** to open or close the editor. Click or tap a library tile to select it, then choose an amber slot or press its key. Right-click selects a tile or slot directly. Select an equipped ability and choose **Unequip** to clear it. Hover over a library tile before selecting to preview details. On touchscreens, swipe to scroll overflowing lists or hold a tile briefly before dragging. **Restore defaults** resets all slots. **Done** closes the window and resumes casting and any active shift lock.

`src/client/AbilityHUD.luau` builds the health bar, hotbar and editor. See the [UI guide](ui.md) for the palette and icon credits. The imported UIverse demo screen, its four LocalScripts and `ServerScriptService.HUDServer` are disabled in Studio. The kit's demo economy is independent of abilities. Its controllers expect the contents of `ReplicatedStorage.UI` directly under ReplicatedStorage.

- In `src/shared/Abilities/Loadout.luau`, add learned IDs to `Learned` independently of `Defaults`. Each slot has a unique stable `Slot`, a compatibility `Type`, a binding and a label. Set `Enabled = false` to omit a slot at startup. Another slot with type Skill can accept existing Skill abilities.
- The server keeps assignments for the current session across respawns, including empty slots. Grants and cooldowns belong to each character. Reapply equipment and temporary grants through their owning systems. Restoring an assignment never grants an ability. Rejoining starts with defaults.
- Call `controller:ChangeLoadout(action, slot, value)` on the server. Equip takes an ability ID, Move and Swap take a destination slot, Unequip takes just the source, and Reset takes no additional arguments. The return is success and an optional rejection reason. Reset clears slots whose defaults are unavailable from the pool. Use `AbilityService.Create(character, assignments, nil, config)` for custom NPC slot layouts.
- Client views use `LoadoutController.get()`, `Changed` and `request(action, slot, value)`. The server validates edits against a revision and sends the owner a full snapshot on changes or gameplay rejections. Cast requests include the expected ability ID. Never edit controller tables directly.
- A cast, concentration, buffered input, active combo or stun blocks edits. Punch records `LastCombatHit` on both characters when damage lands. Future damage handlers should do the same using server time. Set `CombatLockDuration` to zero to disable the five-second lock.
- Moving or replacing abilities preserves cooldowns and timed effects. Duplicate assignments, if enabled, share cooldowns by ability ID. Revoking the final grant keeps the disabled assignment until replaced or restored.

## Playtest and server integration

Start a Studio playtest with F5. The bottom hotbar accepts clicks, touches and these bindings.

| Binding | Spell | Expected behavior |
|---|---|---|
| Left click | Punch | Chain up to four punches dealing 5, 5, 7 and 10 base damage. Only the finisher knocks back. |
| Q | Dash (Utility) | Dash immediately in the movement direction or forward. Cooldown is 1 second. Land before dashing in the air again. |
| E | Haste (Skill) | Wind up for 0.3 seconds, gain ×1.5 speed for 5 seconds and refresh by recasting |
| R | Focus | Wind up for 0.5 seconds, heal 8 HP per second and halve movement speed for up to 6 seconds, then start an 8-second cooldown |

Punch accepts one queued click during the final 0.20 seconds before the next punch. At normal speed the chain resets after 1.2 seconds between starts, on interruption, or when another ability starts. Slower attack speeds extend the reset window. The server selects one visible target in front within 5 studs at impact. Punch uses 60% walk and sprint speed through the full animation, including recovery, and a three-second combat stance while standing. Leap starts learned and unequipped.

The four punch clips span 50, 50, 50 and 58 frames at 60 fps. Contact frames 31, 29, 30 and 28 were estimated from the R6 hand poses. The first three steps overlap the next clip by six frames. The finisher retains its full recovery. When changing assets, update the source frame counts and contact frames in `Definitions/Punch.luau`.

Press the same binding during a non-combo windup to cancel. In Hold mode release R to cancel Focus. Select the Focus button in Loadout to switch modes. Toggle is the session default and persists through respawns.

Place definitions in `src/shared/Abilities/Definitions` and register their server callbacks by ID in `src/server/AbilityBehaviors.luau`. The current examples target the caster. A sustained callback returns a cleanup function and an optional update function taking elapsed seconds. Keep callbacks synchronous.

Server systems can require `ServerScriptService.Server.AbilityService` and call `Get(character)` for a player or `Create(character, assignments)` for an NPC. Use `Grant(id, source)` and `Revoke(id, source)` for access, and `SetEquipmentReady(id, ready)` for separate item requirements. Stun behaviors call `InterruptWindup(sourceId)` on the target's controller. Use `SetModifier("haste", "CastingSpeed", "tree", { percent = 0.2 })` for a 20% casting speed bonus. Pass nil as the last argument to remove it.

The current implementation snapshots stats at cast start. If missing equipment prevents a sustained effect from starting, the cast consumes its cost and starts cooldown on resolution. These are provisional defaults.

Run `luau tests/abilities.luau` from the project root for registry and controller tests.

## Open design questions

- What cooldown and refund rules apply if an effect never starts because equipment was removed?
- If two equipped items grant the same ability with different base stats, which item supplies those values?
- If charges are added, should duplicate assignments share them?
- If slot capacity decreases, what happens to assignments in the affected slots?
- For a cast already in progress, which stats are fixed at activation and which update when the loadout changes?
