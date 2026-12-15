# Feature 38 — The world map: where a species lives, the town map

Status: agreed (2026-12-15), the zoom's anchor to be checked on a capture.

One screen, `world_map`, with two modes:

- **`habitat`**: opened from a Pokédex entry. It shows where a species
  lives, its cells pulsing red.
- **`view`**: the town map, opened by Studio's Town Map item or by a
  game's menu entry. It shows where the player stands.

Fly's mode (`fly`) is left for later; the screen keeps room for it. Today
the engine has no world map: the Pokédex entry's habitat key is greyed
(SSC-054), and the Town Map item closes the bag and logs `world_map` as a
missing word.

Four pull requests, in this order:

| # | Piece | What it brings |
|---|---|---|
| 1 | **Data** | world maps imported; a zone's world maps, cell, maps and wild groups; the zones visited and the world maps visited, saved |
| 2 | **The screen** | `WgWorldMapScreen` in both modes, in Godot's default theme; the Pokédex entry's `habitat` key |
| 3 | **Studio's look** | `WgStudioWorldMapScreen`, exact to the reference; SSC-054's key no longer greyed |
| 4 | **Studio's words** | `world_map(:view)` and the world map's script words; the Town Map item works |

## What the reference does

### Its data

- **A world map**: `id`, `db_symbol`, `image` (under
  `graphics/interface`), `grid[y][x]` (a zone id, or -1 for none), and
  `region_name` (a text).
- **A zone**: its `maps`, its `worldmaps` (ids), its `position` (a cell,
  optional), its `warp`, its `wild_groups`.
- **The game state**: the zones visited, the world maps visited, the
  current zone, and the master zone (the last one entered with a panel).
  On entering a zone, it is marked visited, and so is its first world map,
  which becomes the player's.
- **The map shown for the player**: the world map a script set, else the
  zone's first world map, else 0.
- **The player's cell**: the cell a script set, else the master zone's (or
  else the current zone's) `position`, else the first cell of the grid
  holding that zone, scanning row by row. On a world map other than the
  player's, there is no marker and the cursor starts at (0, 0).
- **The map shown for a species**: the world maps of every zone whose wild
  groups hold the species. The most frequent one wins; on a tie, the first
  one seen. With none, the player's map is shown.
- **A species' cells**: every cell of a zone whose groups hold the species
  (no filter on form, tool, time or condition), and every cell of a zone
  where a roaming Pokémon of the species stands. A roamer found this way is
  marked spotted.

### The screen (320 × 240)

- **Background**: `worldmap/background_animated` drifts 0.5 px right and
  down each frame, wrapping every 16 px. Over it, `background_map`.
- **Map area**: 257 × 168 at (49, 37). It holds four layers, all moved
  together: the map, the zones, the markers and the cursor. A cell is
  8 × 8.
  - A map smaller than the area is centred, rounded down.
  - A larger map scrolls so that the cursor stays at (120, 76) of the area
    until the map's edge, moving 2 px a frame.
- **Frame**: `worldmap/frame` over everything.
- **Cursor**: `worldmap/cursor`, two 8 × 8 frames, switching every 30
  frames. It moves on held directions, diagonals too, one cell in 5
  frames, taking no input meanwhile. It stays within the map picture.
- **Player marker**: `worldmap/player_icons/<sheet>_<m|f>`, or `default`,
  centred on its cell.
- **Zone cells**: one 8 × 8 tile of `worldmap/zones` per cell, picked by
  its neighbours (16 cases), tinted red. The tint's alpha is
  `(300 + c) / 500`, with `c` going 0 → 100 → -1 → 100…, a 202-frame cycle.
- **Info box** (colour 10, font 0):
  - the Pokémon's icon centred at (28, 123) in habitat mode, or the Town
    Map's icon at (13, 106) in view mode;
  - the name of the zone under the cursor, centred in (10, 16), 132 wide:
    "Place" at first, `...` on a cell with no zone, and a zone not visited
    still named;
  - the region's name, upper-cased and bold, right-aligned in (150, -2),
    150 wide;
  - the key hints: Y "Next map" at (40, 221) / (60, 219), X "Zoom +/-" at
    (190, 221) / (210, 219).
- **"Unknown Zone"**: a `message` window, 200 × 30 at (76, 77), shown in
  habitat mode when the species has no cell on the map shown, even if it
  lives on another one.
- **Keys**:
  - B closes, or in habitat goes back to the entry with the cancel sound;
  - X zooms the four layers between 1 and 0.5;
  - Y goes to the next visited world map, if there is one;
  - A does nothing, but in habitat plays the decision sound.
  - Moving, zooming and changing map make no sound.
- **Opening and closing**: crossfade in and out over 16 frames.
- **View mode only**:
  - each roaming Pokémon's zone pulses, with its icon
    (`worldmap/pokemons_icons/<its sheet>`) on a random cell of the zone;
  - opening marks every roamer spotted;
  - a script's own markers (`worldmap/icons/<name>`) stand at their cells.

## What we do

### Piece 1: the data

- **`WgWorldMap`**, a resource: `id`, `name` (a text key), `image` (a
  path), `grid` (a `PackedInt32Array` row by row, with its width).
  - Registered in `Wildgrass.zones` (`world_map(id)`, `world_map_ids()`),
    with a source as zones have.
  - Studio's importer writes them from `Data/Studio/worldmaps`, keyed by
    `dbSymbol`, the later file winning as in the reference.
- **`WgZone`** gains:
  - `world_maps: Array[int]`;
  - `position: Vector2i` (-1, -1 for none);
  - `maps: Array[StringName]`, the engine's map ids;
  - `encounters: Array[StringName]`, its wild groups as the engine's
    encounter tables.
  - Studio's zones fill them.
- **Visited**: `Wildgrass.zones` keeps the zones visited and the world
  maps visited, saved with the game. Entering a zone marks it, and marks
  its first world map, which becomes the player's.
- **Script settings**: `set_world_map_position(cell, map)` and the
  markers per world map, also saved; a warp clears the position, as in the
  reference.
- **The lookups**:
  - `zones.habitat(species, map)`: the cells, roamers counted and marked
    spotted;
  - `zones.best_world_map(species)`;
  - `zones.player_world_map()`;
  - `zones.player_cell(map)`.
  - All follow the reference's rules above, with no condition filter.

### Piece 2: the screen

- **`WgWorldMapScreen`** (`world_map`), with arguments `mode` (`habitat`,
  `view`) and `species` (habitat). It draws with Godot's default theme and
  works without Studio.
- **The Pokédex config** gains the action `habitat` (Studio's A). On an
  entry it opens the screen with the decision sound; an unseen species
  gets the buzzer, as in the reference. Cancel comes back to the entry.
- **A game's menu** may add an entry that opens the screen in `view`
  mode; the wiki shows how. The Sample's own entry is the sample-scripts
  session's.

### Piece 3: Studio's look

- **`WgStudioWorldMapScreen`**, every number above, read from the
  reference's code; its pictures from `graphics/interface/worldmap`,
  copied by the importer.
- **SSC-054** changes: the habitat key is shown like the others.

### Piece 4: Studio's words

- In a new file next to `studio_script_context.gd` (which is at 939/1000
  lines):
  - `world_map(:view)` opens the screen in view mode (`:fly`, for now,
    logs once and opens view);
  - `$env.set_worldmap_position(x, y, id)`, `$env.reset_worldmap_position`;
  - the markers' words.
- **The Town Map item's** common event then works.

## Where the reference is wrong, and what we do

- **Hidden buttons stay clickable in the Dex.** The Pokédex's hidden key
  buttons still take clicks under the map. Not reproduced.

  Why: Better than the reference: a click lands only on what shows.
- **The list of world maps counts one more than there are** (its
  "undefined" entry). This changes nothing visible; the engine counts
  the real ones.
- **The Sample's zones list no world map**, so its map never changes and
  Y never does anything. The Sample keeps this as Studio has it.

## Decisions (2026-12-15)

1. **The zoom's anchor: a fact to check.** At 0.5 the reference draws the
   four layers at half size in the same area. Whether from the top-left
   corner or from the centre is in native code. The top-left is assumed
   until a capture of Studio's town map zoomed out settles it.
   - What the capture should show: with the cursor on the map's top-left
     cell, zoomed out, that cell at the area's corner (49, 37) means the
     top-left; at about (113, 79), a quarter of the area in, means the
     centre.
   - Piece 3 is not closed on this point until the capture is in.
2. **The roamers' icons** stand on a random cell of their zone, drawn
   each time the map opens, as the reference. Kept.
3. **Fly** is not in this feature. The `fly` mode, its purple tint and
   common event 15 come with the Fly field move.
4. **The roamers** are read through `WgRoamer`'s own API (its map, its
   species); an accessor it lacks is added in `wild/`. Marking one
   spotted goes through the method that exists for it.
5. **The menu's map entry** is the Sample's (sample-scripts), not the
   engine's.

## Not here

- Fly's mode.
- The `view_wall` mode (only a direct scene call opens it).
- A world map editor.

## Tests

- Each lookup: the most frequent world map and its tie, a roamer's cells,
  the player's cell from a position, from the grid, or set by a script.
- Visited zones and maps saved.
- The screen in both modes: keys, the next visited map, "Unknown Zone".
- Studio's look: every place and timing (the cursor's 5 frames and 30-frame
  blink, the 202-frame pulse, the scrolling and centring with Ruby's floor
  division).
- Studio's import of the Sample's world maps.

## Docs

- Spec pages: maps (zones), Pokédex, Studio screens, Studio.
- Wiki: Set up zones, Set up the Pokédex, a new page for the world map,
  Draw screens as Studio, and Write scripts by hand.
