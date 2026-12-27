This page covers maps: making a map scene, its fields, the `map` config, putting the player on a map, and what the maps service does when it changes map.

> **Example:** the player's home town is the scene `res://maps/town.tscn`. A new game puts the player on its `Spawn` point, the town's music starts, and the town is tinted orange at dusk.

## Principle

A map is a Godot scene whose root is a `WgMap` (a `Node2D`). `Wildgrass.maps` (a `WgMapsService`) shows one map at a time, with the maps linked to its sides ([Link two maps](Link-two-maps)), and moves the **traveller** between them: the player scene your game gives it ([Make the player walk](Make-the-player-walk)).

- **A map is named by its id**, the file name in the maps folder: `town` is `res://maps/town.tscn`. Doors, links, saves and event commands store ids, never paths. An id containing `://` is read as a scene path, for a map kept elsewhere.
- **The traveller goes in the map's `Entities` node** (the map itself if there is none). Characters and objects go there too: make it y-sorted.
- **A warp replaces the map on screen**, under a transition: the old map is freed, the new one built fresh from its scene. Only one warp runs at a time; one asked for meanwhile is refused (`false`).
- The scenes of the last maps read stay in memory (`kept_maps`): going back to one reads no file. Each map shown is still a new instance.
- What blocks, what the ground is made of: the tiles of the map ([Set up tiles](Set-up-tiles)).

## Where things go

| What | Where | Format |
|---|---|---|
| A map | `res://maps/<id>.tscn` | scene, root `WgMap` |
| The map config | `res://config/map.json` or `.tres` | `WgMapConfig` |
| Its music and ambience | `res://audio/music/`, `res://audio/ambience/` | `ogg`, `wav` or `mp3`, named by the map's fields |
| Its battle background | anywhere in `res://` | a picture, 320×240 |

The maps folder is the project setting *wildgrass/paths/maps*. A Studio project's maps are written into it by the import: see [Studio: import a project](Studio-Import-a-project).

## Steps

1. **Create the scene.** *Scene → New Scene*, *Other Node*, choose `WgMap`. Rename the root `Town` and save it as `res://maps/town.tscn`.
2. **Add the entities node.** Add a `Node2D` child named `Entities`. In the Inspector, *Ordering → Y Sort Enabled* on: whoever stands lower is drawn in front.
3. **Draw the map.** Add `TileMapLayer` children for the ground, the walls, the roofs (see [Set up tiles](Set-up-tiles)). Give the ground layers a negative *Z Index* (`-1`): walkers stand at `z_index` 0.
4. **Add an arrival point.** Add a `WgSpawnPoint` named `Spawn` inside the cell where the player appears; set its `direction`, the way the player faces on arrival. Doors are arrival points too ([Connect maps with doors](Connect-maps-with-doors)).
5. **Set the map's fields.** Select the root: set `size` (in tiles) if the map is linked, or is outside and the camera must stop at its edges, its `music`, and `outside` for a map under the sky (see the table below).
6. **Put the player on it.** A new game starts on the title config's `start_map` and `start_point` ([Set up the title screen](Set-up-the-title-screen)). In code:

   ```gdscript
   Wildgrass.maps.traveller = preload("res://player.tscn").instantiate()
   await Wildgrass.maps.go_to(&"town", &"Spawn")
   ```

   The player arrives on `Spawn`, facing its `direction`. An empty point is the map's first spawn point; an unknown one is logged and the first spawn point used, else the map's origin.

## The map's fields

| Field | Default | Meaning |
|---|---|---|
| `entities` | `Entities` | the node the traveller is put in; the map itself if missing |
| `zone` | empty | the id of its zone: its place name and banner ([Name places](Name-places)) |
| `size` | `(0, 0)` | width and height in tiles; needed by `links` and by the camera's limits (a map `outside` without links, [Make the player walk](Make-the-player-walk)). Zero: no edges |
| `links` | none | the maps shown against its sides ([Link two maps](Link-two-maps)) |
| `music` | empty | the music played when it shows; empty: silence, unless `keep_music` ([Play music and sounds](Play-music-and-sounds)) |
| `keep_music` | off | with no `music`, the music playing goes on |
| `ambience` | empty | the ambience under the music; empty: none, unless `keep_ambience` |
| `keep_ambience` | off | with no `ambience`, the ambience playing goes on |
| `music_volume`, `music_pitch`, `ambience_volume`, `ambience_pitch` | `1.0` | the volume and the pitch its music and its ambience play at: 0.5 half as loud, a pitch of 1.5 half again as fast and high |
| `outside` | off | tinted by the moment of the day, and shows the weather ([Set up day and night](Set-up-day-and-night)) |
| `camera_held` | off | inside too, the camera stops at the map's edges, and centres it where it is narrower than the screen; needs `size` and no `links` ([Make the player walk](Make-the-player-walk)) |
| `warp_out` | on | flying, digging or an Escape Rope may take the player out of it (the config's `fly_flag` and `dig_flag`) |
| `shade` | white | multiplies the day's tint outside: a dark wood |
| `weather` | empty | its own weather, whatever is on elsewhere ([Add weather](Add-weather)) |
| `battle_background` | none | the background of the battles fought on it, 320×240; none: the battle screen draws its own |
| `panorama` | none | a picture repeated under all its tiles, from its top left corner over its `size`, seen through their clear pixels (a puddle's water over the sky); needs `size` |

A setting a zone does not carry, and that only some maps need, is a node of your own inside the map: `map.find_part(MyDarkness)` returns the first node of that script or class.

## The `map` config

`res://config/map.json`; set only what you change:

```json
{ "tile_size": 16, "fade_seconds": 0.25, "kept_maps": 12, "numbers": { "7": "town" } }
```

| Field | Default | Meaning |
|---|---|---|
| `tile_size` | `16` | a tile's side, in game pixels |
| `fade_seconds` | `0.25` | the length of a warp's transition |
| `transition_value`, `transitions` | empty, none | a story value and the transition each number names (`{"1": "circle", "2": "sweep"}`): while the value is above 0, an event's transfer goes through that transition, whatever it asked for, and sets the value back to 0 |
| `zoom_flag` | empty | a story flag: while on, an event's transfer with no transition (`none`) onto a map whose `warp_out` is off goes through the zoom |
| `numbers` | none | the map each number names, for an event's transfer by variables |
| `kept_maps` | `12` | how many map scenes stay read once left; `0` keeps none |
| `solid_layers`, `edge_layers` | `[1, 2]`, `[4, 5]` | the physics layers of each level ([Set up tiles](Set-up-tiles)) |
| `fly_flag`, `dig_flag` | empty | story flags set at each arrival: on while the map is outside and `warp_out` (one flies out), while it is inside and `warp_out` (one digs out); a script may set them until the next arrival |
| `links_off_flag` | empty | a story flag: on as the player arrives on a map or crosses into one, that map shows none of the maps it links to, and the camera stays within it |
| `link_overlap` | `0` | how many cells two linked maps share along their side, drawn by both; with some, the traveller crosses two cells from a north or west edge, one from a south or east edge, and a neighbour's events starting on shared cells come only once its map is the current one |
| `fly_event`, `fly_values` | 0, none | the common event that takes Fly's flight, its three story values given the fly point's map number (`numbers`, 0 if none), x and y first; 0: the engine takes the player there itself, facing down |
| `way_back_values` | none | three story values: a warp from a map the `fly_flag` holds on onto one the `dig_flag` holds on keeps the map left's number and the player's cell on it, from its origin; an Escape Rope's transfer by variables takes it back there |

A tile size below 1, a negative length or a negative `kept_maps` is logged and reset; `way_back_values` other than three, logged and left empty.

## The maps in code

| Call | Does |
|---|---|
| `go_to(map_id, point)` | warps with no transition: a new game |
| `warp(map_id, point, transition, offset, direction)` | warps to a point of a map (empty id: this map), `offset` tiles away, through a transition (`&"fade"`), facing `direction` if not zero |
| `go_to_cell(map_id, cell, direction)` | warps to a cell, with no transition, the map built again from its scene even when shown: a loaded game |
| `transfer(map_id, cell, direction, transition, seconds, level)` | warps to a cell counted from the map's origin, through `&"dissolve"` by default, keeping the facing if `direction` is zero, to stand on `level` (`0` the ground, `1` a bridge's deck; `-1`, by default: the traveller's own where a deck of that level is, else the ground): an event's transfer |
| `use(door)` | warps through a door ([Connect maps with doors](Connect-maps-with-doors)) |
| `reload(transition)` | builds the current map and its neighbours again, in place; the traveller keeps its place |
| `clear()` | drops every map: back to the title |
| `prepare(map_id)` | reads a map ahead, in the background, then the maps it links to: the warp to come reads no file |
| `has_map(map_id)`, `map_of_number(number)`, `maps_folder()`, `tile_size()` | what the game asks |
| `current`, `current_id`, `id_of(map)` | the map on screen, its id; the id of any map built |
| `traveller`, `host`, `is_changing` | what moves from map to map; the parent of the maps (a y-sorted node of the engine; set your own, at any time and inside a `SubViewport` too, to draw the maps elsewhere: the day's tint and the weather follow them); true while a warp runs |

Warps are awaited: `await Wildgrass.maps.warp(...)` returns once the transition has uncovered the new map.

A warp, in order:

1. the transition covers the screen; signal `covered`, the next map already built;
2. hook `map_leaving(map)` for each map on screen, then they are freed;
3. the new map at the origin, then its neighbours, each with hook `map_built(map, id)` before it enters the tree and `map_loaded(map)` once in it;
4. the traveller in `Entities`, at the point; signal `traveller_arrived(direction, point)`;
5. signal `zone_changed(old, new)` if the zone differs;
6. the transition uncovers; signal `map_changed(map)`.

A warp to the map on screen skips steps 2 and 3: the traveller only moves. Other signals: `door_used(door)`, `neighbours_loaded`, `cleared`. To add something to every map as it is built:

```gdscript
Wildgrass.hooks.add(&"map_loaded", &"my_game", _on_map_loaded)


func _on_map_loaded(map: WgMap) -> void:
	print("now showing ", Wildgrass.maps.id_of(map))
```

In a story condition, `map:town` holds while the map on screen is `town` ([Set story flags](Set-story-flags)).

## Check it

In a debug build, the pause menu's **Debug** page has a warp page listing every map of the maps folder, and a tool that reloads the map on screen ([Add a debug option](Add-a-debug-option)).

## See also

- [Connect maps with doors](Connect-maps-with-doors): doors, spawn points and transitions.
- [Make the player walk](Make-the-player-walk): the traveller and its camera.
- [Hook into the engine](Hook-into-the-engine): every hook, `map_built`, `map_loaded`, `map_leaving` among them.
