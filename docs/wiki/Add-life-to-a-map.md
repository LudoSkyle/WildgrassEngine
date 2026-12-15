This page covers what makes a map feel alive: tall grass that hides legs and rustles, footprints in sand, moving a game from the engine's former footprints and tall grass, reflections in water, Pokémon flying over the map, and things that twinkle.

> **Example:** on the beach route, the player's legs disappear in the tall grass, which shivers at each step; on the sand, a trail of prints follows the player and fades; at the water's edge the player is mirrored; a Wingull flies over the sea, its shadow turning turquoise over the water; a shell on the sand twinkles.

## Principle

Each is set once, on a tile or as a node: nothing is drawn by hand. Tall grass and prints are particles of the ground ([Show an emotion](Show-an-emotion)), named by tile data; reflections are tile data too ([Set up tiles](Set-up-tiles)). Reflections are read on **the tile drawn on top** of the cell (the highest *Z Index*, the last in the tree between equals): a jetty drawn over the sea is no water.

- **Tall grass**: a tuft names the particle `tall_grass` in its `step_particle`. A walker stepping into it shows it: the tuft's bottom strip, drawn over the walker's legs, and halfway into the cell the tuft rustles, turning through its rustle's tiles. One rustle at a time on a tuft.
- **Prints**: sand names eight prints in its `step_particle`, two for each way, one for each leading foot. A walker coming onto the sand leaves a pair there, the leading foot changing each step; it holds while the walker stands on it, half a second more, then fades over half a second, even once its walker is gone.
- **Reflections** (`Wildgrass.reflections`, a `WgReflectionsService`): a walker shows its current picture flipped below its feet. Two styles, the `reflections` config's `style`: `over_water`, drawn over the water that `reflects`, cut to it, tinted, swaying; or `under_tiles`, the reference's, drawn under every tile of the map, seen only through the clear pixels of the tiles above (a translucent water), untinted. Both are off on a map the player enters while the config's `off_condition` holds a pixel.
- Every walker does it, unless its `ground_particles`, `prints` or `reflects` is off ([Make the player walk](Make-the-player-walk)); a hidden walker does none. The player on a bike leaves no prints in sand.

## Where things go

| What | Where | Format |
|---|---|---|
| Grass, sand, water | tile data of your TileSets | `step_particle`, `step_print`, `no_bike_particle`, `reflects` |
| The tall grass's particle | `res://particles/tall_grass.tres` | `WgParticle`, written by the conversion tool below |
| The tufts' front strips | a second atlas source of the same TileSet | the same size and cells as the tufts' picture (the same cell size), only each tuft's bottom strip drawn |
| Your own prints | `res://particles/footprint_<way>_<foot>.tres`, way `down`, `left`, `right`, `up`, foot `0` or `1` | `WgParticle`; none: the engine's own |
| The reflections config | `res://config/reflections.json` or `.tres` | `WgReflectionsConfig` |
| A flying Pokémon, a twinkle | nodes in a map scene | `WgFlyer`, `WgTwinkle` |

## Steps

1. **Tall grass.** Add a second atlas to the TileSet, its *ID* `1`, from a picture laid out as the tufts' but holding only their bottom strips. Say the tuft is at `(6, 0)` in its atlas and rustles through `(7, 0)`, `(8, 0)`, `(8, 0)`, `(7, 0)`: one cell right, two, two, one. On the tuft's tile and on those it rustles through, set `step_particle` to `["tall_grass"]`. Then write the particle, `res://particles/tall_grass.tres`. The engine has none of its own: write it once with this script (*File → New Script…*, then *File → Run* in the script editor):

   ```gdscript
   @tool
   extends EditorScript

   func _run() -> void:
   	# The tuft's bottom strip, from atlas 1, at the tile the tuft shows now,
   	# drawn 2 px lower than its walker: over its legs.
   	var strip := {"tile": {"source": 1}, "place": &"center", "z": 2}
   	# Enter: still for 7 ticks, about half a step, the strip shown; then the
   	# tuft turns through its rustle, 4 ticks a tile, and stands again.
   	var first := {"wait": 7}
   	first.merge(strip)
   	var actions: Array = [first]
   	for turn: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(1, 0)]:
   		actions.append({"ground_tile": turn})
   		actions.append_array([null, null, null])
   	actions.append({"ground_tile": Vector2i(0, 0)})
   	var enter := WgParticleState.new()
   	enter.ticks = actions.size()
   	enter.actions = actions
   	# Stay: the strip, while the walker stands in the tuft.
   	var stay := WgParticleState.new()
   	stay.loop = true
   	stay.actions = [strip]
   	# Leave: the strip 15 ticks more, a step, the walker's legs still in it.
   	var leave := WgParticleState.new()
   	leave.ticks = 15
   	var grass := WgParticle.new()
   	grass.enter = enter
   	grass.stay = stay
   	grass.leave = leave
   	ResourceSaver.save(grass, "res://particles/tall_grass.tres")
   ```

   A tuft without a front strip leaves out `strip`; one that does not rustle, the `ground_tile` actions. Each tuft of another strip or rustle gets its own particle (`tall_grass_2`…), named by its tiles.
2. **Sand.** On the sand tiles, `step_particle` the eight names `["footprint_down_0", "footprint_down_1", "footprint_left_0", "footprint_left_1", "footprint_right_0", "footprint_right_1", "footprint_up_0", "footprint_up_1"]`, `step_print` and `no_bike_particle` on. The engine's own prints show, a pair of dark feet; for your own, make particles of these names in `res://particles/`: theirs win. A print's `place` is `&"ground"`, its `color` darkens what is below.
3. **Water.** A custom data layer `reflects` (*bool*), on for the water one sees oneself in. Tune the reflection:

   ```json
   { "tint": "#99ccff73", "lift": 5 }
   ```

   A walker's feet are half a cell below its origin, whatever the size of the map's cells; set its `ground_offset` in pixels if its sprite puts them elsewhere. For the reference's reflections instead, draw your water translucent and skip `reflects`:

   ```json
   { "style": "under_tiles", "off_condition": "switch_51" }
   ```

   Each reflection is then its walker's picture upside down below the bottom of its picture, a cell lower for each level it stands on, under the lowest tile layer of the map: the ground's opaque pixels hide it, the water's clear ones show it. `off_condition` is read as the player enters a map: switch 51 turned on there takes effect on the next map.
4. **A Pokémon flying.** Add a `WgFlyer` directly under the map's root, at its starting cell. Set `species` (`wingull`; its `character` sheet is used, [Add a Pokémon](Add-a-Pokemon)) and `zone`, the cells it keeps within. For a flock carried by the wind, give several flyers the same `seed` and `drift` `1` (east) or `-1` (west).
5. **A twinkle.** Add a `WgTwinkle` node and put the shining `Sprite2D` inside it: it swells and pales by turns.

## Migrate from footprints and tall grass

The engine once drew prints and tall grass by itself, from the tile data `footprints`, `front_source` and `rustle` and the `footprints` config. They are particles now; the engine's `footprints` and `grass` services, a walker's `rustles` and the `footprints` config are gone. A tool in the engine's repository, `tools/migrate_ground_life.gd`, moves a TileSet over, one at a time. Give its path in the engine's folder, from your game's folder:

```bash
godot --headless --path . -s /path/to/WildgrassEngine/tools/migrate_ground_life.gd -- res://maps/tiles.tres res://config/footprints.json
```

- Each sand tile (`footprints` on) gets the eight prints' names, `step_print` and `no_bike_particle`.
- The `footprints` config, if given and it sets a picture, life, darkness or cell, becomes your own eight prints in `res://particles/` (a third argument names another folder); with none, the engine's own show, the same as before.
- Each tuft (`front_source` or `rustle`) names a tall grass particle the tool writes: `tall_grass`, then `tall_grass_2`… for tufts of another strip or rustle. The tiles it rustles through name it too.
- Every tile gets `decides` for the ground's particles: as before, the tile drawn on top says whether a print is left (a jetty over sand leaves none).
- The former data layers are taken off the TileSet, and the TileSet saved. It prints what it did.

What one sees changes, as the reference draws them:

- **The front strip is no longer always there.** It shows only while a walker is in the tuft, and for a step after it leaves; an empty tuft is drawn whole.
- **A print appears as the walker's step off the cell starts**, no longer halfway through it: the pair is the particle of the cell it came onto, left as it goes on. Being put on sand, or landing a jump on it, leaves a pair too.
- **A print fades in steps of 1/60 s**, as every particle plays.
- **`rustles` is gone: `ground_particles` replaces it.** Off, a walker shows none of the ground's particles: no rustle, no print, no splash.
- **One rustle at a time on a tuft**: a walker coming into a tuft still rustling does not start it again.
- **A walker on a bike** leaves no prints in sand through its `cycles`, its `prints` left as it is.

Then delete `res://config/footprints.json`, and in your code read the particles service, `Wildgrass.particles`, where you read those two services: `Wildgrass.particles.shown` lists the prints and rustles showing.

## The configs

| `reflections` field | Default | Meaning |
|---|---|---|
| `style` | `over_water` | `over_water`: over `reflects` water, cut to it; `under_tiles`: under every tile, as the reference |
| `off_condition` | empty | a story condition (`switch_51`) holding as the player enters a map: no reflection there; empty: never |
| `tint` | `(0.6, 0.8, 1, 0.45)`, `"#99ccff73"` | `over_water`: multiplies the reflection, paler, bluer, translucent |
| `lift` | `5` | `over_water`: pixels the reflection rises back toward the feet (the empty rows at the bottom of a sheet) |

## The flyer's fields

| Field | Default | Meaning |
|---|---|---|
| `species`, `form` | empty, `0` | the Pokémon; its `character` sheet, wings beating on columns 0 and 2 |
| `lift` | `-1` | pixels its picture is drawn above its shadow. -1: it follows the cell, seven eighths of it, 14 for cells of 16; another negative is refused, logged |
| `zone` | `(0, 0, 10, 10)` | the cells it keeps within: top-left cell and size, counted in its parent's cells |
| `pace` | `2.5` | cells a second |
| `rest` | `(0.3, 1.6)` | seconds it hovers between legs, at least and at most |
| `seed` | `0` | the seed of its flight; 0: chance. Flyers of one seed keep their gap |
| `cry_every` | `(10, 24)` | seconds between cries, at least and at most; `(0, 0)`: silent |
| `cry_range` | `4` | it cries only within this many cells of the player, never during a message |
| `cry_volume` | `0.45` | its cry's volume, 0 to 1 |
| `drift` | `0` | the wind: `1` east, `-1` west; 0: it flies legs of one to three cells by itself |
| `shadow_land`, `shadow_water` | translucent black, dark turquoise | its shadow's colour on land and over `reflects` water |
| `shadow_offset` | `-1` | pixels its shadow lies below its origin. -1: it follows the cell, three eighths of it, 6 for cells of 16; another negative is refused, logged. Its shadow's outline and its bob follow the cell too, to whole pixels |

It makes its `Sprite` (a `Sprite2D`) and `Shadow` (a `Polygon2D`) unless its scene has them. It has no body: nothing bumps into it or talks to it. It reads the engine's services, or the `services` you set before it enters the tree.

## The twinkle's fields

| Field | Default | Meaning |
|---|---|---|
| `period` | `1.1` | one beat, in seconds; a slower beat, 3.3 times longer, runs under it |
| `swell` | `0.35` | it grows and shrinks around its size: from 65 % to 135 % |
| `dim` | `0.35` | its opacity at its palest, 0 to 1 |

## In code

| Call or field | Does |
|---|---|
| `Wildgrass.particles.shown` | every particle shown, prints and rustles among them |
| `Wildgrass.reflections.of(walker)` | a walker's reflection, a `Sprite2D`, or null |
| `Wildgrass.reflections.config()` | the reflections' config |

`WgFlyer.advance(delta)` and `WgTwinkle.advance(delta)` move them on by hand (a test).

## See also

- [Set up tiles](Set-up-tiles): custom data layers and how they are read.
- [Name places](Name-places): the banner naming the place on arrival.
- [Add wild Pokémon](Add-wild-Pokemon): the `encounter` data of the same grass.
