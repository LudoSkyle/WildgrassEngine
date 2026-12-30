This page covers the battles' settings: every field of the `battle` config, the sounds and musics a battle plays, and the battle screen, its bars and its transition, to change or replace.

> **Example:** your game wants the newer games' numbers: critical hits at 1 in 24, paralysis halving speed, a burn's damage at 1/16. Three lines of `res://config/battle.json` do it, without touching a script.

## Principle

- The **`battle` config** (`WgBattleConfig`) holds every number of the formulas and the rules around a battle. Where the main games use another value, the tables give it as "newer". To take all the numbers of a generation at once, see [Choose a generation's rules](Choose-a-generation).
- The **sounds** are roles of the `audio` config, silent until named.
- The **screens** are `battle` (`WgBattleScreen`) and `battle_transition` (`WgBattleTransition`); a game points their settings to its own scenes.

## Where things go

| What | Where | Format |
|---|---|---|
| The rules and numbers | `res://config/battle.json` or `.tres` | `WgBattleConfig` |
| The sounds | `res://config/audio.json` | roles (below) |
| Your battle screen | any scene; setting *wildgrass/screens/battle* | a scene whose root extends `WgBattleScreen` |
| Your transition | any scene; setting *wildgrass/screens/battle_transition* | a scene whose root extends `WgBattleTransition` |
| A map's background | the map's `battle_background` | `Texture2D`, 320×240 |
| A Pokémon's pictures | its species form's `front` and `back` pictures | see [Add a Pokémon](Add-a-Pokemon) |

## Steps

1. **Change a number.** Create `res://config/battle.json` with only the fields you change:

   ```json
   {
   	"paralysis_speed": 0.5,
   	"burn_fraction": 16,
   	"fast_action": "fast_forward"
   }
   ```

   An unknown key or a wrong value is reported in the log, channel `config`, and the default is kept. See [Configure the engine](Configure-the-engine).
2. **Name the sounds** in `res://config/audio.json` (see [Play music and sounds](Play-music-and-sounds)).
3. **Restyle the screen.** In the FileSystem dock, right-click `addons/wildgrass/battle/battle_screen.tscn`, *New Inherited Scene*, change its look, save it as `res://screens/battle.tscn`, and set the project setting *wildgrass/screens/battle* to it (see [Replace a screen](Replace-a-screen)).

## The `battle` config

**Damage**

| Field | Default | Meaning |
|---|---|---|
| `random_min`, `random_max` | `85`, `100` | the random factor, in percent |
| `stab` | `1.5` | same-type attack bonus |
| `critical_rates` | `[0, 4167, 12500, 50000, 100000]` | a critical hit's chance by stage, out of 100 000 (the reference: 6250, 12 500, 50 000, 100 000) |
| `critical_factor` | `1.5` | a critical hit's damage factor |
| `spread_factor` | `0.75` | in a double, a move that hits several deals this share to each |

**Statuses**

| Field | Default | Meaning |
|---|---|---|
| `paralysis_speed` | `0.25` | a paralysed Pokémon's speed factor (newer: 0.5) |
| `paralysis_chance` | `25` | percent chance it cannot act |
| `poison_fraction`, `burn_fraction` | `8`, `8` | max HP / this lost each turn (newer burn: 16) |
| `toxic_fraction` | `16` | Toxic: max HP × n / this, n growing |
| `burn_damage` | `0.5` | a burnt Pokémon's physical damage factor |
| `sleep_min`, `sleep_max` | `2`, `4` | sleep's count: asleep 1 to 3 turns (the reference: `2`, `5`, 1 to 4) |
| `thaw_chance` | `20` | percent chance to thaw at each try |
| `confusion_min`, `confusion_max` | `2`, `5` | confusion's turns |
| `confusion_chance` | `33` | percent chance to hurt itself (the reference: 50) |
| `confusion_power` | `40` | the power of that blow |

**Running away**

| Field | Default | Meaning |
|---|---|---|
| `flee_speed`, `flee_try` | `32`, `30` | it works if `rand(256) < speed × flee_speed / (foe's speed / 4) + flee_try × tries` |
| `no_escape_flag` | empty | a story flag that forbids running; cleared after the battle |

**Results**

| Field | Default | Meaning |
|---|---|---|
| `result_flags` | none | a story flag for each result (`won`, `lost`, `fled`, `caught`, `blown_away`, `foe_fled`): once a battle is played, its result's flag is on, the others off |

An event's list can then branch on how its battle ended:

```json
{"result_flags": {"won": "beat_rival", "lost": "lost_to_rival"}}
```

**An ally in the wild**

| Field | Default | Meaning |
|---|---|---|
| `wild_ally_variable`, `wild_ally_format` | empty, `%d` | a story value naming the trainer who walks with the player: its value `n` names the trainer `wild_ally_format % n` (0: none). While it names one, every wild encounter brings two Pokémon, fought two at a time with the trainer beside the player (see [Start a wild battle](Start-a-wild-battle)) |
| `wild_second_ally_variable` | empty | a story value naming a second trainer the same way: while it names one, every wild encounter brings three Pokémon, fought three at a time with the trainers named beside the player |

**Experience**

| Field | Default | Meaning |
|---|---|---|
| `no_experience_flag` | empty | a story flag: no experience at all |
| `scaled_experience_flag` | empty | a story flag: experience scaled by the levels |
| `hard_experience_flag` | empty | a story flag: only those that fought, or hold the Exp. Share, gain |
| `exp_share_item` | `exp_share` | in the bag, the whole party gains; held, its holder does |
| `lucky_items` | `["lucky_egg"]` | held, ×1.5 experience |
| `friendship_levels` | `[5, 4, 3]` | friendship gained at a level: under 100, under 200, above |
| `friendship_items` | `{"soothe_bell": 1.5}` | that, times this for the item it holds, rounded down |
| `friendship_balls` | `{"luxury_ball": 1}` | then, if any is gained, plus this for the ball it was caught in |
| `ev_doubling_items` | `["macho_brace"]` | held, EVs ×2 |
| `ev_items`, `ev_item_bonus` | the Power items → their stat; `4` | held, this many EVs more in that stat |

A formula of your own goes in the filter hook `battle_experience(shares, battle, foe)`, run once for each foe knocked out, or caught (then `battle.caught` is `foe`). `shares` holds a `[receiver, amount, boosted]` for each Pokémon that gains: a `WgBattler`, its experience by the engine's formula, and whether its line says "a boosted amount". Return them changed, fewer or more; an amount of 0 gives nothing and says nothing. The lines, the gauges, the levels and the moves learnt follow. The EVs do not change.

```gdscript
Wildgrass.hooks.add(&"battle_experience", &"my_game", _half_at_30)


## Half as much from level 30.
func _half_at_30(shares: Array, _battle: WgBattle, _foe: WgBattler) -> Array:
	for share: Array in shares:
		if share[0].level >= 30:
			share[1] = share[1] / 2
	return shares
```

With `no_experience_flag` on, the hook is not run.

**Losing**

| Field | Default | Meaning |
|---|---|---|
| `payout` | `[8, 16, 24, 36, 48, 64, 80, 100, 120]` | money lost: `payout[badges] × the party's highest level`, the badges the trainer's (see [Give badges](Give-badges)) |
| `return_map_variable`, `return_x_variable`, `return_y_variable` | empty | story values: the map's number and the cell a defeat sends to |
| `defeat_common_event` | `0` | the common event started there; 0: none |

Before the player is sent back, the run hook `blacked_out` (given the battle) lets your systems end what the player was doing; the ride gets it off its bike ([Hook into the engine](Hook-into-the-engine)).

**Trainers**

| Field | Default | Meaning |
|---|---|---|
| `prize_items` | `["amulet_coin", "luck_incense"]` | held, the money won ×2 |
| `ai_levels` | 8 lists, level 0 (empty) to 7 | what each AI level sees and may do: `power`, `effectiveness`, `kind`, `switch`, `items`, `heal`, `read_moves`, `mega` (see [Add a trainer](Add-a-trainer)) |
| `mega_moves` | `{"rayquaza": {"move": "dragon_ascent", "form": 30}}` | a species that Mega Evolves with no stone: the move it must know and its Mega form |
| `ai_heal_threshold` | `0.1` | the share of its HP at or under which the AI uses an HP item |
| `ai_boost_items` | the X items, `dire_hit`, `guard_spec` | the boosts the AI may use from its trainer's bag |
| `ai_heal_items` | `full_restore`, `hyper_potion` … `potion`, `sitrus_berry`, `oran_berry` (14) | the HP items it may use; each weighs twice the share of its max HP it gives back, against its moves |
| `ai_cure_items` | by status (`poison`, `burn`, `paralysis`, `freeze`, `sleep`): its cure, `full_heal`, its berry, `lum_berry`… | the cures it may use; `poison` serves `toxic` too |

**Catching** (see [Make an item work in battle](Make-an-item-work-in-battle))

| Field | Default | Meaning |
|---|---|---|
| `catch_status_rates` | sleep, freeze 2.5; poison, toxic, paralysis, burn 1.5 | the status factor; a status of your own: add its id, else 1 |
| `ultra_beasts` | the eleven Ultra Beasts | caught at 0.1, at 5 by a `beast` ball |
| `critical_capture_counts`, `critical_capture_factors` | `[31, 151, 301, 451, 601]`, `[0.5, 1.0, 1.5, 2.0, 2.5]` | the critical capture's factor by species caught |
| `no_catch_flag` | empty | a story flag that blocks every ball |
| `blocked_ball_lost` | `false` | a blocked ball is lost |
| `cave_condition`, `surfing_condition`, `night_condition` | empty, empty, `time:night` | story conditions the balls' rules read |
| `nickname_question` | `true` | ask a nickname for a caught Pokémon |

**Screen**

| Field | Default | Meaning |
|---|---|---|
| `fast_action` | empty | an input action held to play the screen faster |
| `bars_action` | `ui_focus_prev` | on the menu: hides the box to show the player's bars, and back |
| `mega_action` | `ui_focus_prev` | on the moves: asks the chosen Pokémon to Mega Evolve with its move, and back; the buzzer when it may not |
| `description_action` | `ui_focus_next` | on the moves: shows the chosen move's description over the player's bars, and back; on the menu: shows the last item used, which Confirm or the key again uses |
| `transition_variable` | empty | a story value holding the id of the transition into a battle; empty: the battle's own (`setup.transition`, 0) |
| `trainer_return` | `{"x": 0, "y": 0}` | where a trainer's picture comes back at the end of its battle, before its last words: its feet's middle on the 320×240 screen (`{"x": 242, "y": 108}`: over the foe's place); two or three stand side by side around it; `(0, 0)`: where it stood for its challenge |
| `background_kept_condition` | empty | a story condition keeping the background an event chose (`WgEventBattleBackground`) across a warp; empty: a warp forgets it |
| `no_ball_flag` | empty | a story flag sending a trainer's first Pokémon out without a ball, gliding in from the right as a follower would; read and cleared as a trainer's battle starts, a wild one leaving it; empty: none |
| `player_picture` | empty | the player's picture from behind on the battle screen, its frames one under the other, each as wide as high (the first standing, the next its throw): a texture's path or a picture's file; the battle's own (`setup.player_picture`) comes first, and the `battle_player_picture` hook may give another (see [Hook into the engine](Hook-into-the-engine)); empty: none |
| `substitute_front`, `substitute_back` | empty | a doll's pictures (Substitute) in its Pokémon's place, a foe's from the front, the player's side's from behind: a texture's path or a picture's file; empty: the Pokémon's own, the words said all the same. Studio's are its project's `pokedex/pokefront/substitute.png` and `pokeback/substitute.png`, which the data import copies into the game; the battle's own (`setup.substitute_front`, `_back`) come first |
| `fast_factor` | `4.0` | how much faster |
| `message_seconds` | `2.0` | a message goes on by itself after this |

**Struggle and moves** (see [Write a move effect](Write-a-move-effect))

| Field | Default | Meaning |
|---|---|---|
| `struggle_recoil` | `4` | Struggle: max HP / this lost |
| `multi_hit_counts` | 2 and 3 seven times each, 4 and 5 three times | `multi_hit`'s blows, one drawn (the reference: `[2, 2, 2, 3, 3, 5, 4, 3]`) |
| `recoil_factors`, `recoil_factor` | by move; `4.0` | `recoil`: damage / this lost |
| `drain_factors`, `drain_factor` | by move; `2.0` | `absorb`: damage / this healed |
| `fixed_damages` | `{"sonic_boom": 20, "dragon_rage": 40}` | `fixed_damage` by move |
| `ohko_chance` | `30` | a one-hit KO's chance: level difference + this |
| `fang_apart` | `true` | a fang's status and flinch drawn apart (the reference: `false`, one draw, then one of the two) |
| `charge_stages` | `{"skull_bash": {"defense": 1}}` | a two-turn move's stages on its first turn |
| `out_of_reach_moves` | Dig, Fly, Bounce, Dive, Phantom Force, Shadow Force | the moves that hide their user, each with those still reaching it |
| `fling_statuses` | Flame Orb: burn; Toxic Orb: toxic; Poison Barb: poison; Light Ball: paralysis; King's Rock and Razor Fang: flinch | the status an item thrown by Fling gives, with every rule of the statuses |
| `secret_power_effects` | regular ground and building: paralysis; grass: sleep; desert: accuracy −1; cave: flinch; water: Attack −1; shallow water: Speed −1; snow and icy cave: freeze; volcanic: burn; … each terrain's | Secret Power's effect by the battle's place: `{"status": …}` or `{"stat": …, "stages": …}`; a place not there keeps the move off |
| `pickup_items` | empty: the engine's (`pickup_items.gd`) | Pickup's finds by place (`grass`, `cave`, `water`, `common`), each eleven rows (a tenth of the highest level each) of ten items |
| `camouflage_types` | regular ground and building: Normal; grass: Grass; desert and shallow water: Ground; cave: Rock; water: Water; snow and icy cave: Ice; volcanic: Fire; burial: Ghost; soaring: Flying; space: Dragon; … each terrain's | Camouflage's type by the battle's place; a place not there keeps the move off |
| `one_species_moves` | Dark Void: `darkrai`; Hyperspace Fury: `hoopa/1`; Techno Blast: `genesect`; Aura Wheel: `morpeko` | the moves only a species (and form, after `/`) may use; another fails |
| `form_moves` | Water Shuriken: `greninja/1`, `power` 20 and `blows` 3; Raging Bull: `tauros/1` to `tauros/3`, `type` `fighting`, `fire`, `water`; Aura Wheel: `morpeko/1`, `type` `dark` | what a move becomes (`power`, `blows`, `type`: read by these moves) from a species and form (or a species alone, any other form) |
| `mask_types` | Wellspring, Hearthflame and Cornerstone Mask: `water`, `fire`, `rock` | the type a held mask gives Ivy Cudgel |
| `out_of_reach_doubled` | Earthquake and Magnitude on Dig, Gust and Twister on Fly and Bounce, Surf and Whirlpool on Dive | the moves dealing twice their damage to a Pokémon hidden by each |
| `reaching_procedures` | `weather`, `terrain`, … | procedures that reach a hidden Pokémon |
| `rampage_turns` | `[2, 3]` | Outrage's turns |
| `future_turns` | `3` | Future Sight hits this many turns on, counting its own |
| `protect_divisor`, `protect_row_most` | `3.0`, `6` | Protect in a row: 1 in this to the row's power |
| `spiky_shield_part` | `8` | Spiky Shield: max HP / this |
| `kings_shield_attack` | `-1` | King's Shield: Attack stages |
| `spite_pp` | `4` | the PP Spite cuts from its target's last move, at most those left |
| `encore_turns` | `3` | Encore's turns, the one it is used counted |
| `encore_excluded` | Encore, Mimic, Mirror Move, Sketch, Struggle, Transform | the moves Encore never has its target use again (the reference's list) |
| `bind_turns`, `bind_part` | `[4, 5]`, `8` | binding's turns, max HP / this each turn |
| `binding_band_part`, `grip_claw_turns` | `6`, `7` | its user holding a Binding Band: max HP / this each turn; a Grip Claw: bound this many turns (the reference: `bind_part`, `bind_turns`) |
| `free_switch_items` | `["shed_shell"]` | held items that let their holder switch out though held, not run away (the reference: none) |
| `protect_lifting` | Phantom Force, Shadow Force, Hyperspace Fury | moves that lift their target's protection for the rest of the turn once they hit (the reference: none) |
| `ally_only_moves` | Aromatic Mist, Hold Hands | moves that fail with no ally next to their user (the reference: aimed at the foe in a single battle) |
| `wall_turns`, `light_clay_turns`, `wall_factor`, `double_wall_factor` | `5`, `8`, `0.5`, `2/3` | Reflect and Light Screen; their factor in a double battle (and a triple, Aurora Veil's but) |
| `sport_turns`, `sport_factor` | `5`, `1/3` (`0.5`) | Mud Sport and Water Sport |
| `weather_turns`, `weather_rock_turns` | `5`, `8` | the weather's turns, with its rock held |
| `terrain_turns`, `terrain_extender_turns`, `terrain_boost` | `5`, `8`, `1.3` (`1.5`) | the terrain |
| `heal_weather_part`, `heal_weather_sun_part`, `heal_weather_other_part` | `{"x": 1, "y": 2}` (1/2), `{"x": 2, "y": 3}`, `{"x": 1, "y": 4}` | Moonlight's part of max HP: no weather, sun, another |
| `held_for_good`, `held_by_species` | the Exp. Share, Lucky Egg, Amulet Coin, letters and mail; Griseous Orb, Griseous Core, Adamant Crystal, Lustrous Globe, the Paradox Pokémon's Booster Energy and the like, by species | items no move takes or gives |
| `plate_types`, `memory_types`, `drive_types` | the main games' plates, memories and drives | the type each gives Judgment and Multitype, Multi-Attack and RKS System, Techno Blast |
| `calling` | a `WgCallingConfig` | the moves calling another: `metronome_excluded`, `assist_excluded`, `sleep_talk_excluded`, `me_first_excluded`, `copycat_excluded`, `mimic_excluded` (the moves each never calls or copies, the reference's lists), `sketch_excluded` (the moves Sketch never copies: Chatter, Struggle, as the main games), `instruct_excluded` (the moves Instruct does not have used again, with those of the `charge` or `recharge` flag), `nature_power_moves` (Nature Power's move by the battle's place: Tri Attack on plain ground and in a building, Energy Ball in grass, Thunderbolt on Electric Terrain…; a place not there fails) |

## The Nuzlocke mode

The `nuzlocke` config (`WgNuzlockeConfig`, `config/nuzlocke.json`) turns it on by a story flag; `WgNuzlockeService` (`Wildgrass.nuzlocke`) plays it. While it is on:
- a Pokémon knocked out at a battle's end leaves the party for the graveyard (`Wildgrass.nuzlocke.graveyard`), its held item back in the bag;
- the first wild battle in a zone locks it: a ball there is refused (`wg.bag.catch_locked`);
- a fainted Pokémon is not revived in a battle;
- a battle that may be lost is a blackout all the same.

The zone is the last one entered that shows its banner, so a house without one keeps its town's. The locks and the graveyard are saved with the game.

The graveyard keeps the first buried first, each battle's in the party's order. The screen `graveyard` (`WgGraveyardScreen`) parades them as the reference's Hall of Fame does: on a black background, each one's front picture in grey under a window "In memory of: {name}" (`wg.graveyard.memory` before the name), sliding in from the right in 1 second, staying 2, sliding out to the left as the next comes; the last one gone, a second, and it closes by itself, keys waiting meanwhile. The Hall of Fame shows it between its team and its champion (see [Enter the Hall of Fame](Enter-the-Hall-of-Fame)); a script shows it with `await show_graveyard()`, code with `Wildgrass.screens.open(&"graveyard")`; with the mode off or nobody buried it closes at once. Its steps and places are the screen's exports (`slide`, `stay`, `last_stay`, `picture_y`, `picture_right`…). The engine's scene draws a plain window; Studio's look (`wildgrass/screens/graveyard` set to `res://addons/wildgrass/studio/look/studio_graveyard_screen.tscn`) draws the Hall of Fame's `hall_of_fame/black_background` and `hall_of_fame/text_window`.

| Field | Default | |
|---|---|---|
| `on_flag` | `""` | the story flag turning the mode on; empty: never |
| `defeat_allowed_flag` | `""` | on, a battle that may be lost may be lost |
| `duplicates_free` | `false` | a species caught before does not lock its zone, unless caught again |

In a Studio project they are switch 16 and switch 46.

## The `safari` config

`res://config/safari.json` or `.tres`, a `WgSafariConfig`: the Safari battles (see [Start a wild battle](Start-a-wild-battle#a-safari-battle)) and the visits (see [Set up a Safari Zone](Set-up-a-Safari-Zone)).

| Field | Default | Meaning |
|---|---|---|
| `ball` | `safari_ball` | the item thrown, from the bag |
| `side_effect_chance` | `0.9` | how often Bait also makes the Pokémon readier to flee, and Mud also makes it harder to catch: 0 to 1 |
| `bait_picture`, `mud_picture` | empty | what flies, its frames one under the other, each as wide as high: a texture's path or a picture's file; empty: a plain round shape. The battle's own (`setup.bait_picture`, `mud_picture`) come first |
| `balls` | `30` | the Safari Balls a visit gives |
| `steps` | `500` | the steps it lasts; `0`: no limit |
| `exit_map`, `exit_cell` | empty, `{"x": 0, "y": 0}` | where its end sends the player: a map's id and a cell of it; empty: they stay |
| `end_text` | `wg.safari.over` | what is said as it ends: a text or a translation key; empty: nothing |
| `mode_variable`, `mode_number` | empty, `5` | a story value at that number during a visit, 0 after it. Set there by your own events with no visit, every wild battle is a Safari one, nothing given, counted nor ended. In a Studio project, `variable_50` |

## The sounds

The `audio` config's roles a battle plays:

| Role | When |
|---|---|
| `battle_start` | on the map, before the transition |
| `wild_battle` | the battle music, unless an event chose one (`WgEventBattleMusic`) |
| `wild_victory` | the music once the last foe is beaten and the turn is all played (its drains, heals and experience shown), or once caught |
| `trainer_battle` | a trainer's battle music, unless `start_trainer` or the trainer gives one |
| `trainer_victory` | the music once a trainer is beaten, as its picture comes back, unless it has its `won_music` |
| `trainer_eye`, `exclamation` | a trainer that saw the player: its eye music, unless it has its `eye_music`; the sound as it sees |
| `send_out`, `ball_open`, `recall` | a ball thrown, opened, a Pokémon called back |
| `faint` | a Pokémon faints (its cry plays too) |
| `move_effective`, `move_very_effective`, `move_not_very_effective` | a move's hit |
| `stat_rise`, `stat_fall` | a stage up, down |
| `escape` | the player got away |
| `experience_gain`, `level_up` | the experience gauge, a level |
| `caught` | a jingle once caught |
| `ball_bounce`, `ball_shake`, `ball_caught`, `ball_break`, `ball_deflect` | a ball thrown at the foe |
| `ability` | a banner shows (not in the config's roles by default: add it to `sounds`) |
| `cursor`, `confirm`, `cancel`, `buzzer` | the menus |

## The battle screen

`WgBattleScreen` (scene `addons/wildgrass/battle/battle_screen.tscn`, 320×240) plays the battle's events one after the other and asks the player. Opened by `Wildgrass.screens.open(&"battle", {"battle": …, "background": …, "player": …})`; `run()` plays it to its end and returns the result.

Its fields, in the Inspector:

| Group | Field | Default |
|---|---|---|
| Nodes | `background` (a `TextureRect`), `pictures` (four `Sprite2D`: the player's, the foe's, then a double's second of each), `bars` (four `WgBattleBar`, in the same order), `banners` (four `WgBattleBanner`, in the same order: an ability's banner by its Pokémon's place), `item_banners` (four more: a held item's, at the same places, the one shown last over the other), `ball` (a `WgBattleBall`), `player_sprite` (a `Sprite2D`: the player's picture from behind), `fade` (a `ColorRect`: the black the screen opens from, over all), `message`, `speaker` and `speaker_name` (a window and its `Label`: a line's speaker, `[speaker=Name]`, over the box), `prompt`, `menu`, `menu_labels`, `menu_cursor`, `moves_panel`, `move_labels`, `move_cursor`, `move_info`, `targets_panel`, `target_labels` (a double's targets: the foes on top, the player's side below), `target_cursor`, `description` (the move's description: `Name`, `Type`, `Category`, `Power`, `Accuracy`, `Pp` and `Text` labels; none: X gives the buzzer), `last_item` (the last item used: an `Icon` and `Name`, `Count` and `Text` labels; none: X on the menu gives the buzzer), `mega_button` (a `Label` on the moves, shown when the Pokémon may Mega Evolve, dimmed until asked), `rotation_row` and `rotation_labels` (a rotation battle's names above the moves, the left one's, the front's and the right one's `Label`; a click on one shows its moves) | the scene's nodes |
| Texts | `menu_texts` | `wg.battle.menu.fight`, `.bag`, `.pokemon`, `.run` |
| | `safari_menu_texts` | a Safari battle's: `wg.battle.safari.menu.ball`, `.bait`, `.mud`, `wg.battle.menu.run` |
| | `what_will_text`, `pp_text`, `mega_text` | `wg.battle.what_will`, `wg.battle.pp`, `wg.battle.mega.button` |
| | `lost_texts`, `trainer_lost_texts` | a defeat's three lines |
| | `grew_text`, `dex_added_text`, `nickname_text`, `naming_text`, `box_sent_text` | `wg.party.grew`, `wg.battle.dex_added`, `wg.battle.nickname`, `wg.naming.nickname`, `wg.box.sent` |
| | `description_texts`, `category_texts` | the description's words: `wg.summary.type`, `.category`, `.power`, `.accuracy`, `.none`; `wg.summary.physical`, `.special`, `.status` |
| | `nickname_letters` | `12` |
| Look | `sky`, `ground`, `platform` | the colours drawn without a background |
| | `tints` | each status's tint on the picture at its strongest, going and coming back every 4 s |
| | `tint_blend` | off: the picture is multiplied by the tint; on: the tint is blended over it, as far as its alpha (Studio's look, the reference's colours) |
| | `tint_lows` | the share of its strength a status's tint goes back to (1: steady, as Studio's freeze); 0 if not named |
| | `double_anchors`, `double_bars`, `double_banners` | in a double, where each Pokémon stands, its bar and its banner, all the reference's places: the player's bars lie under the box, hidden between messages |
| | `unreachable` | a target out of the move's reach, dimmed |
| | `rotation_back_tint` | a rotation battle's two at the back, their pictures and bars darkened by it (grey 60 %); its three a side stand at the triple's places, the front in the middle |

Each place has two banners, the ability's and the item's: both may show at once, each its own time, the one shown last drawn over the other. A banner is a `WgBattleBanner` (a `Panel`): its `write(battler, what)` shows the Pokémon's ability or item (by default its name over the ability's or the item's, in its `text_label`, `Text`), and its `slide_to(x)` moves it on its way in or out, from the edge of the screen nearer to it. A look of your own extends it to draw it its own way.

The screen opens from black (15 frames for a wild battle, 8 for a trainer's), as the reference's. In a wild battle the foes slide in from the left, black, while the player's picture slides in from the right; then the player's picture leaves to the left, a frame of its throw each 0.1 s, as its first Pokémon is thrown and its words said.

A trainer's battle of transition id 0 opens on the sixth generation's VS, as the reference's; of any other id, as the first games' (below). The VS is the screen's `vs` node, a `WgBattleVs` (a `Control`): over the field from the start, under the box and the trainers' artworks; its band grows from its row 90 in 0.6 s. Each trainer's small artwork (its `artwork_small`) slides in from the left in 0.6 s, stays 0.3 s, and fades in 0.4 s into its big one (`artwork_big`, else its `picture`), in the middle of the screen, two trainers at its thirds; then the challenge. As it sends its first out, its words said meanwhile, its big one goes 40 left in 0.6 s, then off to the right in 0.4 s, fading; the VS fades in 8 frames; then its Pokémon comes out of its ball. At the end it comes back from the right, before its last words, to the same place or to the `battle` config's `trainer_return`. A picture without artworks stands on the box. The engine's VS draws `backdrop` (a colour) and its `band` colour `band_height` high; its members: `seconds` (its clock), `smalls` (the small artworks), `hold(pictures)`, `show_at(seconds)`, `band_at(seconds)` (the band's height factor and alpha). A look of your own extends it to draw it its own way.

A trainer's battle of another transition id opens as the reference's first games: no VS, the screen clears in 15 frames; each trainer's `picture` slides in from 360 to the left to its place, (242, 108), two at (202, 103) and (262, 113), while the player's comes from as far to the right, in 0.8 s; then the challenge. As it sends its first out, its words said meanwhile, its picture goes right off the screen in 0.8 s, then its Pokémon comes out of its ball. At the end it comes back from 160 to the right in 0.5 s.

Each Pokémon goes out of its ball: the player's thrown from the hand in 0.5 s, a foe's lying at its place 0.2 s; the ball opens in 0.1 s and the Pokémon grows out of it in 0.1 s, then cries. Later in the battle, a Pokémon sent out comes out of its ball as its words are said ("Go!", a trainer's "sent out", "dragged out"), its bar shown at once. A Pokémon called back goes back into its ball as its words are said ("come back", a trainer's "withdrew"): its bar goes at once; 0.2 s later `recall` sounds and its own ball opens at its place in 0.1 s, then the Pokémon shrinks into it in 0.1 s. Beside an ally, the ally's picture (its trainer's `picture`, cut in frames as the player's) stands at (118, 188), the screen's `ally_sprite` node (`Ally`), and slides in and leaves with the player's.

The ball is a `WgBattleBall` (a `Panel`), moved by its middle: a ball thrown goes the reference's way at its timings, and the screen tells the ball each step, 0 to 1, to draw it: `hold(item)` as it is thrown (the ball's item) or as a Pokémon comes out (its own ball's), then `throwing(t)`, `opening(t)`, `closing(t)`, `shaking(t)`, `catching(t)` and `breaking(t)`. The engine's rocks as it shakes, sparkles then dims once it caught, and fades as it breaks. A look of your own extends it to draw it its own way.

Each side's bar is a `WgBattleBar` (`addons/wildgrass/battle/battle_bar.tscn`): name, gender, level, status, the HP gauge (92 pixels; green from half the HP, yellow from a sixth, red under), the player's HP as numbers and its experience gauge. Its fields: the nodes (`name_label`, `gender_label`, `level_label`, `status_label`, `fill`, `hp_label`, `experience_gauge`, `experience_fill`), `gauge_colors`, and the texts `level_text`, `hp_text`, `male_text`, `female_text`, `status_texts`. The battle shows or hides it through `WgBattleBar.shown`: the engine's bar shows at once; a bar of your own may take its time by overriding `_shown_changed()` (Studio's slides).

Its members a game or a test uses: `run()`; `advance(delta)` moves it on by hand (it does so itself each frame); `speed()` (`fast_factor` while the fast key is held, or `fast` is on); `say(text)` writes a line in its box, holding at each `[pause=seconds]` tag, its speaker (`[speaker=Name]`) named over the box (other message tags and properties are taken out), and waits; `phase` (`playing`, `message`, `menu`, `moves`, `targets`: what it waits for); `clock`; the signals `ticked(seconds)`, `said(text)` and `picked(index)`.

## The transition

`WgBattleTransition` (scene `addons/wildgrass/battle/battle_transition.tscn`): its `veil` (a `ColorRect`) flashes white and black three times in 1.5 s, then fades to black in 0.5 s, and stays black until the battle screen is on. Its members: `battle` (the battle it opens, given as `{"battle": …}`), `id()` (the transition's id: the battle's `setup.transition`, or the story value of the config's `transition_variable`), `trainer()` (a trainer's battle), `length()` (its seconds), `run()` (returns once black), `advance(delta)`, `draw_at(seconds)` (draws it that far in), `clock`, the signal `finished`. The engine's is the same for each id; a transition of your own may draw each id its own way, and its kind's default for an id it does not know. A transition of your own is a `WgScreen` whose `run()` returns once the screen is hidden; the battle closes it.

## See also

- [Start a wild battle](Start-a-wild-battle): what a battle does with these.
- [Replace a screen](Replace-a-screen): inheriting a screen.
- [Configure the engine](Configure-the-engine): configs in JSON or `.tres`.
- [Play music and sounds](Play-music-and-sounds): the roles.
