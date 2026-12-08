This page covers linked maps: maps shown against each other's sides and walked into with no door and no transition.

> **Example:** Route 1 lies north of the town. Walking up the town's main street, the player sees the route's grass above, keeps walking, and is on Route 1; its music starts, with no fade.

## Principle

A map lists the maps shown against its sides in its `links`, each a `WgMapLink` resource. The current map is shown with its neighbours around it; when the traveller ends a step inside a neighbour, that neighbour becomes the current map.

- **Each map declares its own links.** The link back is never guessed: the town links north to the route, the route links south to the town, with opposite offsets.
- **Both maps need a `size`** (in tiles): the engine places a neighbour from it.
- **One ring only**: the neighbours of a neighbour are not shown. Once the player crosses, the new map's missing neighbours load in the background and appear as soon as they are read.
- **Neighbours are full maps**: they process, their characters move.
- **The crossing is done by the player itself**: the player scene ([Make the player walk](Make-the-player-walk)) calls `Wildgrass.maps.cross()` after each step. Call it yourself only for a traveller of your own that is not a `WgWalker`.
- A linked map is no camera box: the camera follows the player freely over every map, and shows the game's clear colour beyond them.

## Where things go

| What | Where | Format |
|---|---|---|
| A link | the `links` array of a `WgMap` | `WgMapLink`, a sub-resource of the map |

## Steps

1. **Size both maps.** Select the root of `town.tscn` and set `size`, say `(52, 40)`; on `route_1.tscn`, `(40, 30)`.
2. **Give the ground a negative z index.** Every ground `TileMapLayer` of both maps at *Z Index* `-1` or lower. Maps draw one after the other: at `0`, the lower map's ground would cover half of the player as it crosses the seam.
3. **Link the town to the route.** On the town's root, in `links`, add an element, *New WgMapLink*, and set:
   - `side`: `North`, the side of the town the route touches;
   - `map`: `route_1`;
   - `offset`: `6`, the tiles the route is shifted right (for `North` and `South`; down for `East` and `West`).
4. **Link the route back.** On `route_1`'s root, a `WgMapLink` with `side` `South`, `map` `town`, `offset` `-6`.
5. **Walk across.** Leave the town by its top edge where the route is drawn: the route becomes the current map. Its `zone` banner shows if its place name differs ([Name places](Name-places)), its music plays.

Cells beyond an edge with no link are outside every map: solid. Doors still lead anywhere ([Connect maps with doors](Connect-maps-with-doors)).

## The `WgMapLink` fields

| Field | Default | Meaning |
|---|---|---|
| `side` | `North` | the side of this map the linked map touches: `North`, `East`, `South`, `West` |
| `map` | empty | the linked map's id |
| `offset` | `0` | tiles the linked map is shifted right (north, south) or down (east, west) |

## What a crossing does

1. the neighbour becomes `Wildgrass.maps.current`; the traveller moves into its `Entities`, keeping its place, facing and step; the camera does not move;
2. signal `zone_changed(old, new)` if the zone differs;
3. signal `map_changed(map)`, with `is_crossing` true meanwhile: a crossing, not a warp;
4. the maps the new one does not link to are freed; its missing neighbours load in the background; `is_loading_neighbours` is true until signal `neighbours_loaded`.

No transition, no `traveller_arrived`. A warp puts its map back at the origin; a crossing moves no map, so the current map can stand anywhere: use `Wildgrass.maps.rect(map)` for a map's rectangle in the world.

| Call | Does |
|---|---|
| `cross()` | if the traveller stands in a neighbour, makes it the current map; false otherwise |
| `map_at(global_position)` | the map shown there, the current one or a neighbour, or null; a map with no size covers everything |
| `neighbours` | the maps shown around the current one |
| `rect(map)` | the map's rectangle in the world, from its `size` |
| `is_crossing`, `is_loading_neighbours` | what is under way |

## What goes wrong

| Case | Result |
|---|---|
| links on a map without `size` | error; the map shows alone |
| an unknown linked map, or one without `size` | error; that side stays closed |
| an empty link, a map linked to itself | error; the link is ignored |
| the same map linked twice | error; the first link is kept |
| no link back, or offsets that disagree | warning; shown anyway |
| two neighbours overlapping | warning; `map_at()` returns the first |

These go to the log's `maps` channel ([Read the log](Read-the-log)).

## See also

- [Add a map](Add-a-map): the map's fields and warps.
- [Make the player walk](Make-the-player-walk): the camera on linked and unlinked maps.
- [Studio: import a project](Studio-Import-a-project): a Studio project's maps are imported with their links.
