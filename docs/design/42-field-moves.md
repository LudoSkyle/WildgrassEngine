# 42. Field moves and field mechanics

The moves used from the party screen, and the field mechanics around
them: Fly's town choice, Sweet Scent, Defog, Flash in the dark, Headbutt
facing a tree, honey trees, tile changes kept by the save. Each part lands
in its own pull request; a part done moves to the spec and leaves this
note.

## 1. Moves the engine uses itself (done: PTY-068 to PTY-071)

**The reference.** The party screen offers a move whose `map_use` is
above 0, or which has a process of its own (a table by move: Fly, Milk
Drink, Soft-Boiled, Sweet Scent, Surf). The process is read first: those
moves never run their Studio common event. That hides Studio's data
mistakes: Fly's 22 is "Old rod", Milk Drink's and Soft-Boiled's 15 is
"Fly". Secret Power has no process and its 30 is "Rock climb (check)",
which the reference does run: a data mistake it shows.

**The engine.** `WgFieldMoves` (`Wildgrass.party.field_moves`): a move's
use of the engine's own, read before its `map_use`. The party config's
`field_moves` names each move's built-in use; a game's `add()` wins.

| Use | Moves | Where it runs | Reference | Engine |
|---|---|---|---|---|
| `share_hp` | Milk Drink, Soft-Boiled | the party screen | a fifth of the user's HP to another one alive and hurt; a user at its last HP faints | the same, a user that would give its last HP refused (main games) |
| `sweet_scent` | Sweet Scent | the map | no weather and a wild Pokémon there: common event 1; else 39:7 or 39:8 | the same, a roaming Pokémon there first |
| `defog` | Defog | the map | none (common event 32 empty) | fog only (`defog_weathers`): bar, "used Defog!", none shown until the map changes (Gen 4) |
| `fly` | Fly | the map | town map in fly mode (part 2) | the same (part 2) |

Surf keeps its common event (9) and the ride's `map_move_usable` filter.

**Studio.** Secret Power's 30 is read as none (`WRONG_MAP_USES`): the
reference has no secret bases, and the main games' field Secret Power
opens one.

## 2. Fly's town choice (done: PTY-072, MVE-134, MAP-063, STU-127, SSC-187)

**The reference.** Fly's process opens the world map in mode `fly`
(`open_town_map_to_fly`), unless the map does not let one fly (switch 20
off: "It won't have any effect."). The zones with a warp point
(`zone.warp.x/y`) that the player visited are drawn purple, their colour
breathing (`[1, 0, 1, (300 + 2c) / 600]`, `c` 0 to 100 and back). Confirm
on one: variables 26 to 28 get its first map, x and y, common event 15
runs (the field move bar, a warp by those variables facing down), the map
scene back. Cancel goes back to the map. A script opens the same mode with
`world_map(:fly)`, or a three-letter text.

**The engine.**
- `WgZone.fly_point`: `{map, cell}`, empty for none; Studio's
  `warp.x/y` with the zone's first map.
- `WgWorldMapScreen` mode `fly`: the cells of the zones visited with a fly
  point, in `fly_color`; confirm on one closes with it as `flown_to`; on
  any other cell, nothing.
- The `fly` use: refused where `maps` does not let one fly out
  (`WgMap.outside` and `warp_out`); opens the map in mode `fly`; a zone
  chosen, the `fly` part of the `map` config says how to go: a common
  event with its values (`fly_event`, `fly_values`: Studio's 15 and
  variables 26 to 28), else the engine's own: the field move bar, then a
  warp facing down.
- Studio's look draws the reference's purple breathing; STU-127 becomes
  `world_map(:fly)` opening that mode.

**The Sample.** Studio's sample has no fly point. Its owner chose to add
two, for the two outside zones Studio lets one fly from: the Tower's
Exterior (map 019) and the Seaside Route (map 020). They are the Sample's
own content, kept through a fresh import by the import's extras (part 8).

## 3. Flash in the dark (done: LGT-016, LGT-017)

**The reference.** Common event 27 turns switch 55 on, flashes and tones
the screen; nothing reads switch 55, and nothing turns it off: Flash works
once a game.

**The engine** (the owner's choice, the main games' Gen 3 and 4): the
`lights` config's `flash_flag` (Studio: switch 55). While it is on, the
player's light grows to `flash_scale` and stays so; the flag is cleared as
the player leaves the map, so Flash works again in the next cave.

## 4. Headbutt facing a tree (done: STU-205)

**The reference.** The action key, no event answering, runs common event
20 when the cell faced has the HeadButt system tag; checked after diving
and before surfing.

**The engine.** A Studio part beside `studio_dive.gd`: the `interact`
filter after the dive's, before the ride's, starting common event 20 on a
cell whose encounter terrain is `headbutt`.

## 5. Honey trees (Gen 4) (done: ENC-062 to ENC-064, STU-206)

**The reference.** It has its own honey trees: 21 trees, each slathered
drawing a column (none, the common one, the rare one, or Munchlax's on a
Munchlax tree), the Pokémon's index and its shakes; the Pokémon can be
fought after 21,540 seconds of the player's clock and leaves at 86,340.
Its event, `honey_tree_event(id)`, says the scent or the bark, offers the
Honey and starts the battle. Its columns are Platinum's.

**The engine.** `WgHoneyTrees` (`Wildgrass.honey_trees`) keeps the trees
and draws as the reference's, saved (`honey_trees`); the `encounters`
config holds the columns, levels, waits and item. Studio's
`honey_tree_event(id)` is the reference's event. No encounter table and
no timed event: the reference uses neither.

**Kept as the reference's.** Its Munchlax test reads the player's id, not
the tree: every tree is a Munchlax tree or none is, where Platinum picks
four. Its last tree and last index are read, never set. One wiki read
(the other two could not be reached) says so: short of the two the engine
departs on.

**The Sample** (owner's choice): one tree on the Seaside Route, the real
clock, Honey sold at the shop. Honey Gather, a Pokémon finding Honey after
a battle, is the engine's already (ABL-065, ABL-066).

## 6. Tile changes kept by the save (done: MAP-064, MAP-065)

`WgTilesService.keep_tile(cell, layer_name, tile)`: the change applied now
and kept per map (map id, layer node's name, cell from the map's origin),
applied again each time that map loads (warp or linked neighbour), saved.
A change whose layer is gone is logged and dropped. Event command
`WgEventSetTile`. The Sample's ash grass keeps coming back, as Emerald's
and the reference's (owner's choice): no Sample example.

## 7. Not built

- **Secret Power**: the reference has no secret bases; not offered.
- **The Mach Bike**: the reference has one bike (switch 23), at one
  pace, which climbs the Mach slopes going up; the Acro Bike apart. No
  acceleration. A proposal to the owner, not built.

## 8. The import's extras (done: STU-207)

A game made from a Studio project adds content of its own on the Godot
side (the Sample's fly points and honey tree; a game's own later), which a
fresh import must not lose. The game keeps it in one versioned file of its
own, `res://studio/extras/extras.json`, in the engine's shapes only: a
zone's fields, each value as Godot writes one (`fly_point`), and per map
event scenes, each a `WgEvent` saved as a scene. The data import sets the
fields on each zone it writes; the map import puts the events among the
map's, as its own nodes, marked with the metadata `import_extra`. What
does not fit (a zone or a field missing, a value of another type, an event
number taken) is left out and noted among the import's problems. The
Sample's judges compare Studio's events by number, so an extra event
numbered apart is never compared; none of them reads zones.
