# Feature 14 — Wild encounters

Status: implemented.

A step in tall grass may bring out a wild Pokémon: where it can happen, how
often, who comes out, at which level, and what the engine does with it until
battles exist. It reads the species (feature 12) and records what is seen
in the Pokédex (feature 13).

## Where and how often

```gdscript
# A map scene: a WgEncounters node, anywhere in it.
#   steps 30, tables [route_1_grass]
Wildgrass.encounters.forced = 1     # always (tests, debug); 0 never; -1 the countdown
```

- **The terrain** is tile data (feature 2): `encounter` names it on the tiles
  where Pokémon live (`grass`, `tall_grass`, `cave`, `water`…, open to any
  name), and `encounter_area` (0 by default) tells apart two parts of a map
  of the same terrain. A tile without `encounter`, or no tile, is the
  terrain `regular_ground` (`WgEncounterTable.GROUND`), as the reference's
  `RegularGround` groups: only a table of that terrain is drawn there.
- **A map's encounters** are a `WgEncounters` node in its scene: `steps`,
  the steps between two wild Pokémon on average; `tables`, its encounter
  tables, as resources or by id.
- **How often: the reference's countdown** (feature 31). Each terrain and
  area of the map's step tables (no tool) has a countdown, drawn as
  `rand(steps) + rand(steps) + 1` (1 to `2·steps − 1`, most often near
  `steps`); `steps` is the first such table's own, else the map's, 0: none.
  - Every step the player takes counts every countdown down, wherever it
    walks; on the step one reaches zero, a Pokémon of its terrain comes out
    if the player stands on it, else that chance is lost.
  - A countdown at zero is drawn again; all are drawn again on arriving on
    a map and after an encounter (`redraw()`). `countdown(terrain, area)`
    gives the steps left.
  - A jump or a slide counts no step.
- **When**: the traveller settles on a cell after its own step, nothing
  else came first (a contact door, a trigger), no screen is open and the
  map is not changing. Never mid-step, on arriving on a map, turning on the
  spot, or for another walker.
- `forced`: -1, the countdown; 1, every step on a terrain that can; 0,
  never. `seed(n)` makes the draws repeatable.

## Encounter tables

`WgEncounterTable` (`Resource`):

| Field | |
|---|---|
| `id` | |
| `terrain`, `area` | the tiles it is drawn on: `encounter` and `encounter_area` |
| `tool` | empty: a step; else what brings it out (`old_rod`, `rock_smash`…), for the features that use one |
| `condition` | a story condition (feature 7); empty: always |
| `steps` | its own steps on average; 0: the map's; the first table of a terrain gives its countdown's |
| `count` | how many come out at once: 1, 2 (a double), 3 (a triple), 5 (a horde); the first's table gives the count and the others |
| `pokemon` | `[{species, form, min_level, max_level, weight, shiny_rate}]` |

- A step draws among the entries of every table of the map that fits the
  cell (terrain, area, no tool, condition holding), by `weight`; the level is
  drawn between `min_level` and `max_level`. Its shininess is drawn when it
  is made, by the maker (feature 23), at its `shiny_rate` (0: the config's,
  4096; -1: never): one draw for every Pokémon, so the shiny charm's tries
  count for wild ones too. They count at an entry's own rate as well (a
  Studio group of one chance in 2 comes out shiny 7 times in 8 with the
  charm); the reference rolls a group's own rate once and gives the
  charm's tries only to its plain draw.
- Tables are a map's own resources, or found by id: registered, else
  `res://encounters/<id>.tres` (paths, `encounters`), else a source, as
  species are.
- A wrong entry (an unknown species, levels the wrong way round, no weight)
  is logged once and left out; the table keeps the others.
- `Wildgrass.encounters.draw(terrain, tool = &"", area = 0)`: a wild Pokémon
  of the current map's tables, or `{}`: for the features with a tool
  (fishing, smashing rocks). `tables_for()` gives the tables that fit,
  `map_node()` the map's `WgEncounters`, `roll(walker)` what a step brings,
  `meet(pokemon)` what follows.

## A wild Pokémon

A Dictionary: `{species, form, level, shiny_rate, gender, table}`, `nature`
when the lead's Synchronize gave it, and `held_item` when the lead's
Compound Eyes or Super Luck drew one (feature 31: the lead's effects;
`""` for none). The wild battle gives the Pokémon that item. A table of
a `count` above 1 adds `others`: the rest of its double, triple or horde,
each a Dictionary as the first's without `terrain` and `tool`, drawn as
the reference draws them (the table that many times over, the first's
copy taken out, none drawn twice); no one comes out when too few can (a
Repel). The lead's effects reach each of them, and one weak among them is
enough for Keen Eye to scare them off.

1. The filter hook `wild_encounter(pokemon)` may change it, or return `{}` to
   cancel it (a repel, later).
2. `count` goes up, `last` keeps it, signal `encountered(pokemon)`; the
   Pokédex records it as seen (its form); its `others` wait for a battle
   to show them.
3. `Wildgrass.encounters.start` (a callable, awaited) does what follows: the
   engine's says "A wild {name} appeared!" in the message box, the player
   held until it closes. Battles replace it.

## The `encounters` config

`config/encounters.json`: `shiny_rate` (4096).

## A Studio project

Studio's groups (`Data/Studio/groups/<dbSymbol>.json`) become tables, found
by id, and the import writes them (`res://encounters/`, feature 31); the map
importer gives each map a `WgEncounters` node: its zone's `wildGroups` but
those whose `mapId` conditions can never hold there, its `steps` the map's
`stepsAverage`; a tile's terrain tag is its `encounter_area`:

| Studio | Engine |
|---|---|
| `dbSymbol` | `id` |
| `systemTag` (`RegularGround`, `Grass`, `TallGrass`, `Cave`, `Pond`, `Ocean`, `Sand`…), `terrainTag` | `terrain` in snake case (`regular_ground`, `tall_grass`), `area`; `HeadButt`: `headbutt`; `Custom_…` in lower case |
| `tool` (`OldRod`, `GoodRod`, `SuperRod`, `RockSmash`; none) | `tool` (`old_rod`…; empty); a `HeadButt` group's is `headbutt`, as the reference's |
| `stepsAverage` (0: the map's) | `steps` |
| `vsType` `simple`, `double`, `triple`, `horde` | `count` 1, 2, 3, 5 |
| `customConditions`: `enabledSwitch`, `mapId` | `condition`, read as the reference reads it: left to right, without precedence (`a AND b OR c` is `(a AND b) OR c`), so an AND adds a term and an OR adds an alternative to every term (`switch_1\|switch_3, switch_2\|switch_3`); the first counts whatever its relation. A switch is the story flag `switch_<n>`; a map under an OR is `map:<its id>`, read at each step; a term of maps only is the map importer's: the table is listed only on maps where it can hold. Another kind is logged once and ignored |
| `encounters[]`: `specie`, `form`, `levelSetup` (`minmax`, `fixed`), `randomEncounterChance`, `shinySetup` (`automatic`: the config's; `rate`, a chance: once in 1 / chance, 0 never) | `pokemon`: `species`, `form`, `min_level`, `max_level`, `weight`, `shiny_rate` |

The engine's terrain names are Studio's system tags in snake case. The tile
importer writes them as tile data: each system tag names its terrain, those
no group can name (a jump, a bridge, wet sand, the empty tag) are
`regular_ground`, and the topmost tag of a cell decides, as the reference's
(a bridge over grass is regular ground). A puddle is `puddle`, never drawn,
as the reference's.

## Pokémon Mirage, step by step

| In Pokémon Mirage | In the engine |
|---|---|
| the tiles of the `Background/Grass` layer | tile data `encounter: grass` on those tiles of `level.tres` |
| the map's `encounter_rate` 3, `encounter_rate_run` 5 | the map's `WgEncounters`: `steps` 33 (the reference's countdown, Ludovic's choice for every game: feature 31) |
| `metadata/wild = "mulotin:2-4*50 \| …"` | a table: `pokemon` with `min_level`, `max_level`, `weight`; real species of the region, the made-up ones gone |
| when the player settles after a step; a gate or a door of the same step first; no box, no hold, no map changing | the same |
| "Un Mulotin sauvage apparaît !", the player held | the engine's `start` |
| the Pokédex records it as seen | the same |
| `WildEncounters.count`, `last`, `forced`, the seed | `count`, `last`, `forced`, `seed()` |
| a wrong entry logged and left out | the same |

## Later

- Battles: `start` replaced, `others` brought in (doubles, step 8).
- Repels, abilities changing the rate, roaming Pokémon, fishing and smashing
  rocks: with their features, through the hook and `draw()`.
- Studio's zones choosing groups, and its other conditions: with the map
  importer.

## Tests

Species, maps, tiles, tables and Studio files are built by the tests; steps
are advanced by hand, the chance seeded.
Covered: a draw by weight and a level between the two, the seed repeating
it, only the tables fitting the terrain, area, tool and condition, every
table that fits drawn from, tables found by id and an unknown one logged,
wrong entries left out and logged once, the shiny rate its entry's or the
config's and the wild battle making the Pokémon at it,
a map without encounters, a bad config. A step in grass bringing one out,
counted, seen in the Pokédex, said, the player held until the box closes;
off the grass, turning, another walker bring no one; the countdown drawn as
the reference's, counted down off the grass too, lost there, drawn again
after one and on a new map, none for a jump; forced always or never; a
terrain's tables sharing the first's steps; a trigger or a screen coming first; the hook changing or
cancelling, `start` replaced; the tile's area choosing its tables; a regular ground table drawn where
no tile names a terrain; Compound Eyes and Super Luck drawing a held item
in one draw, at the raised chances, carried to the wild battle; a double
or a horde drawn as the reference's (pairs by their chances, each its own
level), from the first's table, under a Repel two or no one, the lead's
effects on each, its second not seen; a weight of zero (a `favour` of 0)
never drawn. Studio's
groups as tables with every field, fixed levels, never-shiny, unknown
conditions logged once, AND and OR read left to right (every switch
on or off, a map under an OR), a broken file, a map naming a group; each
system tag's terrain (Headbutt with its tool), a cell's topmost tag.
