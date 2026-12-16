# Progression

## Playtest the first implementation

1. Run Play in Studio. Press I. Studio starts at level 4 with three global points and a temporary sample inventory. Every new Studio Play session starts fresh.
2. Select Traveler's Boots, then Equip. Inspect the base, Epic, upgrade and Vitality contributions. Equip Traveler's Cloak to earn Second Wind. Tab opens the editor. Assign Wind Stride to Q and try it with the menu closed. The line above health tracks stamina.
3. Equip Wind Ring before removing the boots to retain Wind Stride. Removing the last source clears Q. The Attributes button in All items shows equipment, health, stamina and attributes.
4. Choose Skill trees and select Strength in Basic. Buy it to unlock Power in the left sidebar. Select Power to inspect Force and buy it. Refund Force or confirm a Power reset before refunding Strength. Reset applies to the tree named in the inspector.
5. In All items, open Filter, enable Contracts and acquire the ordinary Fox item. Choose Contracts and open the Fox Devil card's skill tree, buy Step and Spirit and assign Fox Step to Q. Using it awards Contract XP. Level 2 unlocks a toggleable stamina passive. Reaching level 4 with Spirit unlocks the reusable item automatically. Try cancelling, checking the refunds and using the permanent item again.

## Implementation boundaries

The linked pages describe the intended design. Skill trees shows Basic, specialization previews and active Contract trees. Each selection displays its nodes beside the inspector. Contracts shows active agreements in a horizontal row. Confirming cancellation refunds purchases according to the existing server rules. Additional item content, tool gathering, weapon-specific attacks, paid enchantment operations, upgrade UI, social interactions, currency, loot drops and world reward sources are future work.

Definitions and provisional numbers are in `src/shared/Progression.luau`. Server gameplay scripts can call `ProgressionService.award(player, xp)` or `ProgressionService.give(player, id, rarity, count)` after the profile loads. Published servers start at level 1 without Studio samples. Until reward sources are connected, they need those server calls to supply items and character XP. Spend local points first. Contract capacity currently counts level and tree Charisma before equipment. Expensive changes to the formulas should be tested against existing profiles.

The server saves the profile and loadout in `CharacterProgression_v1` outside Studio. Each profile has a 180-second lease, refreshed on 45-second autosaves. Failed loads refuse entry instead of overwriting existing data. Studio uses isolated memory. Live persistence and multi-server contention still require testing in a private published environment. No live release is part of this change.

Start with [attributes](attributes.md), [items](items.md), [inventory](inventory.md), [equipment](equipment.md), [enchantments](enchantments.md), [abilities](abilities.md), [skill trees](skill-trees.md) and [Contracts](contracts.md).

Each level earned grants one global point. Milestones can award extra rewards once when crossed, including when a single XP award crosses multiple levels. Automatic level gains apply only to health and stamina. The server owns XP, purchases, inventory and refunds. The client requests actions using stable identifiers.

## Save boundaries

Keep player level, XP, milestone history, global points, item instances and equipment assignments on the player. Keep purchased nodes with their payment records. Separate active Contracts from retained Contract progress, permanent rewards and passive preferences. Respawning rebuilds all derived stats and grant sources before restoring ability slots.

Persistent saves need schema versioning, session ownership, failure recovery and migration tests. Never replace a failed load with a saved default profile. Studio sample data must stay separate from production data.

## Decisions still open

Balance values, XP sources, milestone contents, refund prices, enchantment prices and attribute coefficients are provisional. Capacity loss from equipment or temporary Charisma is unresolved. A safe interim policy is to count permanent progression only and never automatically cancel Contracts. No real currency charges during prototyping.
