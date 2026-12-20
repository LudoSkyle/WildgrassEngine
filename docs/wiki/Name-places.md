This page covers places: zones that name a group of maps, the banner that slides down when the player arrives in a new place, a banner of your own, and the world maps the zones are drawn on.

> **Example:** the town, its houses and its Pokémon Center all belong to the zone `bell_town`, named "Bell Town". Leaving Route 1 for the town, a wooden banner reading "Bell Town" slides down at the top left; going into a house shows nothing, since the name is the same.

## Principle

A zone is a `WgZone` resource: what several maps share, first of all a place's name. Each map names its zone in its `zone` field ([Add a map](Add-a-map)). `Wildgrass.zones` (a `WgZonesService`) finds them and shows the banner.

- **The banner shows when the place's name changes**: arriving in a zone whose name differs from the last one shown. Two maps of one zone, or two zones of one name (a house's floors), show nothing.
- It shows once no transition covers the map: after a door's fade, after the title's fade into the game; at once when crossing into a linked map.
- **A zone needs no data**: a map whose zone has no resource, or a zone with no name, shows no banner, and nothing is logged.
- The banner is the screen `location_banner` (a `WgLocationBanner`), but never on the screens' stack: it takes no key, stops no one, and is drawn under every screen.
- The zone is also recorded as where a Pokémon was caught, and its name is the place a saved game's card shows ([Save the game](Save-the-game)).

## Where things go

| What | Where | Format |
|---|---|---|
| A zone | `res://zones/<id>.tres` | `WgZone` resource |
| Its name | your translations | a text key, `zone.bell_town.name` |
| A banner of your own | `res://screens/location_banner.tscn` (any path) | scene, root extending `WgLocationBanner` |
| A world map | `res://world_maps/<id>.tres` | `WgWorldMap` resource |

The folders are the project settings *wildgrass/paths/zones* and *wildgrass/paths/world_maps*. A Studio project's zones and world maps are written by the import, a zone's banner style `panel_<number>`: see [Studio: import a project](Studio-Import-a-project).

## Steps

1. **Create the zone.** In the FileSystem dock, right-click `res://zones/`, *New Resource…*, choose `WgZone`, save it as `bell_town.tres`. Set:
   - `id`: `bell_town`;
   - `name`: `zone.bell_town.name`, a key your translations give ([Translate your game](Translate-your-game));
   - `banner`: `wood`, the style your banner draws (the engine's draws every style alike);
   - `shows_banner`: on. Off: arriving shows no banner, though the place keeps its name.
   - `world_maps`: the world maps it is drawn on, `kanto` first; `position`: the player's cell on them while in it, (-1, -1) for the zone's first cell;
   - `maps`: the maps it covers, and `encounters`: its encounter tables' ids, for where a species lives (below);
   - `fly_point`: where Fly lands once the zone is visited, `{"map": &"town", "cell": Vector2i(12, 8)}`; empty: Fly cannot go there ([Show the party and summary](Show-the-party-and-summary)). A Studio zone's `warp` becomes it, on its first map;
   - `weather`: empty. A weather's id (`rain`) puts it on as the player enters the zone, at full power, and it stays after; `none` takes the weather off ([Add weather](Add-weather)). A Studio zone's forced weather becomes it.
2. **Put the maps in it.** On the root of `town.tscn` and of each of its houses, set `zone` to `bell_town`.
3. **Try it.** Walk from Route 1 (zone `route_1`) into town: the banner slides in over `slide_seconds`, stays `stay_seconds`, slides up. A new name while it shows slides it in again.

## The zones in code

| Call or field | Does |
|---|---|
| `current()` | the zone of the map on screen, or null |
| `find(id)`, `has(id)`, `ids()` | a zone by id (null, logged once, if unknown); whether it exists; every id |
| `register(zone)`, `add_source(read, ids)` | zones made in code, or from elsewhere; they win over the folder |
| `show_banner(zone)` | shows the banner of `zone` now, whatever was shown before |
| `banner` | the banner, made the first time it shows |

Signal `banner_shown(zone_name, style)`. The maps service's `zone_changed(old, new)` says when the zone changes ([Add a map](Add-a-map)).

## A banner of your own

The engine's banner is a `PanelContainer` named `Panel` with a `Label` named `Name`, in Godot's theme. To draw your styles:

1. *Scene → New Inherited Scene…* from `res://addons/wildgrass/maps/location_banner.tscn`, save it as `res://screens/location_banner.tscn`.
2. Extend its script:

   ```gdscript
   extends WgLocationBanner

   const STYLES := {
   	&"wood": preload("res://graphics/banners/wood.tres"),
   	&"cave": preload("res://graphics/banners/cave.tres"),
   }


   ## Draws the banner of `banner_style`: called each time it slides in.
   func _show_style(banner_style: StringName) -> void:
   	var box := get_node(panel) as PanelContainer
   	box.add_theme_stylebox_override(&"panel", STYLES.get(banner_style, STYLES[&"wood"]))
   ```

3. Set the project setting *wildgrass/screens/location_banner* to that scene ([Replace a screen](Replace-a-screen)).

| `WgLocationBanner` field | Default | Meaning |
|---|---|---|
| `slide_seconds` | `0.3` | seconds to slide in, and out |
| `stay_seconds` | `2.2` | seconds it stays |
| `margin` | `8` | its distance from the top-left corner, in pixels |
| `panel` | `Panel` | the `Control` that slides |
| `label` | `Panel/Name` | the `Label` showing the name |

`zone_name`, `style`, `phase` and `is_showing()` say what it shows; `config` is the engine's config registry, for a banner reading a config of its own. A static `_prepare(services)` is called once as the game starts, to read ahead what its first showing needs.

## See also

- [Add a map](Add-a-map): the map's `zone` field.
- [Replace a screen](Replace-a-screen): replacing a screen by a project setting.
- [Set up a quest](Set-up-a-quest): the other banner over the map.

## World maps

A world map is a `WgWorldMap` resource: a region's picture cut into cells of 8 × 8 pixels, each cell a zone or none. A screen of yours draws it; `Wildgrass.zones` keeps where the player is on it and where a species lives.

| `WgWorldMap` field | Meaning |
|---|---|
| `id` | its id, `kanto` |
| `name` | a text key: the region's name |
| `image_path` | its picture |
| `width` | how many cells a row has |
| `grid` | the zone of each cell, row by row; empty for none |

`height()` is its rows, `zone_at(cell)` the zone of a cell (empty outside), `cells_of(zone)` a zone's cells, row by row.

- **Entering a zone** visits it, and visits its first world map, which becomes the player's.
- **The player's cell**: the zone's `position`, else its first cell. The zone is the last one entered with a banner, else the current one.
- **Where a species lives**: every cell of a zone whose encounter tables hold it, whatever their conditions, and of a zone where one of its roaming Pokémon stands; that roaming Pokémon is then spotted ([Make a Pokémon roam](Make-a-Pokemon-roam)).

| Call | Does |
|---|---|
| `world_map(id)`, `world_map_ids()` | a world map by id (null, logged once, if unknown); every id, in natural order (`map_2` before `map_10`) |
| `register_world_map(world_map)`, `add_world_map_source(read, ids)` | world maps made in code, or from elsewhere |
| `is_visited(zone)`, `is_world_map_visited(id)` | whether the player entered that zone, or a zone on that world map |
| `player_world_map()` | the world map the player is on: the script's, else the current zone's first, else the first known |
| `player_cell(id)` | the player's cell on world map `id`; (-1, -1) if it is not the player's |
| `set_world_map_position(cell, id)`, `reset_world_map_position()` | puts the player at a cell, on world map `id` or its zone's, until the next warp; gives the zone's back |
| `add_world_map_marker(icon, id, cell, origin_x, origin_y)`, `remove_world_map_marker(icon, id, cell)`, `world_map_markers(id)` | a script's pictures on a world map: `center` on the cell's centre, `base` on its edge |
| `habitat(species, id)` | the cells where `species` lives on world map `id` |
| `fly_cells(id)`, `can_fly_to(zone)` | the cells of world map `id` Fly may go to (zones visited with a `fly_point`); whether Fly may go to that zone |
| `roamer_cells(roamer, id)` | the cells of world map `id` where a roaming Pokémon stands; nothing marked spotted |
| `best_world_map(species)` | the world map most of its zones are on; with none, the player's |

All of it is saved with the game.

### The world map screen

The screen `world_map` (a `WgWorldMapScreen`, *wildgrass/screens/world_map*) shows a world map in Godot's theme. Open it with `Wildgrass.screens.open(&"world_map", {"mode": &"view"})`, or `{"mode": &"habitat", "species": &"rattata"}` (with `form` and `female` for the icon a look shows):

- **`habitat`**, opened by a Pokédex entry's `habitat` key ([Set up the Pokédex](Set-up-the-Pokedex)): the world map the species lives on best, its cells shown, the entry's form and gender passed on; "Unknown Zone" with none there.
- **`view`**, the town map: the player's world map, or the one argument `world_map` names (`{"mode": &"view", "world_map": &"worldmap_1"}`). Opening it marks every roaming Pokémon spotted; each one's zone shows, its icon on one of the zone's cells drawn at random, and a script's markers too.
- **`fly`**, opened by Fly: the cells of the zones visited with a `fly_point`, in `fly_color`. Confirm on one closes the screen, that zone in `flown_to`; elsewhere, nothing. Cancel leaves `flown_to` null.

The directions move the cursor a cell, naming the zone under it (`...` on none); `zoom_action` halves the map; `next_map_action` goes to the next world map visited. Cancel closes. On the town map, no key makes a sound.

The mouse: hovering a cell puts the cursor there, the map staying where it is; a click there is confirm. The right button closes; the wheel does nothing. A map drawn your way overrides `cell_at(at)`, the cell at a place in the area (`NO_CELL` off the map), and `_show_pointed()`, the cursor shown on its cell without moving the map.

| Field | Meaning | Default |
|---|---|---|
| `cell_size` | a cell's side in the picture's pixels | `8` |
| `zoom_action`, `next_map_action` | input actions; empty: the key does nothing | `ui_focus_next`, `ui_focus_prev` |
| `zoomed_out` | the map's scale zoomed out | `0.5` |
| `cells_color` | the colour of the cells shown | red |
| `fly_color` | the colour of the cells Fly may go to | purple |
| `markers_folder` | where a marker's picture `<icon>.png` is, in the game's pictures | `interface/worldmap/icons/` |
| `unknown_text`, `next_map_text`, `zoom_text` | `wg.world_map.unknown_zone`, `wg.world_map.next_map`, `wg.world_map.zoom` | |

`mode`, `species`, `world_map`, `cursor`, `player_cell`, `cells` and `roamers` say what it shows; `show_map(id)`, `move(step)`, `toggle_zoom()` and `next_map()` act. To draw it your way, inherit the scene and override `_draw_map()`, `_draw_markers(layer)`, `_draw_cursor()` or `cursor_limit()`, then set *wildgrass/screens/world_map* to it ([Replace a screen](Replace-a-screen)).

A menu entry of your game opens it in `view` ([Add a menu entry](Add-a-menu-entry)). In a Studio project, the Town Map's script `world_map(:view)` opens it, and `$env`'s words put the player and markers on it ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)). Studio's look draws it as Studio does: `studio_world_map_screen` ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
