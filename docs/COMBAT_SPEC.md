# Combat Specification v0.2
## Approved
Seven canonical damage types and armor routing:
| Damage type | Armor |
| --- | --- |
| MELEE_PHYSICAL | Physical |
| RANGE_PHYSICAL | Physical |
| MAGE_FLAME | Mage |
| MAGE_FROST | Mage |
| MAGE_NATURE | Mage |
| MAGE_DARK | Mage |
| MAGE_HOLY | Mage |

Thunder, Wind, Wood, Steam and Poison are MAGE_NATURE subtypes for presentation/skill behavior only, sharing Nature resistance and Mage armor. No independent subtype resistance or armor.
Armor has exactly two categories: Physical and Mage. For a damage event use the target's resistance for its damage type and corresponding armor level.
FinalDamage = BaseDamage * (1 - Resistance) / (1 + 0.06 * ArmorLevel)
Resistance is a fraction (20% = 0.2). Example: Dream Slime deals 100 MAGE_NATURE; target Nature resistance 0.2, Mage armor 5 => 80/1.3 = 61.5384615385. Total reduction 38.4615%. Armor grants linear effective HP growth, not six percentage points of damage reduction per level.
Use a common calculator for all combatants; gameplay calculations may be hidden from players.
## Proposed (owner approval before implementation)
Nonnegative finite base damage; nonnegative integer armor; resistance range [0,1] including immunity, negative resistance deferred; invalid input rejected; missing resistance defaults to zero; float internal damage and HP; display rounding only. No critical hits, armor penetration or mixed-element events in MVP. No arbitrary armor maximum. Physical melee and ranged resistances separate; confirm equipment stacking policy. Debug logs expose raw damage, selected resistance, armor and result.
## Test vectors
Base/resistance/armor/result: 100/0/0/100; 100/.2/0/80; 100/0/5/76.9230769231; 100/.2/5/61.5384615385; 100/.2/50/20; 100/1/5/0 (Proposed immunity); 0/.2/5/0. Compare floats with tolerance (Proposed 1e-5). Verify all seven routes, five Nature subtypes, wrong armor isolation and invalid inputs.
