This page covers moves: a `WgMove`, every field, the flags, and how the engine reads it.

> **Example:** Thunderbolt is an Electric special move of 90 power, 100 accuracy and 15 PP, which paralyses its target one time in ten; Cut also clears a tree when the player picks it from the party screen.

## Principle

A move is a `WgMove` resource: what it is in battle, what it does on the map, and its contest data. `Wildgrass.moves` (a `WgMovesService`) finds a move by id: one registered in code first, then `res://moves/<id>.tres`, then a source you add. The engine ships no move.

- The file name is the id. `name`, `description` and `contest_description` are labels (words, or translation keys).
- A species learns a move by naming its id in a form's `moves` (see [Add a Pokémon](Add-a-Pokemon)). A move the game does not have is left out when a Pokémon is made, logged once.
- In battle, the move runs its **procedure**, named by `effect`: empty is `basic` (damage, then its added effect). A procedure the engine does not have makes a move with power hit as `basic`, and one without fail, logged once. Writing your own: [Write a move effect](Write-a-move-effect).
- A move's PP when learnt is its `pp`.

## Where things go

| What | Where | Format |
|---|---|---|
| A move | `res://moves/<id>.tres` | `WgMove` resource |
| Its texts | your translations | e.g. keys `move.thunderbolt.name`, `move.thunderbolt.description` |
| What it does on the map | a common event | `WgCommonEvent`, by number (see [Add a common event](Add-a-common-event)) |

The folder is the project setting *wildgrass/paths/moves*.

## Steps

1. **Create the move.** In the FileSystem dock, right-click `res://moves/`, *New Resource…*, choose `WgMove`, save it as `thunderbolt.tres`.
2. **Set what it is:** `name` `move.thunderbolt.name`, `type` `electric`, `category` `Special`, `power` `90`, `accuracy` `100`, `pp` `15`.
3. **Set its added effect.** In `statuses`, add `{"status": "paralysis", "chance": 100}`; set `effect_chance` to `10`. Leave `effect` empty: `basic` deals the damage, then draws the added effect.
4. **Set its flags.** In `flags`, add `protectable` and `mirrorable` (table below).
5. **For a move used on the map** (Cut, Flash…), set `map_use` to the number of a common event. The party screen opened from the pause menu then offers the move on a Pokémon that knows it; picked, the screen and the menu close, the Pokémon's index goes into the `party` config's `chosen_value` story value (`party_chosen`), and the common event runs. Milk Drink, Soft-Boiled, Sweet Scent and Defog need none: the engine uses them itself (see [Show the party and summary](Show-the-party-and-summary)).
6. **Read it** where your game needs it:

   ```gdscript
   var thunderbolt := Wildgrass.moves.find(&"thunderbolt")   # a WgMove; null if unknown
   var is_special := thunderbolt.category == WgMove.Category.SPECIAL
   var touches := thunderbolt.has_flag(&"contact")             # false
   ```

## The fields

| Field | Meaning | Default |
|---|---|---|
| `id`, `number` | its id (empty: the file name), its number | `""`, `0` |
| `name`, `description` | labels | `""` |
| `type` | a type id | `""` |
| `category` | `Physical`, `Special` or `Status` (`WgMove.Category`) | `Physical` |
| `power` | 0: none, or not fixed | `0` |
| `accuracy` | percent; 0: never misses | `0` |
| `pp` | its PP | `0` |
| `priority` | -7 to 7: the higher acts first | `0` |
| `critical_rate` | 0: never critical; 1: 1 in 24, 2: 1 in 8, 3: 1 in 2, 4 and more: always (the `battle` config's `critical_rates`) | `1` |
| `target` | whom it aims (below) | `adjacent_pokemon` |
| `flags` | among the flags below | `[]` |
| `effect` | its battle procedure; empty: `basic` | `""` |
| `effect_chance` | percent chance of its added effect, one draw for its statuses and stages; 0: always | `0` |
| `stat_changes` | `[{"stat": "attack", "stages": -1}]`; `stat`: `attack`, `defense`, `speed`, `special_attack`, `special_defense`, `evasion`, `accuracy` | `[]` |
| `statuses` | `[{"status": "burn", "chance": 100}]`; `status`: `poison`, `toxic`, `burn`, `paralysis`, `sleep`, `freeze`, `confusion`, `flinch`, or [one of your own](Write-an-ability-or-item-effect#a-status-of-your-own); `chance` picks one among several (percent) | `[]` |
| `map_use` | the common event it runs used on the map; 0: none | `0` |
| `contest_description` | label, shown on the summary's contest page | `""` |
| `contest_condition` | `cool`, `beautiful`, `cute`, `clever` or `tough` | `""` |
| `appeal`, `jam` | its contest appeal and jamming | `0` |
| `combo_moves`, `contest_effects` | move ids, effect ids: kept for your game, no contest runs yet | `[]` |

`target`: `user`, `adjacent_pokemon`, `adjacent_foe`, `adjacent_all_foe`, `adjacent_all_pokemon`, `adjacent_ally`, `user_or_adjacent_ally`, `all_ally`, `all_ally_but_user` (each ally, never its user: Coaching), `all_foe`, `all_pokemon`, `any_other_pokemon`, `random_foe`.

## The flags

| Flag | Means |
|---|---|
| `contact` | touches its target |
| `charge` | a turn to charge |
| `recharge` | a turn to rest after |
| `protectable` | stopped by a protection |
| `snatchable` | can be snatched |
| `mirrorable` | can be copied back |
| `reflectable` | can be sent back |
| `punch`, `bite`, `pulse`, `slicing`, `sound`, `wind`, `dance`, `powder`, `ballistic`, `mental` | its kind, which some abilities and items read; a `powder` move doesn't affect another Grass type at all |
| `heal` | heals |
| `gravity` | unusable under gravity |
| `thaws` | usable frozen, and thaws its user; its blow thaws a frozen target, as a Fire move's |
| `distance` | reaches any target |
| `bypasses_substitute` | goes through a substitute |
| `non_sky_battle` | not in a sky battle |
| `flinch_item` | a held item can make its target flinch |

`WgMove.FLAGS` lists them; `has_flag(flag)` asks one.

## The moves in code

| Call | Does |
|---|---|
| `find(id)` | the `WgMove`; null, logged once, if unknown |
| `has(id)` | true if known |
| `ids()` | every id known, nothing read |
| `all()` | every move, read, by number then id |
| `register(move)` | a move made in code; it wins over a file |
| `add_source(read, ids)` | moves from elsewhere: `read(id) -> WgMove` (or null), `ids() -> Array` |

## See also

- [Write a move effect](Write-a-move-effect): the procedures and your own.
- [Make Pokémon grow](Make-Pokemon-grow): moves learnt by level, by evolving, and the move-teaching screen.
- [Make an item usable](Make-an-item-usable): TMs teaching a move.
- [Studio: import a project](Studio-Import-a-project): a Studio project's moves become these resources.
