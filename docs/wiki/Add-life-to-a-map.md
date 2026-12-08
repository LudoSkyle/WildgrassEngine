This page covers what makes a map feel alive: tall grass that hides legs and rustles, footprints in sand, reflections in water, Pokémon flying over the map, and things that twinkle.

> **Example:** on the beach route, the player's legs disappear in the tall grass, which shivers at each step; on the sand, a trail of prints follows the player and fades; at the water's edge the player is mirrored; a Wingull flies over the sea, its shadow turning turquoise over the water; a shell on the sand twinkles.

## Principle

Each is set once, on a tile or as a node: nothing is drawn by hand. Grass, prints and reflections are tile data ([Set up tiles](Set-up-tiles)). Prints and reflections are read on **the tile drawn on top** of the cell (the highest *Z Index*, the last in the tree between equals): a jetty drawn over the sea is no water, a flower over sand keeps no prints. Tall grass is read on every layer.

- **Tall grass** (`Wildgrass.grass`, a `WgGrassService`): as a map loads, the engine builds a front layer of each tuft's bottom strip among the map's entities, drawn over whoever stands in it. A walker coming halfway into a tuft makes it rustle.
- **Footprints** (`Wildgrass.footprints`, a `WgFootprintsService`): a walker leaving a cell of sand puts a pair of prints there, the leading foot changing each step. A print darkens the ground for half its life, then fades.
- **Reflections** (`Wildgrass.reflections`, a `WgReflectionsService`): a walker over water shows its current picture flipped below its feet, cut to the water, swaying a pixel.
- Every walker does it, unless its `rustles`, `prints` or `reflects` is off ([Make the player walk](Make-the-player-walk)); a hidden walker does none. A jump or a warp leaves no prints.

## Where things go

| What | Where | Format |
|---|---|---|
| Grass, sand, water | tile data of your TileSets | `front_source`, `rustle`, `footprints`, `reflects` |
| The tufts' front strips | a second atlas source of the same TileSet | the same size and cells as the tufts' picture (the same cell size), only each tuft's bottom strip drawn |
| The prints' picture | `res://graphics/footprints.png` (any path), named in the config | 8 cells of `cell` pixels side by side (8×1 cells): two feet each for down, left, right, up, the left or upper foot first |
| The footprints config | `res://config/footprints.json` or `.tres` | `WgFootprintsConfig` |
| The reflections config | `res://config/reflections.json` or `.tres` | `WgReflectionsConfig` |
| A flying Pokémon, a twinkle | nodes in a map scene | `WgFlyer`, `WgTwinkle` |

## Steps

1. **Tall grass.** In the TileSet, add the custom data layers `front_source` (*int*) and `rustle` (*Array*). Add a second atlas to the TileSet, its *ID* `1`, from a picture laid out as the tufts' but holding only their bottom strips. On each tuft tile, set `front_source` to `1`; on the tuft that rustles, `rustle` to the atlas coordinates it goes through, `[Vector2i(7, 0), Vector2i(8, 0), Vector2i(8, 0), Vector2i(7, 0)]`. Each is shown `rustle_seconds` (0.07), then the tuft goes back to its own.
2. **Sand.** A custom data layer `footprints` (*bool*), on for the sand tiles. Prints are a dark oval made by the engine; for your own picture:

   ```json
   { "texture": "res://graphics/footprints.png", "cell": 8, "life_seconds": 1.0, "darkness": 0.26 }
   ```

   The picture's colour does not count: each print is drawn black, `darkness` opaque.
3. **Water.** A custom data layer `reflects` (*bool*), on for the water one sees oneself in. Tune the reflection:

   ```json
   { "tint": "#99ccff73", "lift": 5 }
   ```

   Set each walker's `ground_offset` (8) to where its feet are, if its sprite is not 16 pixels' cells.
4. **A Pokémon flying.** Add a `WgFlyer` directly under the map's root, at its starting cell. Set `species` (`wingull`; its `character` sheet is used, [Add a Pokémon](Add-a-Pokemon)) and `zone`, the cells it keeps within. For a flock carried by the wind, give several flyers the same `seed` and `drift` `1` (east) or `-1` (west).
5. **A twinkle.** Add a `WgTwinkle` node and put the shining `Sprite2D` inside it: it swells and pales by turns.

## The configs

| `footprints` field | Default | Meaning |
|---|---|---|
| `texture` | empty | the prints' picture; empty: an oval made in code |
| `cell` | `8` | a cell's side in the picture, in pixels |
| `life_seconds` | `1` | how long a print lasts; it fades over the second half |
| `darkness` | `0.26` | how much a print darkens the ground, 0 to 1 |

| `reflections` field | Default | Meaning |
|---|---|---|
| `tint` | `(0.6, 0.8, 1, 0.45)`, `"#99ccff73"` | multiplies the reflection: paler, bluer, translucent |
| `lift` | `5` | pixels the reflection rises back toward the feet (the empty rows at the bottom of a sheet) |

A missing footprints picture is reported once and the oval drawn. A `life_seconds` not positive, a `darkness` outside 0 to 1, are logged and reset.

## The flyer's fields

| Field | Default | Meaning |
|---|---|---|
| `species`, `form` | empty, `0` | the Pokémon; its `character` sheet, wings beating on columns 0 and 2 |
| `lift` | `14` | pixels its picture is drawn above its shadow |
| `zone` | `(0, 0, 10, 10)` | the cells it keeps within: top-left cell and size, counted in its parent's cells |
| `pace` | `2.5` | cells a second |
| `rest` | `(0.3, 1.6)` | seconds it hovers between legs, at least and at most |
| `seed` | `0` | the seed of its flight; 0: chance. Flyers of one seed keep their gap |
| `cry_every` | `(10, 24)` | seconds between cries, at least and at most; `(0, 0)`: silent |
| `cry_range` | `4` | it cries only within this many cells of the player, never during a message |
| `cry_volume` | `0.45` | its cry's volume, 0 to 1 |
| `drift` | `0` | the wind: `1` east, `-1` west; 0: it flies legs of one to three cells by itself |
| `shadow_land`, `shadow_water` | translucent black, dark turquoise | its shadow's colour on land and over `reflects` water |
| `shadow_offset` | `6` | where its shadow lies below its origin |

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
| `Wildgrass.grass.rustle_seconds` | how long each state of a rustle lasts (`0.07`) |
| `Wildgrass.grass.front_of(layer)` | the front layer built for a grass layer, or null |
| `Wildgrass.footprints.prints`, `ground_at(point)` | every print shown; the layer drawn on top at a point |
| `Wildgrass.reflections.of(walker)` | a walker's reflection, a `Sprite2D`, or null |
| `config()` | the footprints' or the reflections' config |

`WgFlyer.advance(delta)` and `WgTwinkle.advance(delta)` move them on by hand (a test).

## See also

- [Set up tiles](Set-up-tiles): custom data layers and how they are read.
- [Name places](Name-places): the banner naming the place on arrival.
- [Add wild Pokémon](Add-wild-Pokemon): the `encounter` data of the same grass.
