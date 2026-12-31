This page covers wild Pokémon: the tiles they live on, a map's encounter tables, how often they come out, what the party's lead changes, rods and Rock Smash, the Poké Radar, Repels, and the hook that changes or cancels one.

> **Example:** Pidgey and Rattata live in Route 2's tall grass, levels 2 to 4, one every 20 steps or so; an Old Rod facing the pond brings out a Magikarp.

## Principle

A wild Pokémon comes from three things:

- **The tiles**: the tile custom data `encounter` names a terrain (`grass`, `cave`, `water`… any name). A tile without it, or no tile, is the terrain `regular_ground`. `encounter_area` (0 by default) tells apart two parts of one map with the same terrain.
- **The map's `WgEncounters` node**: its `steps` and its tables.
- **The tables** (`WgEncounterTable`): who lives on a terrain, at which levels, how often each.

How often:

- Each terrain and area of the map's step tables has a **countdown**, drawn as `rand(steps) + rand(steps) + 1` (1 to `2 × steps − 1`, most often near `steps`).
- Every step of the player counts **every** countdown down, wherever the player walks.
- On the step one reaches 0, a Pokémon of that terrain comes out **if the player stands on it**; otherwise the chance is lost. That countdown is drawn again.
- All countdowns are drawn again on arriving on a map, after an encounter, and when two of the party are swapped (the new lead's ability counts at once).
- A jump or a slide counts no step. Turning on the spot counts nothing.

Who comes out:

- Every table of the map that fits the cell (terrain, area, no `tool`, its `condition` holding) is drawn from, each entry by its `weight`; the level is drawn between `min_level` and `max_level`.
- None comes out while the party has no Pokémon able to fight, while a screen is open, or while the map changes.
- A wild Pokémon is first passed to the hook `wild_encounter`, then counted, marked seen in the Pokédex, then fought (see [Start a wild battle](Start-a-wild-battle)).

## Where things go

| What | Where | Format |
|---|---|---|
| Where Pokémon live | the map's TileSet, custom data layers `encounter` and `encounter_area` | `String`, `int` |
| A map's encounters | a `WgEncounters` node anywhere in the map scene | node |
| A table shared by maps | `res://encounters/<id>.tres` | `WgEncounterTable` resource |
| Shininess, the lead's effects, rods | `res://config/encounters.json` or `.tres` | `WgEncountersConfig` |
| The Repel's words | your translations | keys `wg.repel.linger`, `wg.repel.off`, `wg.repel.again` |

The tables' folder is the project setting *wildgrass/paths/encounters*. A Studio project gets its groups as tables and a `WgEncounters` node on each map (see [Studio: import a project](Studio-Import-a-project)).

## Steps

1. **Mark the tiles.** Open the map's TileSet in the Inspector, *Custom Data Layers*, add `encounter` (type `String`) and, if you need it, `encounter_area` (type `int`). In the TileSet editor, *Paint*, set `encounter` to `grass` on the tall grass tiles. See [Set up tiles](Set-up-tiles).
2. **Make the table.** In the FileSystem dock, right-click `res://encounters/`, *New Resource…*, choose `WgEncounterTable`, save it as `route_2_grass.tres`. Set:

   | Field | Meaning | Default | Route 2 |
   |---|---|---|---|
   | `id` | the name maps use | | `route_2_grass` |
   | `terrain` | the tiles' `encounter` | `grass` | `grass` |
   | `area` | the tiles' `encounter_area` | `0` | `0` |
   | `tool` | empty: a step; else what brings them out (`old_rod`, `good_rod`, `super_rod`, `rock_smash`, `headbutt`, `poke_radar`…) | empty | empty |
   | `condition` | a story condition; empty: always (see [Set story flags](Set-story-flags)) | empty | |
   | `steps` | this terrain's steps between two Pokémon, on average; 0: the map's. The first table of a terrain sets its countdown | `0` | `0` |
   | `count` | how many come out at once: 1, or 2, 3, 5 (drawn together, see below) | `1` | `1` |
   | `pokemon` | one Dictionary per entry (below) | | two entries |

   Each entry of `pokemon`:

   | Key | Meaning | Default |
   |---|---|---|
   | `species` | the species id | required |
   | `form` | its form | `0` |
   | `min_level`, `max_level` | its level, drawn between the two | `1`, `min_level` |
   | `weight` | how often, against the others | `1.0` |
   | `shiny_rate` | shiny once in this many; `0`: the config's; `-1`: never | `0` |
   | `shiny_chance` | from 0 to 1: one more draw after the code's, shiny below it (a Studio group's rate) | none |
   | `setup` | the maker's options it is made with (`MAKER_OPTIONS` of `WgEncountersService`: `nickname`, `ball`, `gender`, `nature`, `held_item`, `ability`, `friendship`, `moves`, `ivs`, `evs`, `trainer_name`, `trainer_id`); the lead's Synchronize and Compound Eyes still win | none |

   An entry with an unknown species, levels the wrong way round or no weight is logged once and left out.
3. **Give the map its encounters.** Open the map scene, add a child node `WgEncounters`. Set `steps` to `20` (0: none comes out by a step), and add `route_2_grass` to `table_ids`. A table used by this map only can go in `tables` instead, as an embedded resource.
4. **Walk in the grass.** The player meets one every 20 steps or so, and its wild battle starts.

Tables made in code are registered before the map shows; a registered table wins over a resource of the same id:

```gdscript
var table := WgEncounterTable.new()
table.id = &"route_2_grass"
table.terrain = &"grass"
table.pokemon.assign([
	{"species": &"pidgey", "min_level": 2, "max_level": 4, "weight": 60},
	{"species": &"rattata", "min_level": 2, "max_level": 3, "weight": 40},
])
Wildgrass.encounters.register(table)
```

## Several at once

A table whose `count` is above 1 brings that many: the first is drawn as usual, then the others from the same table (its entries that many times over, the first's copy taken out, none drawn twice). Each has its own level. If too few can come out (a Repel), none comes. The others are in the wild Pokémon's `others`; a group of two fights a double battle, of three a triple; a horde of five fights three at a time, each that falls replaced by one waiting ("A wild {name} appeared!").

## The lead

The lead is the party's first Pokémon that is not fainted and not an egg. Its ability and held item change what comes out. Every number is in the `encounters` config:

| Field | Default | Does |
|---|---|---|
| `shiny_rate` | `4096` | a wild Pokémon is shiny once in this many, unless its entry says |
| `frequency_abilities` | `no_guard`, `illuminate`, `arena_trap`: 0.5; `white_smoke`, `quick_feet`, `stench`: 2.0; `snow_cloak`, `sand_veil`: 2.0 in `snow`, `sandstorm` | ability → the countdown's factor (below 1: more often); `{"factor", "weather"}`: only in that weather shown |
| `frequency_items` | `cleanse_tag`, `pure_incense`: 1.5 | held item → the countdown's factor |
| `type_abilities` | `magnet_pull`, `static`, `lightning_rod`, `flash_fire`, `storm_drain`, `harvest` → their type | ability → a type whose Pokémon come out more |
| `gender_abilities` | `cute_charm` | the other gender comes out more |
| `favour` | `1.5` | a favoured entry's weight, times this |
| `max_level_abilities` | `hustle`, `pressure`, `vital_spirit` | half the time, at their highest level |
| `nature_abilities` | `synchronize` | half the time, the lead's nature |
| `scare_abilities`, `scare_levels` | `keen_eye`, `intimidate`; `5` | half of those `scare_levels` or more below the lead flee |
| `item_abilities` | `compound_eyes`, `super_luck` | better chances of a held item: each chance up to `item_low_chance` (`10.0`) times `item_low_factor` (`4.0`), above it times `item_factor` (`1.2`) |
| `rod_bites` | `old_rod` 30, `good_rod` 45, `super_rod` 60 | each rod's chance of a bite, in percent |
| `bite_abilities`, `bite_favour` | `sticky_hold`, `suction_cups`; `1.5` | the lead's abilities making bites likelier |

The ability and the item factors multiply when they pull the same way; else the ability's wins.

```json
{
	"shiny_rate": 8192,
	"rod_bites": {"old_rod": 50.0, "good_rod": 60.0, "super_rod": 75.0}
}
```

## Rods, Rock Smash, Headbutt

A table with a `tool` is never drawn by a step. The game draws it when the player uses the tool, facing a cell:

```gdscript
var player := Wildgrass.maps.traveller as WgWalker
if Wildgrass.encounters.can_draw_facing(player, &"old_rod"):
	if Wildgrass.encounters.fishing_bite(player, &"old_rod"):
		var found := Wildgrass.encounters.draw_facing(player, &"old_rod")
		if not found.is_empty():
			await Wildgrass.encounters.meet(Wildgrass.encounters.take_pending())
```

- `can_draw_facing(walker, tool)`: a table of that tool fits the cell faced.
- `fishing_bite(walker, rod)`: a fish bites. Certain when 3 or more of the 4 cells around the one faced are not its water; else the rod's `rod_bites`, times `bite_favour` for the lead's `bite_abilities`, times 1 + 0.1 for each cell around that is not water.
- `draw_facing(walker, tool)`: draws one and keeps it in `pending`; `{}` if none fits or the lead scared it off. `take_pending()` returns it and empties `pending`. An event's **Wild Battle** command (`WgEventWildBattle`, its `can_flee` and `can_lose`) fights the one pending; see [Event commands](Event-commands).

**The fishing chain.** Each Pokémon met with a rod in a row (each of a horde counting) gives those met after it two more tries at a shiny code, 20 at most (`fishing_chain`; `CHAIN_TRIES`, `CHAIN_MAX`), on top of the Shiny Charm's. A shiny one met, a bite missed, one met otherwise (a step, another tool, a script's battle) and another map end it. It is not saved.

## The Poké Radar

Used in the grass, the Poké Radar makes up to four patches rustle around the player, one a ring; walking into one brings its Pokémon out. The same species beaten or caught from patch to patch makes a **chain**: the longer it is, the likelier a patch **shines**, its Pokémon shiny for sure. `Wildgrass.encounters.radar` (`WgPokeRadar`) holds the rules:

| Member | Does |
|---|---|
| `use()` | makes the grass rustle around the player; says `used`, `charging` (the battery is not full), `nothing` (nothing rustles here) or `not_now` (on a bike, surfing, walked by a script, the map changing) |
| `check()` | the same answer, nothing done |
| `patches`, `patch_at(cell, level)` | the patches rustling: `cell`, `level`, `ring` (1 to 4), `shiny`, `pokemon` |
| `chain`, `species`, `form` | how many in a row, and of whom |
| `charge()`, `steps_left` | the steps walked since the last use; those left to walk (saved: the `radar` part) |
| `shiny_chance(count)` | the chance, 0 to 1, that a patch keeping a chain of `count` shines |
| `stop()` | every patch still, the chain ended |
| `patches_changed`, `chain_changed(count)` | signals: the patches changed; the chain grew or ended |

To use it from a script:

```gdscript
if Wildgrass.encounters.radar.use() == WgPokeRadar.NOTHING:
	print("The grass is still.")
```

- **Who is there**: the cell's step tables, joined by the tables whose `tool` is `poke_radar`, entry by weight. Put there the Pokémon met only with the Radar. No Repel, nor a lead that scares, keeps one away.
- **The chain goes on** when the battle is won or the Pokémon caught: patches rustle again by themselves, the battery untouched. A shiny one does not end it, nor a trainer's battle, an evolution or an egg.
- **The chain ends** with any other result, another species, a wild battle out of the patches, no patch rustling, every patch left behind, a bike, surfing, another map, a game loaded.
- **An event that comes onto a patch** leaves it rustling; the player walks in once it is gone.
- **A hook** `wild_encounter` that changes the species of a shining patch still gives a shiny one, unless it sets `shiny` to `false`.

The `encounters` config holds its numbers, Platinum's by default:

| Field | Default | Is |
|---|---|---|
| `radar_steps` | `50` | the steps that fill the battery; `0`: always full |
| `radar_terrains` | `["grass", "tall_grass"]` | the terrains that rustle |
| `radar_rates` | `[28, 48, 68, 88]` | in a chain, each ring's chance in 100 to keep it; as many patches as numbers |
| `radar_catch_bonus` | `10` | added to them after a catch |
| `radar_shiny_from`, `radar_shiny_step`, `radar_chain_max` | `8200`, `200`, `40` | a patch keeping the chain shines about once in `from − step × chain`, the chain counted up to `max`: 1 in 4096 at 20, 1 in 200 at 40 |
| `radar_reach` | `{"x": 10, "y": 7}` | every patch farther than this many columns or rows: the chain ends |

A [generation](Choose-a-generation) changes `radar_rates` and `radar_shiny_from`.

## Repels

An item of kind `repel` with `data` `{"steps": 100}` is a Repel: the engine registers its use. While it lasts, a step brings out no Pokémon below the lead's level (tools still do). One still on refuses another (`wg.repel.linger`). When it wears off, the engine says `wg.repel.off`, or with another in the bag asks `wg.repel.again` and Yes uses it. Its steps left are saved with the game. See [Make an item usable](Make-an-item-usable).

## Change or cancel one

The filter hook `wild_encounter` receives the wild Pokémon and returns it, changed, or `{}` to cancel it:

```gdscript
func _ready() -> void:
	Wildgrass.hooks.add(&"wild_encounter", &"my_game", _swarm)


## While the swarm is on, every Pidgey is a Spearow.
func _swarm(pokemon: Dictionary) -> Dictionary:
	if Wildgrass.story.has(&"swarm_route_2") and pokemon["species"] == &"pidgey":
		pokemon["species"] = &"spearow"
	return pokemon
```

A wild Pokémon is a Dictionary: `species`, `form`, `level`, `shiny_rate`, `gender` (a `WgPokemon.Gender`), `table` (its table's id), `terrain`, `tool`; `nature` and `held_item` when the lead gave them; `others` for several at once. A key `shiny` set to `true` makes it shiny. See [Hook into the engine](Hook-into-the-engine).

## Honey trees

Honey slathered on a tree draws a Pokémon there, as in Platinum: it can be fought six hours later, and leaves with the honey after a day, by the player's clock. `Wildgrass.honey_trees` (`WgHoneyTrees`) keeps the trees by number (0 to 20) and saves them (`honey_trees` part); your tree's event decides what is said and starts the battle. In a Studio project, the event's script is `await honey_tree_event(0)` (see [Write scripts by hand](Studio-Write-scripts-by-hand)).

| Member | Does |
|---|---|
| `slather(id)` | draws the tree's Pokémon now (the honey taken from the bag is the event's to do) |
| `has_pokemon(id)`, `can_battle(id)` | a Pokémon waits there; it may be fought |
| `pokemon_in(id)`, `take(id)` | its `species` and `level`; the same, the tree left empty |
| `is_munchlax_tree(id)` | the tree draws from the Munchlax trees' columns: as the reference's, a byte of the player's id divisible by 21 makes every tree one |
| `last_tree`, `last_mon_index` | the tree and index a game says were the last: that tree draws that index again 9 times in 10 |
| `now` | the clock in seconds, a callable: replace it to test |

The `encounters` config holds the rest, Platinum's by default:

| Field | Default | Is |
|---|---|---|
| `honey_tree_count` | `21` | how many trees |
| `honey_tree_pokemon` | Platinum's | the columns of species: 0 none, 1 and 2 the trees', 3 the Munchlax trees' |
| `honey_tree_levels` | `{"x": 5, "y": 15}` | their lowest and highest levels |
| `honey_tree_wait`, `honey_tree_leave` | `21540`, `86340` | seconds before the Pokémon can be fought, and before it leaves |
| `honey_item` | `"honey"` | the item slathered |

## The encounters in code

`Wildgrass.encounters` is a `WgEncountersService`:

| Call | Does |
|---|---|
| `register(table)`, `add_source(read, ids)`, `find(id)`, `ids()` | tables made in code, from another origin, by id |
| `map_node()` | the current map's `WgEncounters`, or null |
| `tables_for(terrain, tool, area)` | the current map's tables that fit, their condition holding |
| `terrain_at(cell)`, `faced(walker)` | `[terrain, area]` of a cell, of the cell faced |
| `draw(terrain, tool, area)` | a wild Pokémon of the current map's tables, or `{}` |
| `roll(walker, counted)` | what a step brings: counts the countdowns down, then draws, or `{}`; the engine calls it on each step of the player |
| `meet(pokemon)` | it comes out: the hook, counted, seen, then `start` awaited; false if cancelled or no Pokémon can fight |
| `start` | the Callable `meet()` awaits; the engine sets it to `Wildgrass.battles.start_wild`; `announce(pokemon)` only says "A wild … appeared!" (`wg.wild.appeared`) |
| `countdown(terrain, area)`, `redraw()` | steps left on a countdown; every countdown drawn again |
| `amount(table)` | how many come out at once from a table: its `count`, raised by the trainers beside the player |
| `fishing_chain` | the Pokémon met in a row with a rod (above) |
| `forced` | `-1` the countdown (default), `1` every step on a terrain that can, `0` never |
| `disabled` | true: none comes out, `forced` 1 too; the Repel still counts; allowed again, the countdowns are drawn anew. Set by an event's `WgEventEncounters` ([Event commands](Event-commands)), saved |
| `seed(value)` | the same draws again |
| `count`, `last` | how many came out, the last one |
| `lead()`, `frequency_factor()` | the lead, and the factor it gives the countdowns |
| `use_repel(id)`, `repel_steps`, `repel_item`, `repel_ended()`, `end_repel()` | the Repel: use one; steps left and its item; true once after the step it wore off; say so or offer another |
| `repel_linger_text`, `repel_off_text`, `repel_again_text` | the Repel's three text keys |
| `radar` | the Poké Radar, a `WgPokeRadar` (above) |
| `roaming`, `roamer_of(roamer, terrain)` | the roaming Pokémon (`WgRoaming`), and the wild Pokémon one comes out as (see [Make a Pokémon roam](Make-a-Pokemon-roam)) |
| `state()`, `restore(saved)`, `reset()` | the Repel and the roaming Pokémon as the save keeps them (the engine's `encounters` save part) |

The signal `encountered(pokemon)` is sent for each one that comes out.

On a table, `fits(terrain, tool, area)` says whether it is drawn there; `WgEncounterTable.GROUND` is `regular_ground`.

## Check it

In a debug build, the pause menu's **Debug → Engine** page has **Encounters: chance / always / never**: it cycles `forced` (see [Add a debug option](Add-a-debug-option)). A wrong table entry shows in the log, channel `encounters` (see [Read the log](Read-the-log)).

## See also

- [Start a wild battle](Start-a-wild-battle): what follows a wild Pokémon.
- [Make a Pokémon roam](Make-a-Pokemon-roam): one Pokémon from map to map, in place of a wild one.
- [Set up tiles](Set-up-tiles): custom data layers.
- [Add a Pokémon](Add-a-Pokemon): the species, its held items' chances.
- [Add a map](Add-a-map): the map scene.
