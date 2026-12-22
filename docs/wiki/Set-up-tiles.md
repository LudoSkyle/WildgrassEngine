This page covers tiles: what blocks, the edges between two cells, levels and bridges, the custom data the engine reads on tiles, and the tiles service.

> **Example:** on Route 2, the trees block, a fence stops the player between two cells of grass, a ledge lets the player jump down but never climb back, and a wooden bridge carries the player over a path that goes under it.

## Principle

Everything is set in Godot's TileSet editor, on the `TileMapLayer` nodes of your maps. The engine reads the TileSets themselves (not the physics engine), so the answer is right the moment a map is built. `Wildgrass.tiles` (a `WgTilesService`) answers every question about a cell; walking and every other feature ask it.

- **Cells are world cells**: a tile of `tile_size` pixels (the `map` config, 16). Linked maps share them.
- **Every collision polygon of every tile layer blocks**, unless the layer is disabled or its *Collision Enabled* is off. To block a cell, draw a polygon on a tile, never a body placed on the map.
- **Each level has two physics layers**, named by their *Collision Layer* number (1 to 32): one whose polygons make a cell **solid** (the cell's centre is covered), one whose polygons are **edges** (a thin wall along a side, between two cells). By default: level 0, the ground, layers `1` and `4`; level 1, a bridge's deck, layers `2` and `5`.
- **Tile data are custom data layers**, read by name. Several tiles stacked on a cell: the first from the top (highest effective *Z Index*, then last in the tree) whose value is not the layer's default decides. A flower drawn over grass, with no `encounter` of its own, leaves the cell to the grass's `encounter`.
- Outside every map, a cell is solid.

## Where things go

| What | Where | Format |
|---|---|---|
| Tiles | `TileMapLayer` nodes in a map scene | a `TileSet`; each layer is read in its own grid, at the cell's centre |
| Collisions | the TileSet's *Physics Layers* | polygons drawn per tile |
| Tile data | the TileSet's *Custom Data Layers* | one layer per name below, of its type |
| Levels | `res://config/map.json` | `solid_layers`, `edge_layers` |

## Steps

1. **Make the TileSet.** Select a `TileMapLayer` of the map, *Tile Set → New TileSet*, add your atlas in the *TileSet* bottom panel.
2. **Add the physics layers.** In the TileSet's Inspector, *Physics Layers → Add Element* twice. On the first, *Collision Layer*: only `1` on (solid, ground). On the second: only `4` on (edges, ground). For bridges, two more: `2` (solid, deck) and `5` (edges, deck).
3. **Draw what blocks.** In the *TileSet* panel, *Paint* mode, choose *Physics Layer 0*, and draw a polygon over each tree, wall, water tile: it covers the cell's centre.
4. **Draw the edges.** On *Physics Layer 1*, draw a strip at least 3 pixels wide along the side of the tile that holds the fence or the cliff's top. The player can stand on that tile but not cross that side, either way.
5. **Add the tile data.** *Custom Data Layers → Add Element*, set its *Name* and *Type* exactly as in the table below (`jump`, *Vector2i*). Paint the values with *Paint → Custom Data → jump*.
6. **Draw in order.** Give the ground layers *Z Index* `-1`, roofs and treetops a *Z Index* above twice the highest level (`3` with one bridge level): walkers are drawn at twice their level.

### A ledge

A ledge tile carries `jump` = the direction it is jumped (`(0, 1)`: down). The player stepping down onto it jumps it and lands one cell beyond, if that cell is free. Draw it solid on layer 1 if the player must never stand on it; or leave it open, with an edge along its far side, and it is walked onto from the other sides like any cell. Either way it cannot be climbed back up.

### A bridge

A bridge's deck is level 1:

1. Its deck tiles carry `floor` = `1`. A cell exists on level 1 only where `floor` is 1: no walking on air.
2. The cells at each end (the ramp or the stairs) carry `floor` = `1` and `ramp` on. Stepping onto a ramp takes a walker up to its floor; stepping off it onto a cell without that floor takes it back to the ground.
3. The deck's railings are edges on layer `5`: a walker on the deck meets them; one walking under, on level 0, does not.
4. The deck's tiles have no polygon on layer `1`: level 0 passes under them. Put the deck on its own layer at *Z Index* `1` (2L − 1 for level L), between the walkers below (`0`) and above (`2`).

### Heights

A walker's `height`, from 2, raises it above its level: it meets (blocks, starts) only walkers within 1 of it, counting 1 on the ground, 0 under a deck and the level + 1 on one for a walker not raised, and it is drawn one over its level's walkers. A raised event stands out of the reach of a player who is not near its height: a platform's blocker on a deck stops the player who climbed to it, never one walking under. A tile whose `height` is set gives a walker coming onto it that height, 1 its level's: put the deck's height on its ramps and 1 on the ground where they end. Without any `height`, walkers meet by level alone.

## The tile data the engine reads

| Name | Type | Meaning | Page |
|---|---|---|---|
| `floor` | int | the level of the deck the tile carries | this page |
| `ramp` | bool | a bridge's ramp or stairs, to its `floor` | this page |
| `height` | int | the height a walker coming onto it takes, 1 its level's | this page |
| `covers` | bool | hides the data of every tile below it (a jetty over the sea is no water) | this page |
| `decides` | PackedStringArray | the data it answers for even left unset, hiding the tiles below for those only (Studio's tags decide their ground's particles: a bridge shows none over the pond, its water still below) | this page |
| `jump` | Vector2i | a ledge, jumped in this direction | [Make the player walk](Make-the-player-walk) |
| `ice` | bool | a step onto it slides on | [Make the player walk](Make-the-player-walk) |
| `arrow` | Vector2i | a step onto it slides that way, on past it, until a step is refused or the walker stands on a `slide_stop` | [Make the player walk](Make-the-player-walk) |
| `arrow_turns` | bool | the walker an `arrow` slides turns a quarter left at each cell | [Make the player walk](Make-the-player-walk) |
| `slide_stop` | bool | a slide ends on it | [Make the player walk](Make-the-player-walk) |
| `water` | bool | water: only a swimmer steps onto it, and never off it | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `water_event` | String | what a swimmer walking into it runs (`waterfall`…) | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `current` | Vector2i | rapids: a walker ending a step on it slides that way, as on ice | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `no_bike` | bool | no bike steps on it (tall grass, swamps) | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `swamp` | int | a swamp: 1 its border, 2 the deep swamp; slows walkers, the player sinking into the deep one | [Make the player walk](Make-the-player-walk) |
| `slope` | Vector2i | its way down: a walker on it slides down, but the player on the bike pressing up | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `stairs` | Vector2i | stairs, the way they go up: side stairs left or right (a step sideways that way onto them climbs a row, refused if they do not go on; a step off them the other way comes down a row), other stairs up or down; a step on them may be slowed (`stairs_factor`) | [Make the player walk](Make-the-player-walk) |
| `side_slope` | Vector2i | a side slope, the way it rises, left or right, in bands along a row: a step off a band's high end that way goes a row up, a step onto it from its top (tagged a row above the band too) a row down; what stands on it is drawn higher along the band, a whole cell at its high end | [Make the player walk](Make-the-player-walk) |
| `cracks_to` | Vector2i | a cracked floor: the offset in its atlas of the tile it becomes once the player steps on it | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `hole` | bool | a hole the player falls through (the `ride` config's `hole_event`) | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `hop` | bool | an Acro Bike hop spot: hopped onto, solid or not; the player standing on it hops by itself, held on the bike | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `rail` | Vector2i | a bike rail, its axis (`(0, 1)` or `(1, 0)`), on a deck (`floor` 1): above the ground, only the player on a bike rides it, along it, held on the bike | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `counter` | bool | the action key reaches across it, to the cell beyond | [Add a sign](Add-a-sign) |
| `message` | String | what the tile says when the player faces it (a bookshelf) | [Add a sign](Add-a-sign) |
| `encounter` | String | the terrain wild Pokémon come out of (`grass`…) | [Add wild Pokémon](Add-wild-Pokemon) |
| `encounter_area` | int | the area of the terrain, for several tables on one map | [Add wild Pokémon](Add-wild-Pokemon) |
| `battle_place` | String | where a battle started on it is fought (`grass`, `cave`, `water`, `shallow_water`…), for Secret Power; none: regular ground | [Drive a battle in code](Drive-a-battle-in-code) |
| `terrain_tag` | int | a number an event reads into a variable | [Event commands](Event-commands) |
| `step_particle` | PackedStringArray | the particle a walker coming onto it shows: one name; four, for a walker facing down, left, right, up; or eight, two for each way, one for each leading foot | [Show an emotion](Show-an-emotion) |
| `step_print` | bool | its `step_particle` is a print: left only by a walker whose `prints` are on | [Show an emotion](Show-an-emotion) |
| `no_bike_particle` | bool | a walker on a bike shows none of its particles (sand) | [Show an emotion](Show-an-emotion) |
| `landing_particle` | String | the particle a jump landing on it shows, instead of the `movement` config's | [Show an emotion](Show-an-emotion) |
| `particles` | String | the set its particles are read from first (`terrain_1`: `res://particles/terrain_1/`) | [Show an emotion](Show-an-emotion) |
| `reflects` | bool | water that mirrors walkers | [Add life to a map](Add-life-to-a-map) |

Give each layer the type in the table: a `jump` of another type is no ledge. `reflects` is read on the tile drawn on top at the cell, not the first that sets it. Any other name is yours: read it with `Wildgrass.tiles.data(cell, &"lava")`, or in a story condition with `on:lava` ([Set story flags](Set-story-flags)).

## The tiles in code

| Call | Does |
|---|---|
| `cell_of(global_position)`, `center_of(cell)`, `tile_size()` | world cell of a point; centre of a cell; a cell's side |
| `is_solid(cell, level)` | a solid polygon covers the cell's centre on that level, or no map is shown there |
| `has_edge(cell, direction, level)` | an edge stands between the cell and the next one that way |
| `can_step(cell, direction, level, walker)` | a walker may step there: a map, a floor on the level it ends on, nothing solid, no edge on either level; then the hook |
| `is_ledge(cell, direction, level)`, `can_jump(cell, direction, level, walker)` | the next cell is a ledge jumped that way; it can be jumped, with a cell to land on |
| `level_after(cell, direction, level)` | the walker's level after that step |
| `data(cell, name)` | the tile data; unset: the type's empty value (`false`, `0`, `""`); null if no tile of the cell has that layer, or the cell is empty |
| `layer_at(cell, name)` | the layer whose tile `data()` reads that data from; null if none sets it |
| `turn_tile(cell, name)` | the top tile setting that Vector2i data becomes the tile that far in its atlas (a cracked floor's hole), seen at once; false if none |
| `layers_at(cell)` | the layers of the cell's map, top first, as `data()` reads them; none off the maps |
| `tile_of(cell, layer)` | the tile the layer shows there: `Vector4i(source, atlas x, atlas y, alternative)`; `(-1, -1, -1, -1)` for none |
| `set_tile(cell, layer, tile)` | puts that tile there (a source below 0 empties the cell), read again at once, as `turn_tile` does; not kept, the map shown again has its tiles back |
| `keep_tile(cell, layer_name, tile)` | the same on the layer of that node name, and kept: each time the map is built again (a warp, a neighbour, a load) it shows the tile, and the save keeps it; false off the maps or with no such layer. A change whose layer is gone is logged and dropped. `kept.all()` lists them by map id |
| `forget_layers()` | forget what was read: call it after changing a cell or a layer in code, to be seen in the same frame |

`level` is 0 unless given. A direction other than up, down, left, right, or a level the `map` config lacks, is logged and refused.

```gdscript
var cell := Wildgrass.tiles.cell_of(player.global_position)
if Wildgrass.tiles.data(cell, &"step_print") == true:
	print("the player leaves prints here")
```

The filter hook `can_step(allowed, cell, direction, level, walker)` has the last word on every step: the engine's water rule is there, and a game adds its own ([Hook into the engine](Hook-into-the-engine)).

```gdscript
Wildgrass.hooks.add(&"can_step", &"no_lava", _keep_off_lava)


func _keep_off_lava(
	allowed: bool, cell: Vector2i, direction: Vector2i, _level: int, _walker: Node
) -> bool:
	return allowed and Wildgrass.tiles.data(cell + direction, &"lava") != true
```

## The levels in the `map` config

```json
{ "solid_layers": [1, 2], "edge_layers": [4, 5] }
```

One entry per level, as many in each list. Lists of different lengths, empty, or with a layer outside 1 to 32 are logged and reset to the defaults.

## Check it

In a debug build, the pause menu's **Debug** page has a tool that lets the player walk through walls, to reach a cell a wrong polygon closes ([Add a debug option](Add-a-debug-option)).

## See also

- [Make the player walk](Make-the-player-walk): ledges, ice and levels as the player meets them.
- [Add a map](Add-a-map): the `map` config's other fields.
- [Studio: import a project](Studio-Import-a-project): a Studio project's passages and tags become these polygons and data.
