# Items and upgrades

[Inventory](inventory.md) · [Equipment](equipment.md) · [Enchantments](enchantments.md)

A definition owns the stable ID, display name, category, slot, base stats, predetermined per-level upgrade bonuses, ability grants, set membership and optional restrictions. A copy owns an instance ID, rarity, level, enchantments, favorite and lock flags. The same definition may drop at different rarities. Equipment copies remain independent.

| Rarity | Example base bonus | Upgrade cap | Enchantment slots |
|---|---:|---:|---:|
| Common | 0% | 3 | 0 |
| Uncommon | 10% | 5 | 1 |
| Rare | 20% | 7 | 1 |
| Epic | 35% | 10 | 2 |
| Legendary | 50% | 12 | 3 |
| Mythic | 75% | 15 | 4 |
| Unique | 100% | 20 | 5 |

Only tier names and progression rules are settled. Numbers are provisional. Rarity scales original base stats without rolling new stats. Upgrades always succeed when eligible. Each level can grant several predetermined stats. No durability or repairs.

For each stat retain the base, rarity increase, cumulative upgrade contribution and each enchantment. Show the total and its sources. For example, Health +20 (10 + 10) could include +5 from rarity and +5 from Vitality I. Percentages must have explicit units.
