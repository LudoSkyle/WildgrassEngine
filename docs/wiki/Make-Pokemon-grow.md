This page covers growing: experience and levels (`WgExperience`, the level limit), learning moves (`WgMoveSlot`), evolution and its conditions, the level-up, move-teaching and evolution screens, the `pokemon` config, the `evolution_check` hook, the Pokérus, the forms worn for a while, and what walking does to the party (friendship, poison).

> **Example:** the player's Pichu, very friendly, wins a battle and reaches level 12: its stats show, it learns Sweet Kiss, then it evolves into Pikachu. Later a Thunder Stone makes the Pikachu a Raichu.

## Principle

A Pokémon's level follows its experience along its form's curve (`growth_rate`), up to the **level limit**. `Wildgrass.party` grows, teaches and evolves the party's Pokémon, each step on its screen with its words:

- `grow(pokemon, levels)`: for each level, the `level_up` sound, "{pokemon} grew to Lv. {level}!", the `level_up` window with each stat as "new (+gain)" until confirmed, then that level's moves taught; then, gained or not, whether it evolves by level (the player may cancel). It stops at the level limit.
- `give_experience(pokemon, amount)`: gives that much experience a level at a time, as an `experience` item does: for each level, the `level_up` sound, "{pokemon} grew to Lv. {level}!" (`wg.party.grew_by_experience`), no stats window, that level's moves taught, then whether it evolves by level; evolved, it goes on growing. What goes past the level limit is lost.
- `teach(pokemon, move)`: learnt at once with fewer than four moves; else the player is asked which to forget on the `move_teaching` screen, or gives up. With the mouse, the move under the pointer takes the cursor and a click chooses it.
- `remind(pokemon, mode)`: the move reminder, the `move_reminder` screen: the moves `pokemon.remindable_moves(mode)` offers (by level up to its level, then those it learnt; `mode` 1 adds those from an egg and by evolving, 2 every level's too), five at a time; the one chosen is taught by `teach()`; true once learnt, false if cancelled. With the mouse, the row under the pointer takes the cursor and a click teaches its move. Left alone three seconds, it asks "Which move should {pokemon} learn?" (`wg.reminder.which`). To draw it as Studio does, point *wildgrass/screens/move_reminder* to `res://addons/wildgrass/studio/look/studio_move_reminder_screen.tscn` ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
- `evolve(pokemon, evolution)`: the `evolution` screen; cancel stops it unless forced. Evolved: its new species and form, its ability by index, the HP it had lost still lost; the held item that made it evolve is used up; caught in the Pokédex; its level's moves and its evolution moves taught.
- `trade(index, received)`: a trade with someone, as the reference's: `received` takes the place of the party's Pokémon at `index` (given back), seen and caught in the Pokédex with no catch counted, "{given} is being traded with {received}!" (`wg.party.traded`); then it evolves if a trade makes it (`trade`, else `trade_with` the species given), forced. None at `index`: null, nothing done.
- **The engine calls them itself**: after a battle won (experience, EVs, levels, then evolutions), and for a Rare Candy, a TM or an evolution stone used from the bag (see [Make an item usable](Make-an-item-usable)). Call them for what your game adds.
- Holding the `everstone` item, a Pokémon never evolves.

## Where things go

| What | Where | Format |
|---|---|---|
| Curves, moves, evolutions | each species' form | `growth_rate`, `moves`, `evolutions` (see [Add a Pokémon](Add-a-Pokemon)) |
| The level limit, EV limits, the game's egg | `res://config/pokemon.json` or `.tres` | `WgPokemonConfig` |
| Moves never forgotten, Everstone, evolution rules | `res://config/party.json` or `.tres` | `WgPartyConfig` |
| Your own evolution checks | e.g. `res://scripts/evolution_checks.gd` | a script named by the party config's `evolution_checks` |
| Their sounds | `res://config/audio.json` | roles `level_up` (a jingle), `evolve` and `evolved` (music), `buzzer` |
| Their words | your translations | `wg.party.grew`, `wg.party.grew_by_experience`, `wg.party.traded`, `wg.level_up.*`, `wg.teach.*`, `wg.evolution.*` |

## Steps

1. **Give each form its curve and moves.** `growth_rate` (table below), and in `moves` its level moves (`"how": "level"`), and the moves it learns by evolving into it (`"how": "evolution"`).
2. **Write its evolutions.** In Pichu's form 0, `evolutions`:

   ```json
   [{ "species": "pikachu", "form": 0, "conditions": [{ "type": "min_friendship", "value": 220 }] }]
   ```

   In Pikachu's: `[{"species": "raichu", "form": 0, "conditions": [{"type": "stone", "value": "thunder_stone"}]}]`. The first evolution whose conditions all hold is taken.
3. **Set the level limit**, if not 100, in `res://config/pokemon.json`:

   ```json
   { "max_level": 50 }
   ```

   Raise it during play (after a badge) with `Wildgrass.pokemon.level_limit = 60`; it is saved with the game.
4. **Grow, teach and evolve** from your own scenes (a gift of levels, a move tutor):

   ```gdscript
   var pichu := Wildgrass.party.at(0)
   var gained := await Wildgrass.party.grow(pichu, 2)          # levels gained
   var learnt := await Wildgrass.party.teach(pichu, &"sweet_kiss")   # false if refused or known
   ```

   An evolution your game decides (a trade, a key item):

   ```gdscript
   var evolution := Wildgrass.party.evolution_of(pichu, &"trade")
   if not evolution.is_empty():
   	await Wildgrass.party.evolve(pichu, evolution, true)    # forced: no cancel
   ```

5. **Answer conditions the engine does not know** with the `evolution_check` hook, or with methods of the `evolution_checks` script (below).

## Experience and levels

| `growth_rate` | `WgExperience.Growth` | Experience at level 100 |
|---|---|---|
| 0 | `FAST` | 800 000 |
| 1 | `NORMAL` (any other number too) | 1 000 000 |
| 2 | `SLOW` | 1 250 000 |
| 3 | `PARABOLIC` | 1 059 860 |
| 4 | `ERRATIC` | 600 000 |
| 5 | `FLUCTUATING` | 1 640 000 |

```gdscript
var at_50 := WgExperience.total(WgExperience.Growth.NORMAL, 50)   # 125000
```

On a `WgPokemon`:

| Call | Does |
|---|---|
| `level_up()` | one level, nothing shown: `{before, after}`, its six stats (`GROWN_STATS`: HP, Attack, Defense, Sp. Atk, Sp. Def, Speed); `{}` at the limit |
| `gain_experience(amount)` | experience added, levels gained through each threshold, nothing shown; each level `{level, before, after, hp}`, `hp` its HP then |
| `experience_share()` | 0 to 1, how far it is from its level to the next |
| `set_level(level)` | within 1 and the limit, its experience that level's |
| `learn(move)`, `forget(move)`, `knows(move)` | nothing asked; `learn` past four forgets the first |
| `evolve_into(species, form := 0)` | becomes it at once, nothing shown |

`moves` holds up to four `WgMoveSlot`s: `move`, `pp`, `max_pp`; `WgMoveSlot.of(move, pp)` makes one full.

## Evolution conditions

Each condition is `{"type": …, "value": …}` in an evolution's `conditions`.

| `type` | Holds when | `value` |
|---|---|---|
| `min_level`, `max_level` | its level is at least, at most | a number |
| `min_friendship`, `max_friendship` | its friendship is at least, at most | 0 to 255 |
| `held_item` | it holds that item (used up as it evolves) | an item id |
| `knows` | it knows that move | a move id |
| `gender` | it is that gender | `male`, `female` |
| `nature` | its nature is that number | a number |
| `weather` | that weather shows | a weather id |
| `moment` | the day is at that moment | `night`, `dawn`, `day`, `dusk`, or a list |
| `maps` | the player is on one of these maps | map ids, or map numbers of the map config |
| `flag` | the story flag is set | a flag |
| `stone` | that item is used on it (only then) | an item id |
| `trade`, `trade_with` | it is traded (with that species) (only then) | none, a species id |
| `check` | your method of that name returns true | a method name |
| `mega` | never, outside battle | |
| `critical_hits` | it landed that many critical hits in one battle | a number |
| `move_hits` | its `move` (a move id, in the condition) landed that many blows | a number |
| `knocked_out` | it knocked out that many foes of `species` holding `item` (both in the condition) | a number |
| `recoil` | it lost that many HP to recoil without fainting | a number |
| `steps` | the player took that many steps with it following | a number |
| `moon` | the moon shows that phase (`WgMoon.phase(Wildgrass.daytime.moon_day())`) | `full_moon`…, or a list |
| `items` | the bag holds that many of `item` (in the condition), taken out as it evolves | a number |
| `tile` | the player stands on a cell whose tile data `data` (in the condition) is that value | a value |

Another `type` asks the `evolution_check` hook; unanswered, it is false, logged once.

`evolution_of(pokemon, reason := &"level", given := &"")` gives the evolution that holds, `{species, form, conditions}`, or `{}`. The reasons are `level`, `stone` (`given`: the stone), `trade` and `trade_with` (`given`: the other species). An evolution with a `stone`, `trade` or `trade_with` condition is for that reason only.

A condition of your own, by hook (see [Hook into the engine](Hook-into-the-engine)):

```gdscript
func _ready() -> void:
	Wildgrass.hooks.add(&"evolution_check", &"my_game", _evolution_check)


## Gives true or false for the conditions this game knows; passes the others on.
func _evolution_check(read: Variant, pokemon: WgPokemon, condition: Dictionary) -> Variant:
	if StringName(str(condition.get("type", ""))) == &"full_moon":
		return Wildgrass.story.has(&"full_moon") and pokemon.level >= 10
	return read
```

The counting conditions count, one count a Pokémon (`WgPokemon.evolution_count`, kept in the save), as the reference's. `steps` counts each step of the player that ends, a script's and a slide's too (not a jump), for each of the party's Pokémon following whose evolution has it (`Wildgrass.followers.followed()`, following on, see [Add a follower](Add-a-follower)); it evolves at its next level gained. The four others count in battle: its form's first counting condition says what counts. Critical hits count from 0 again after a battle that ended under the number; a faint sets a recoil count back to 0. After any battle, each of the player's own whose evolution counts is checked, as those that gained a level are:

```json
[{ "species": "annihilape", "form": 0, "conditions": [{ "type": "move_hits", "value": 20, "move": "rage_fist" }] }]
```

Or by name: set the party config's `evolution_checks` to a script, and write `{"type": "check", "value": "wears_scarf"}`:

```gdscript
extends RefCounted


func wears_scarf(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return pokemon.held_item == &"silk_scarf"
```

## The configs

`pokemon` config:

| Field | Meaning | Default |
|---|---|---|
| `max_level` | the level limit at a new game | `100` |
| `max_ev`, `max_ev_total` | the most EVs in a stat, and in all of them (battles and items) | `252`, `510` |
| `egg_pictures` | `{"icon": path, "front": path}`: an egg's pictures when its form gives none; empty: none | `{}` |

`party` config, for growing:

| Field | Meaning | Default |
|---|---|---|
| `kept_moves` | moves that may not be forgotten for another (HMs); chosen, the buzzer | `[]` |
| `everstone` | the held item that stops every evolution; empty: none | `"everstone"` |
| `evolutions_of` | whose evolutions a form follows: `own`; `own_or_zero` (its own, else form 0's); `zero` | `"own_or_zero"` |
| `evolution_checks` | a script whose methods answer `check` conditions, each called with the Pokémon and the party | `""` |
| `left_behind` | evolving into a key leaves another species behind, with a place in the party and the `item` in the bag (used up) | `{"ninjask": {"species": "shedinja", "item": "poke_ball"}}` |

## The screens

| Screen id | Default scene | Opened with |
|---|---|---|
| `level_up` | `res://addons/wildgrass/party/level_up_screen.tscn` (`WgLevelUpScreen`) | `{pokemon, before, after}`; confirm closes it, only confirm |
| `move_teaching` | `res://addons/wildgrass/party/move_teaching_screen.tscn` (`WgMoveTeachingScreen`) | `{pokemon, move}`; `choose()` returns the index of a known move, -1 for the new one or cancel; `mark(index)`, `refuse()`; signal `chosen(index)` |
| `move_reminder` | `res://addons/wildgrass/party/move_reminder_screen.tscn` (`WgMoveReminderScreen`) | `{pokemon, mode}`; `moves`, `cursor`, `move_cursor(index)`; `learnt` once closed; its question is `which_text` |
| `evolution` | `res://addons/wildgrass/party/evolution_screen.tscn` (`WgEvolutionScreen`) | `{pokemon, into, into_form, forced, background}` (without `background`, its `Backdrop` is black: nothing under it shows, the battle's screen after one); `run()` plays it and returns true once evolved; signal `ended(evolved)` |

Each is set by the project setting of its id: *wildgrass/screens/level_up*, *wildgrass/screens/move_teaching*, *wildgrass/screens/move_reminder*, *wildgrass/screens/evolution* (see [Replace a screen](Replace-a-screen)). With no `evolution` screen, a Pokémon evolves at once. The level-up window's stat words are its `stat_texts` (`wg.level_up.hp` …); the evolution's messages are `evolving_text`, `stopped_text`, `evolved_text`. The messages of growing and teaching are keys held by `Wildgrass.party`: `grew_text` (`wg.party.grew`), `grew_by_experience_text` (`wg.party.grew_by_experience`), `traded_text` (`wg.party.traded`), `learned_text`, `wants_text`, `which_text`, `forget_text`, `forgot_text`, `give_up_text`, `did_not_text` (`wg.teach.*`); set one to another key to change it.

## The Pokérus

A Pokémon's `pokerus` holds its strain (1 to 15) in the high 4 bits and the days left in the low 4: infected while days are left, cured once none are; either way its EVs are doubled. As the reference's:

- after any battle, each of the party infected as it ended infects its two neighbours (the party is a ring), then each of the player's own that was on the field during a turn catches it 3 times in 65,536. A strain lasts its number modulo 4, plus 1, days. Cured or infected, it is never caught again;
- each midnight of the game's day (`Wildgrass.daytime.days()`) takes a day off the party's infected, 4 days at most at once (a game loaded days later); none while the game's time stands still (`Wildgrass.daytime.paused`). The boxes' Pokémon keep theirs.

| Call | Does |
|---|---|
| `WgPokerus.infect(pokemon, strain)` | infects it, unless infected or cured; false then |
| `WgPokerus.is_infected(pokemon)`, `is_cured(pokemon)` | its state |
| `WgPokerus.pass_days(pokemon_list, days)` | takes `days` off each infected |
| `Wildgrass.pokerus` | the days going by; its last day counted is the save's `pokerus` part |

To give one, write `pokerus` as you make it (`0x13`: strain 1, 3 days), see [Give the player a Pokémon](Give-the-player-a-Pokemon).

## Forms worn for a while

Shaymin's Sky Forme and Hoopa Unbound (given by Gracidea and the Prison Bottle, see [Make an item usable](Make-an-item-usable)) do not last. `Wildgrass.temporary_forms` (`WgTemporaryForms`) gives their first form back, their share of HP kept, silently:

- **Shaymin** (`BY_DAY`): each minute of the clock, a Sky Shaymin of the party that is frozen, fainted, or out of dawn and day (the Gracidea's moments) while the day and night are on is Land again. Knocked out by poison on the map, at once. In a battle, frozen, it is Land again and "`{pokemon}` changed Forme!" (`wg.battle.changed_form`) is said; as the battle ends, each of the player's own fainted or frozen is Land again.
- **Hoopa** (`COUNTED`): its `form_days`, 3 from the Prison Bottle, lose one each midnight of the game's day as the Pokérus's days do, 4 at most at once, none while the game's time stands still. None left, it is Confined again; one Unbound with none (an older save) is Confined at the next midnight. Kept in the save with the Pokémon; the last day counted is the save's `temporary_forms` part.
- **Laid in a box** (`BACK_IN_BOXES`): Shaymin and Hoopa take their first form back. **Left in the day care** (`BACK_IN_DAYCARE`): Hoopa only.

| Call | Does |
|---|---|
| `WgTemporaryForms.back(pokemon)` | its first form back, its share of HP kept, its days gone; false if it wears it |
| `WgTemporaryForms.settle(pokemon, daytime := null)` | a Sky Shaymin frozen, fainted, or (with `daytime`) out of its moments: Land again |
| `WgTemporaryForms.pass_days(pokemon_list, days)` | takes `days` off each counted form |

## Walking on the map

`Wildgrass.field_steps` (`WgFieldSteps`) counts the player's steps on the map, those the day care counts: none while a script runs, a message shows, a screen is open or the player slides. By the `party` config:

- **Friendship**: every `friendship_steps` steps (128), one time in two, each Pokémon of the party but the eggs gains `walking_friendship` (2 under 100, 2 under 200, 1 from 200), as at a level gained in battle: times its held item's factor (the `battle` config's `friendship_items`: the Soothe Bell's 1.5), rounded down, then plus its ball's bonus (`friendship_balls`: the Luxury Ball's 1).
- **Poison**: every `poison_steps` steps (4, as the main games' up to the fourth generation; `0` turns it off, as from the fifth), each poisoned Pokémon loses its status' `poison_damage` (`{"poison": 1, "toxic": 2}`), unless its ability is in `poison_spared` (`["immunity"]`). Brought down to 1 HP, it is cured there, "{pokemon} was cured of poisoning." (`wg.poison.cured`), as the fourth generation's. While the story flag `poison_faint_flag` holds, it is knocked out at 0 HP instead, "{pokemon} fainted!" (`wg.poison.fainted`), as the first three's; the Nuzlocke mode buries it. The last Pokémon able knocked out this way (an egg is not), the player blacks out as from a wild battle lost: "{player} has no more Pokémon that can fight!", the money dropped, "{player} blacked out!" (`lost_texts`), the `blacked_out` hook run given null, then the player sent through a fade to the `battle` config's return point, the `defeat_common_event` started, or the party healed where it stands without one ([Tune battles](Tune-battles)). No battle starts on that step.
- At the step's end, before the eggs hatched and a wild battle, poison plays once: the `poison` sound, the map flashing `poison_flash` (purple; clear: none) and shaking a little, then each message in turn.

```gdscript
# Poison on the map knocks out, as in the first games, once this flag is set.
Wildgrass.party.config().poison_faint_flag = "hard_mode"
Wildgrass.story.set_flag(&"hard_mode")
```

| Field of the `party` config | Default |
|---|---|
| `poison_steps` | `4` |
| `poison_damage` | `{"poison": 1, "toxic": 2}` |
| `poison_spared` | `["immunity"]` |
| `poison_faint_flag` | `""` |
| `poison_flash` | `Color8(123, 55, 123, 128)` |
| `friendship_steps` | `128` |
| `walking_friendship` | `[2, 2, 1]` |

The steps counted are the save's `field_steps` part. The messages are `cured_text`, `fainted_text` and `lost_texts` of `Wildgrass.field_steps`.

## See also

- [Make an item usable](Make-an-item-usable): Rare Candy, TMs, evolution stones.
- [Start a wild battle](Start-a-wild-battle): experience after a battle.
- [Add a Pokémon](Add-a-Pokemon): `growth_rate`, `moves`, `evolutions`.
- [Play music and sounds](Play-music-and-sounds): the `level_up`, `evolve`, `evolved` and `poison` roles.
- [Studio: import a project](Studio-Import-a-project): a Studio project's evolution conditions are read as these, its own checks included: those that count, as the counting conditions (Farfetch'd, Primeape, Bisharp, Basculin in battle; Pawmo, Bramblin and Rellor by 1000 steps); Gimmighoul's 999 coins as `items`; Ursaring's full moon at night as `moment` and `moon`; its `env` (a system tag) as `tile` on the tile data `system_tag`.
