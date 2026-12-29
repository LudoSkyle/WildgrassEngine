This page covers the player scene: walking cell by cell, running, ledges, ice, bridges, the animations, the camera, the `movement` config, and moving any walker in code.

> **Example:** the player holds the arrow keys to walk through town, holds the run key to run, jumps down a ledge on Route 1, slides across the ice of a cave until a rock stops it, and the camera stops at the walls of the player's bedroom.

## Principle

The player is a scene whose root is a `WgWalker` (a `Node2D` that walks cell by cell), set as `Wildgrass.maps.traveller`. Its child `WgPlayerInput` reads the keys; its child `WgCamera` follows it. The same `WgWalker` is the root of every character of the maps ([Add an NPC](Add-an-NPC)).

- **A step always goes to its end**, from a cell's centre to the next. A step asked for during one is refused.
- **Tap to turn, hold to walk**: a direction tapped from a standstill only turns the player; held longer than `hold_seconds`, it walks. The last direction pressed wins. The run action held makes each step a run.
- **`Wildgrass.tiles.can_step()` decides each step** ([Set up tiles](Set-up-tiles)); walkers never share a cell. A step refused is a bump: the walker faces that way and plays its walk in place.
- **The traveller, on its own**: steps onto a contact door and goes through it, steps off an exit door, crosses into a linked map, sets off triggers and wild Pokémon. Nothing is read while a screen is open, a warp runs, or the player slides.
- **Its level** (0: the ground, 1: a bridge's deck) changes as the tiles say; it is drawn at `z_index` twice its level.
- **A swamp** (the tile data `swamp`: 1 its border, 2 deep) slows every walker to `swamp_paces`, running or not, its legs keeping their own pace, and hides its shadow. The player shows its look's `swamp`, `swamp_run` and `sinking` sheets ([Change the player's look](Change-the-player-look)); into the deep swamp it sinks, its `sinking` drawings 3 to 0, and out of it the step waits while it rises, 0 to 3; a step into it may hold it (`swamp_stuck_chance`): each direction pressed that it does not face only turns it, until `swamp_stuck_turns` are done. `Wildgrass.walkers.seed()` fixes that chance.

## Where things go

| What | Where | Format |
|---|---|---|
| The player scene | `res://player.tscn` (any path) | scene, root `WgWalker` |
| Its sheet | `res://graphics/characters/` (any path) | a 4×4 character sheet: columns are steps, rows face down, left, right, up |
| The movement config | `res://config/movement.json` or `.tres` | `WgMovementConfig` |
| The run key | *Project Settings → Input Map* | an action named `run` (made by the engine with *Shift* if missing) |

## Steps

1. **Make the scene.** *Scene → New Scene*, *Other Node*, `WgWalker`; rename it `Player`. Add these children:
   - `Sprite`, a `WgCharacterSprite` (an `AnimatedSprite2D` that cuts a sheet), its `sheet` your player's 4×4 sheet ([Add an NPC](Add-an-NPC) gives its fields);
   - `Camera`, a `WgCamera`;
   - `Input`, a `WgPlayerInput`;
   - optionally `Shadow`, a `Sprite2D` shown only while jumping.

   Save it as `res://player.tscn`.
2. **Choose the run key, if not Shift.** The engine makes the `run` action with *Shift* and the pad's B. For another key, *Project → Project Settings → Input Map*, add `run` and bind it. The arrows are Godot's `ui_up`, `ui_down`, `ui_left`, `ui_right`.
3. **Make it the traveller**, before the first map:

   ```gdscript
   Wildgrass.maps.traveller = preload("res://player.tscn").instantiate()
   ```

   The title screen's new game then puts it on the start map ([Set up the title screen](Set-up-the-title-screen)). Wherever it is put, it moves to the centre of its cell.
4. **Tune the paces** in `res://config/movement.json`:

   ```json
   { "walk_pace": 4, "run_pace": 8, "hold_seconds": 0.12 }
   ```

5. **Try the ground.** A ledge (`jump` tile data) is jumped in one step of two cells, at `jump_pace`, the sprite rising `jump_height` pixels; nowhere to land, it is a bump. A step onto ice (`ice` data) slides on in that direction, legs still, until a step is refused or the walker leaves the ice. An arrow (`arrow` data) slides it its way, the way kept past the arrow until a step is refused or the walker stands on a stop (`slide_stop`); a turning arrow (`arrow_turns`) spins it a quarter left at each cell. Along a side slope (`side_slope`), the walker is drawn higher cell by cell; off its high end it goes a row up, onto it from its top a row down. All are set up in [Set up tiles](Set-up-tiles).

## The walker's fields

| Field | Default | Meaning |
|---|---|---|
| `facing` | down | where it faces |
| `level` | `0` | its level: 0 the ground, 1 a bridge's deck |
| `sprite` | `Sprite` | its `AnimatedSprite2D` |
| `shadow` | `Shadow` | shown while it jumps, if present, unless it wears the config's `shadow` |
| `casts_shadow` | on | wears the `movement` config's `shadow`; off: none, nor its own `Shadow` |
| `jumps` | on | jumps ledges; off: an open ledge is a cell like any other |
| `slides` | on | slides on ice |
| `through` | off | blocks no walker and no walker blocks it |
| `pace` | `0` | its walking pace in cells a second; 0: the config's `walk_pace`. Running keeps `run_pace` |
| `reflects` | on | shows its reflection in water ([Add life to a map](Add-life-to-a-map)); a Studio event only with `[reflection=on]` in its name |
| `ground_offset` | `-1` | its feet below its origin, in pixels: where water mirrors it. -1: it follows the cell, half of it, 8 for cells of 16; another negative is refused, logged |
| `prints` | on | shows the ground's prints (tile data `step_print`): leaves prints in sand ([Show an emotion](Show-an-emotion)) |
| `cycles` | off | rides a bike: shows none of a ground's particles marked `no_bike_particle`. The engine sets it on the player as it gets on a bike, off as it gets off |
| `always_stepping` | off | its walk plays all the time, standing too (a Pokémon) |
| `passes_walls` | off | goes through any tile, edge or ledge while on a map |
| `fixed_direction` | off | keeps its facing when it steps or turns |
| `walk_animation` | on | moves its legs as it walks; off: it glides |
| `on_top` | off | drawn over the map and the walkers (`z_index` 100) |
| `below` | off | drawn under the walkers of its level, over its ground: something lying on the floor; a Studio event with `[z=0]` (or less) in its name |
| `height` | 0 | from 2, raised above its level: meets only walkers within 1 of it, drawn over its level's ([Set up tiles](Set-up-tiles)); a Studio event with `[z=N]` in its name, N from 2 |

## The animations

A `WgCharacterSprite` makes `idle_<direction>` (its first column) and `walk_<direction>` (every column). With a plain `AnimatedSprite2D`, name your animations `<state>_<direction>`, the directions `down`, `up`, `left`, `right`:

| State | When | If missing |
|---|---|---|
| `idle` | standing | the first frame of `walk`, paused |
| `walk` | walking, bumping | none |
| `run` | running | `walk`, faster |
| `turn` | turning in place (not looping) | straight to `idle` |
| `jump` | jumping | `walk` |

The walk goes on from step to step, so the feet alternate. It is drawn for the walk pace and sped up with the pace, unless the config's `cadence` sets the drawings a second at each pace. The filter hook `walker_animation(state, walker)` may return another state (`bike`, `surf`) for a game's own animations.

## The camera

`WgCamera` goes inside the walker it follows.

- On a map **with links**: no limits; beyond the maps, the game's clear colour.
- **Inside** (the map's `outside` off: a room, a cave): no limits either; the camera always follows the player, unless the map's `camera_held` is on.
- On a map **`outside` or `camera_held`, without links and with a `size`**: held within the map; on an axis where the map is narrower than the screen, centred on it.
- On a map with no `size`: no limits.

Limits change under a warp's transition, never during a crossing. `apply_limits()` sets them again for the current map.

**A camera of your own.** The engine calls `apply_limits()` as the player arrives and as it crosses to a linked map: extend `WgCamera` and override it, then set the `Camera2D`'s own limits. This one stops at the sides of a linked map that lead nowhere:

```gdscript
class_name LinkedCamera
extends WgCamera


func apply_limits() -> void:
	super()
	var maps := Wildgrass.maps
	var map := maps.current
	if map == null or not map.outside or map.links.is_empty() or maps.links_off:
		return
	var area := maps.rect(map)
	var sides := map.links.map(func(link: WgMapLink) -> int: return link.side)
	if WgMapLink.Side.WEST not in sides:
		limit_left = floori(area.position.x)
	if WgMapLink.Side.NORTH not in sides:
		limit_top = floori(area.position.y)
	if WgMapLink.Side.EAST not in sides:
		limit_right = ceili(area.end.x)
	if WgMapLink.Side.SOUTH not in sides:
		limit_bottom = ceili(area.end.y)
	force_update_scroll()
```

In the player's scene, put this script on the `Camera` node in place of `WgCamera`. Any other `Camera2D` works too: the engine only shakes and scrolls the one in use.

## The `movement` config

| Field | Default | Meaning |
|---|---|---|
| `walk_pace` | `4` | cells a second, walking |
| `run_pace` | `8` | cells a second, running |
| `run_condition` | none | a story condition the player runs only while it holds, held or with auto run (running shoes a script gives: `"shoes"`); none: always |
| `jump_pace` | `5` | cells a second of a ledge's jump (two cells) |
| `jump_height` | `8` | pixels a jump's arc rises |
| `landing_particle` | none | the particle a jump's landing shows (the reference's `dust`), unless the cell's `landing_particle` names another ([Show an emotion](Show-an-emotion)) |
| `cadence` | none | `[pace, drawings a second]` pairs, read between them; none: the sprite's own speed, scaled with the pace |
| `hold_seconds` | `0.12` | how long a direction is held, from a standstill, before walking |
| `swamp_paces` | `[2, 1]` | cells a second on a swamp's border, then in the deep swamp, running or not |
| `swamp_stuck_chance` | `0.5` | the chance a step into the deep swamp holds the player |
| `swamp_stuck_turns` | `{"x": 4, "y": 7}` | the fewest and most turns that free it |
| `stairs_factor` | `1` | the share of its pace a step on stairs (the tile data `stairs`) goes at; 1: not slowed |
| `stairs_slowest` | `0` | a pace at or under it is not slowed on stairs |
| `still_during_dialogue` | `true` | characters do not move by themselves while a screen is open, a warp runs or the player is talking |
| `patience` | `2` | seconds a scripted walk waits for a cell before giving up ([Make an NPC move](Make-an-NPC-move)) |
| `path_cells` | `400` | cells a path search visits at most |
| `shadow` | none | a picture every walker wears under its feet, at rest and in the air: its first cell of `shadow_grid`, its bottom centre `shadow_drop` pixels under the walker's ground line. Shown with the walker's sprite, as faint (none under a walker with no sprite, as an event with no picture), a quarter smaller each cell of a jump's height, none from four; none while it swims, sinks in a swamp, casts none (`casts_shadow`) or a script hides it (`shadow_shown`). None: walkers show only their own `Shadow`, while jumping |
| `shadow_flag` | none | a flag read as a map is built (and as a walker enters the tree): off, no walker wears the shadow. None: always worn |
| `shadow_grid` | `{"x": 1, "y": 1}` | the cells across and down the `shadow` picture is cut into |
| `shadow_drop` | `0` | pixels its bottom lies under the walker's ground line |
| `actions` | below | the input action of each key |

`actions`: `up` `ui_up`, `down` `ui_down`, `left` `ui_left`, `right` `ui_right`, `run` `run`, `interact` `ui_accept`, `menu` `menu`, `shortcuts` `ui_focus_prev`. Set only those you change; an empty one is no key; one missing from the input map is logged once. See [Change the controls](Change-the-controls).

A pace or a length not positive, a negative `patience` or `hold_seconds`, a `path_cells` below 1, a `swamp_stuck_chance` outside 0 to 1, `swamp_stuck_turns` whose most is under their fewest, a `shadow_grid` below 1 are logged and reset; a `shadow` that is no picture is logged once.

The option `auto_run` (off by default) makes the player run without the key ([Add an option](Add-an-option)); in code, `Wildgrass.walkers.auto_run`.

## Walkers in code

| Call | Does |
|---|---|
| `step(direction, run, face)` | starts a step, running or not, turning to it unless `face` is false; false if refused. A diagonal goes if one way round its corner is free |
| `turn(direction)`, `turn_toward(node)` | turns in place; toward a node, along the axis it is furthest on, the vertical on a tie (`direction_toward(cell)` gives that way) |
| `jump_by(offset, seconds, height, onto_solid)` | jumps any number of cells (none: a hop in place), if it can land there; `onto_solid` lands on a solid cell too (an Acro Bike hop spot). A hop in place sets off nothing under the walker |
| `place_at(cell, level, direction)` | puts it on a cell at once |
| `can_step(direction)` | true if a step would start now |
| `cell`, `destination`, `heading`, `is_moving`, `is_running`, `is_jumping`, `is_sliding` | where it is and what it does |
| `step_progress`, `step_pace`, `step_seconds`, `destination_level`, `step_count` | its step under way |
| `look_offset`, `shadow_offset`, `shadow_shown` | moves its picture or its shadow without moving its cell |
| `WornShadow` | its child `WgWornShadow` wearing the config's `shadow`, first under it; `Wildgrass.walkers.dress(walker)` puts it on or takes it off by the config and its flag now |

```gdscript
var player := Wildgrass.maps.traveller as WgWalker
player.turn(Vector2i.LEFT)
if player.step(Vector2i.LEFT, true):    # running
	await player.step_finished
player.step(Vector2i.UP, false, false)  # backing away: keeps its facing
player.jump_by(Vector2i(2, 0), 0.3)     # two cells right, 0.3 s in the air
```

Signals: `turned(direction)`, `step_started(from, to)`, `step_finished(cell)`, `bumped(direction)` (once per push), `placed(at)`. `Wildgrass.walkers` emits `walker_left(walker, cell, direction, running)` as any walker starts a step and `walker_entered(walker, cell)` halfway into its cell. `walker_moved(walker, cell, how)` tells where a walker comes: `&"step"` or `&"jump"` as it starts toward `cell`, `&"landed"` as a jump ends there, `&"placed"` when it is put there at once. To walk characters along a route or to a cell, see [Make an NPC move](Make-an-NPC-move). `WgPlayerInput.block(direction)` ignores a direction until its key is released.

The filter hook `step_pace(pace, walker, direction, running)` changes a step's pace (a bike); `can_step` lets a step through or not ([Hook into the engine](Hook-into-the-engine)).

## Check it

In a debug build, the pause menu's **Debug** page has a tool that cycles the player's speed and one that lets it walk through walls ([Add a debug option](Add-a-debug-option)). The log's `walking` channel names an input action missing from the input map.

## See also

- [Change the player's look](Change-the-player-look): its sheets as it walks and runs, boy or girl.
- [Add a follower](Add-a-follower): who walks behind the player.
- [Set up tiles](Set-up-tiles): what blocks, ledges, ice, bridges.
