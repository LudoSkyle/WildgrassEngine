This page covers the `rules` config: one setting that gives your game the rules of a generation of the main games, from the fourth to the ninth, and the rules it holds, to set one by one.

> **Example:** your game wants to play as the fifth generation did: critical hits that double the damage, confusion that hurts one time in two, experience shared among those that fought, a shiny Pokémon once in 8192. One line of `res://config/rules.json` does it.

## Principle

- **`generation`** is 4 to 9. The fields that changed from a generation to the next take its values, in the `battle`, `party`, `encounters` and `rules` configs.
- **Left out, or `0`**, nothing changes: the engine keeps its own mix of rules.
- **A generation's last main games decide**: HeartGold and SoulSilver, Black 2 and White 2, Omega Ruby and Alpha Sapphire, Ultra Sun and Ultra Moon, Sword and Shield, Scarlet and Violet.
- **What wins, field by field**: the defaults, the generation, what a Studio project gives, then your own file. A field you set always beats the generation.
- The setting is read once, as the game starts. It is not saved.

**What it does not change:** your data. Types, powers, PP, base stats and learnsets are your own files: a fifth-generation game removes the Fairy type there. Nor does it add or remove a mechanic: Mega Evolution stays on if your game has its stones.

## Where things go

| What | Where | Format |
|---|---|---|
| The generation and the rules below | `res://config/rules.json` or `.tres` | `WgRulesConfig` |
| A battle's numbers | `res://config/battle.json` or `.tres` | `WgBattleConfig`, see [Tune battles](Tune-battles) |

## Steps

1. **Choose the generation.** Create `res://config/rules.json`:

   ```json
   {"generation": 5}
   ```

   Another number is logged on the `config` channel, and read as `0`.
2. **Change one rule.** Set its field, in the config that holds it. For critical hits at ×1.75, in `res://config/battle.json`:

   ```json
   {"critical_factor": 1.75}
   ```

3. **Keep one of the engine's rules.** A `.tres` does not hold a field left at its default, so it can't ask for it over the generation. Name the field in `keep`, as `config.field`:

   ```json
   {"generation": 5, "keep": ["battle.critical_factor"]}
   ```

## What each generation gives

"≤5" means the fourth and the fifth. A generation not listed keeps the engine's own value.

**The `battle` config**

| Field | Engine's own | By generation |
|---|---|---|
| `critical_rates` | 1/24, 1/8, 1/2, always | ≤5: 1/16, 1/8, 1/4, 1/3, 1/2; 6: 1/16, 1/8, 1/2, always; 7+: the engine's |
| `critical_factor` | `1.5` | ≤5: `2.0`; 6+: `1.5` |
| `paralysis_speed` | `0.25` | ≤6: `0.25`; 7+: `0.5` |
| `burn_fraction` | `8` | ≤6: `8`; 7+: `16` |
| `sleep_min`, `sleep_max` | `2`, `4` | 4: `2`, `5`; 5+: `2`, `4` |
| `confusion_chance` | `33` | ≤6: `50`; 7+: `33` |
| `multi_hit_counts` | 35, 35, 15, 15 % | 4: 37.5, 37.5, 12.5, 12.5 %; 5+: the engine's |
| `bind_part` | `8` | ≤5: `16`; 6+: `8` |
| `binding_band_part` | `6` | 5: `8`; 6+: `6` |
| `bind_turns` | `[4, 5]` | 4: `[2, 3, 4, 5]`; 5+: `[4, 5]` |
| `grip_claw_turns` | `7` | 4: `5`; 5+: `7` |
| `terrain_boost` | `1.3` | ≤7: `1.5`; 8+: `1.3` |
| `kings_shield_attack` | `-1` | ≤7: `-2`; 8+: `-1` |
| `catch_status_rates` | asleep or frozen ×2.5 | 4: ×2; 5+: ×2.5 |
| `critical_capture_counts`, `critical_capture_factors` | from 31 species caught | 4: none; 5+: the engine's |
| `ev_item_bonus` | `4` | ≤6: `4`; 7+: `8` |

**The other configs**

| Field | Engine's own | By generation |
|---|---|---|
| `party`: `poison_steps` | `4` | 4: `4`; 5+: `0`, no poison on the map |
| `encounters`: `shiny_rate` | `4096` | ≤5: `8192`; 6+: `4096` |
| `encounters`: `radar_rates` | `[28, 48, 68, 88]` | ≤5: `[28, 48, 68, 88]`; 6 and 7: `[23, 43, 63, 83]`; 8+: `[53, 63, 73, 83]` |
| `encounters`: `radar_shiny_from` | `8200` | ≤5: `8200`, 1 in 200 at a chain of 40; 6+: `8100`, 1 in 100. From 8, right at 40 only: the chance before is not published, the sixth's stands for it |

**The `rules` config**

| Field | Default | Meaning | By generation |
|---|---|---|---|
| `scaled_experience` | `false` | experience scaled by both levels; the `battle` config's `scaled_experience_flag` turns it on too | 5, 7+: `true`; 4, 6: `false` |
| `trainer_experience` | `1.5` | times this for a trainer's Pokémon | ≤6: `1.5`; 7+: `1.0` |
| `experience_sharing` | `"party"` | who gains (below) | ≤5: `"split"`; 6, 7: `"with_item"`; 8+: `"always"` |
| `caught_experience` | `true` | a Pokémon caught gives experience and EVs | ≤5: `false`; 6+: `true` |
| `friendship_experience` | `1.2` | times this over 200 of friendship | ≤5: `1.0`; 6+: `1.2` |
| `evolution_experience` | `1.2` | times this past the level it evolves at | ≤5: `1.0`; 6+: `1.2` |
| `shiny_rate` | `4096` | shiny once in this many, but in the wild | ≤5: `8192`; 6+: `4096` |
| `destiny_knot_values` | `5` | the values a Destiny Knot passes; `0`: it changes nothing | ≤5: `0`; 6+: `5` |
| `everstone_chance` | `100` | the chance in 100 an Everstone passes its nature | 4: `50`; 5+: `100` |
| `hidden_ability_with_ditto` | `true` | a hidden ability is passed with Ditto too | 5: `false`; 6+: `true` |
| `egg_ball` | `"either"` | `"either"` the mother's, or in one species either parent's; `"mother"` a mother's only; `"poke_ball"` | ≤5: `"poke_ball"`; 6: `"mother"`; 7+: `"either"` |

**The `rules` config, in battle.** A generation before an ability or an item appeared keeps the engine's own value.

| Field | Default | Meaning | By generation |
|---|---|---|---|
| `electric_paralysis_immunity` | `true` | Electric types can't be paralysed | ≤5: `false`; 6+: `true` |
| `grass_powder_immunity` | `true` | powder moves, Effect Spore and Rage Powder do nothing to Grass types | ≤5: `false`; 6+: `true` |
| `ghosts_escape` | `true` | nothing holds a Ghost type in, and it always runs away | ≤5: `false`; 6+: `true` |
| `ability_weather_ends` | `true` | the weather an ability brings ends, as a move's; `false`: it never does | ≤5: `false`; 6+: `true` |
| `gem_factor` | `1.3` | a gem's move, times this | 5: `1.5`; 6+: `1.3` |
| `soul_dew_stats` | `false` | Soul Dew: Latios's and Latias's special stats ×1.5; `false`: Latios's Dragon and Psychic moves ×1.2 | ≤6: `true`; 7+: `false` |
| `flavor_berry_part` | `3` | Figy, Wiki, Mago, Aguav and Iapapa Berry give the max HP over this | ≤6: `8`; 7: `2`; 8+: `3` |
| `flavor_berry_at` | `0.25` | they are eaten at this share of the max HP | ≤6: `0.5`; 7+: `0.25` |
| `snow_warning_snow` | `false` | Snow Warning brings snow; `false`: hail | ≤8: `false`; 9: `true` |
| `protean_once` | `false` | Protean and Libero act once each time their Pokémon comes in | ≤8: `false`; 9: `true` |
| `battle_bond_stats` | `false` | Battle Bond gives Attack, Special Attack and Speed +1, once a battle; `false`: the form | ≤8: `false`; 9: `true` |
| `entry_stage_each_time` | `false` | Intrepid Sword and Dauntless Shield act each time; `false`: once a battle | 8: `true`; 9: `false` |
| `transistor_factor` | `1.3` | Transistor's Electric moves, times this | 8: `1.5`; 9: `1.3` |
| `disguise_hurts` | `true` | a Disguise broken takes 1/8 of the max HP | 7: `false`; 8+: `true` |
| `moody_accuracy` | `true` | Moody draws accuracy and evasion too | ≤7: `true`; 8+: `false` |
| `intimidate_kept_out` | `true` | Inner Focus, Oblivious, Own Tempo and Scrappy keep Intimidate out | ≤7: `false`; 8+: `true` |
| `rattled_by_intimidate` | `true` | Rattled gains Speed from Intimidate | ≤7: `false`; 8+: `true` |
| `gale_wings_full_hp` | `true` | Gale Wings acts at full HP only | 6: `false`; 7+: `true` |
| `prankster_dark_immunity` | `true` | Prankster's status moves do nothing to Dark types | ≤6: `false`; 7+: `true` |
| `parental_bond_factor` | `0.25` | Parental Bond's second blow, times this | 6: `0.5`; 7+: `0.25` |

**The `rules` config, the balls** (what each needs: [Make an item work in battle](Make-an-item-work-in-battle)).

| Field | Default | Meaning | By generation |
|---|---|---|---|
| `net_ball_rate`, `repeat_ball_rate` | `3.0` | the Net Ball's rate, the Repeat Ball's | ≤6: `3.0`; 7+: `3.5` |
| `dusk_ball_rate` | `3.5` | the Dusk Ball's | ≤6: `3.5`; 7+: `3.0` |
| `lure_ball_rate` | `3.0` | the Lure Ball's | 7: `5.0`; others: `3.0` |
| `quick_ball_rate` | `5.0` | the Quick Ball's | 4: `4.0`; 5+: `5.0` |
| `dream_ball_rate` | `4.0` | the Dream Ball's on one asleep | 5 to 7: `1.0`; 8+: `4.0` |
| `timer_ball_step` | 1229/4096, about `0.3` | the Timer Ball's, more each turn, up to ×4 | 4: `0.1`; 5+: the engine's |
| `heavy_ball_weights`, `heavy_ball_added` | `[0, 204.8, 307.2, 409.6]`, `[-20, 20, 30, 40]` | from each weight in kg, what the Heavy Ball adds to the species' rate | ≤6: the engine's; 7+: `[0, 100, 200, 300]`, `[-20, 0, 20, 30]` |

**Who gains experience** (`experience_sharing`):

| Value | Who |
|---|---|
| `"party"` | the engine's own: the whole party, less without the Exp. Share in the bag |
| `"split"` | those that met the foe share it, half of it going to the holders of an Exp. Share |
| `"with_item"` | each that met the foe, all of it; the others half, with the Exp. Share in the bag |
| `"always"` | the same, without the item; the message is `wg.battle.gained.team`, which names no Exp. Share: give it your words ([Translate your game](Translate-your-game)), as Studio has no line for it |

While the `battle` config's `hard_experience_flag` is on, it wins over this field.

## A Studio project

Studio says no generation, so an import leaves it empty: add `res://config/rules.json` yourself. Studio's switches 50 (scaled experience) and 40 (strict sharing) still work in any generation.

The engine gives six of Studio's moves their ninth-generation values: Recover, Soft-Boiled, Milk Drink and Slack Off (5 PP), Luster Purge and Mist Ball (power 95). In a game of an earlier generation, they keep Studio's (10 PP, power 70). **Set the generation before you import**: an import writes the values into `res://moves/`. If you already imported, import the data again or change those six files.

## In code

`Wildgrass.battles.rules()` is the `WgRulesConfig`; in a battle, `battle.rules`. Read the field, not the generation, so that a game may set each rule alone:

```gdscript
if Wildgrass.battles.rules().caught_experience:
	print("a catch gives experience")
```

## See also

- [Tune battles](Tune-battles): every field of the `battle` config.
- [Run a day care](Run-a-day-care): the eggs.
- [Configure the engine](Configure-the-engine): the config files and which one wins.
