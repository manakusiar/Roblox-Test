# Character attributes

[Progression](progression.md) · [Equipment](equipment.md) · [Abilities](abilities.md)

Every character starts with the same Strength, Dexterity, Charisma, Vitality and Endurance. Players earn attributes along paths in [skill trees](skill-trees.md). There is no manual attribute allocation. Only maximum health and stamina grow automatically on level-up. Vitality influences health and Endurance influences stamina. Charisma contributes to Contract capacity, Contract leveling and future social interactions.

Keep base values, level gains, equipment, sets, nodes, Contract drawbacks and timed effects independently removable. Compute derived values after their inputs. Recalculating a maximum must not heal a wounded character or refill spent stamina. Clamp current values when a maximum falls.

Health uses the Humanoid. Stamina is a separate resource. Future resources and attributes should be defined centrally. Costs, regeneration, starting numbers and coefficients are provisional. Individual abilities choose the attributes and properties they scale with. NPCs without player stats retain their base values.
