# Feature 3 — Walking

Status: implemented.

Characters that walk cell by cell: the player with the keyboard or a pad,
later the characters of the map (feature 6) through the same API. Covers
facing, steps, running, ledges, ice, levels, the player's doors and seams, the
animation contract and the camera. Talking to what you face is feature 4;
followers are feature 19.

## A walker

`WgWalker` (`Node2D`) is the root of a character scene the game makes:

```
Player (WgWalker)
├── Sprite (AnimatedSprite2D)   any size, offset so the feet sit on the cell
├── Shadow (Sprite2D)           optional: shown while jumping
├── Camera (WgCamera)           player only
└── Input (WgPlayerInput)       player only: its controller
```

Its origin is the centre of its cell. Wherever it is put (a spawn point
snapped to the grid's corner, say), it moves to that cell's centre: when it
enters the game, and when a warp or a reload places it.

| Field | Default | |
|---|---|---|
| `facing` | down | |
| `level` | `0` | see tiles: levels and bridges |
| `sprite` | `Sprite` | the `AnimatedSprite2D` |
| `shadow` | `Shadow` | shown while jumping, if present |
| `jumps` | `true` | jumps ledges |
| `slides` | `true` | slides on ice |
| `through` | `false` | blocks no one, blocked by no character |
| `pace` | `0` | its walking pace; 0: the config's (feature 6) |
| `reflects` | `true` | shows its reflection over water (feature 18) |
| `ground_offset` | `8` | its ground line below its origin, where water mirrors it |
| `prints` | `true` | leaves prints in sand (feature 18) |
| `rustles` | `true` | rustles the tall grass it walks into (feature 18) |
| `always_stepping` | `false` | its walk plays all the time, standing too, at one cadence whatever its pace (a Pokémon); still while it slides |
| `passes_walls` | `false` | goes through any tile, edge or ledge while there is a map (RPG Maker's `through`, with `through` for walkers) |
| `fixed_direction` | `false` | keeps its facing when it steps or turns |
| `walk_animation` | `true` | moves its legs as it walks; else it glides |
| `on_top` | `false` | drawn over the map and the walkers (`z_index` `ON_TOP_Z`, 100) |
| `below` | `false` | drawn under the walkers of its level, over its ground (`z_index` 2L − 1, a deck's: after it if later in the tree): what lies on the floor; `on_top` wins |

```gdscript
walker.turn(Vector2i.LEFT)
walker.step(Vector2i.LEFT)                 # false if refused (bumped)
walker.step(Vector2i.LEFT, true)           # running
walker.step(Vector2i.UP, false, false)     # backing away: keeps its facing
walker.step(Vector2i(1, 1))                # a diagonal
walker.jump_by(Vector2i(2, 0), 0.3)        # 2 cells right, 0.3 s in the air
await walker.step_finished
walker.cell                                # Vector2i
walker.is_moving
```

Signals: `turned(direction)`, `step_started(from, to)`,
`step_finished(cell)`, `bumped(direction)` (once per push against an
obstacle). The walkers service relays every walker's
`walker_left(walker, cell, direction, running)` as a step starts and
`walker_entered(walker, cell)` halfway into its last cell, and gives them
all (`all()`).

## Steps

- **A step always goes to its end.** `step()` is refused while one runs.
- **Who decides the next step** is the walker's controller: a child extending
  `WgWalkerController`, asked every frame while the walker is free, and again
  at once when a step ends during a frame, with the time left, none
  included: a step ending right at a frame's end (every step, at 60 frames
  a second and a pace of 7.5) is followed in that frame, never a frame
  standing between two steps. A held key never stops between cells: after
  any time T, the walker has gone pace × T, however the frames fall. `WgPlayerInput` is one; feature 6 adds others.
- **The pace is chosen when a step starts**: walk (the walker's `pace`, else
  the config's) or run, in cells per second (the `movement` config), then the
  filter hook
  `step_pace(pace, walker, direction, running)`: a bike changes it there.
- `Wildgrass.tiles.can_step()` decides, with the walker passed to its hook: a
  surfboard allows water there. Refused: `bumped(direction)`, the walker faces
  that way and plays its walk in place.
- **A step reserves its target cell, on the level it reaches**: two walkers
  never go to the same cell. Walkers block each other through the tiles'
  `can_step` hook, except that a walker may step into a cell another is
  leaving (feature 6); an interactable that `blocks` (an item on the ground,
  feature 8) blocks its cells the same way; `Wildgrass.walkers.at(cell, level)` finds who stands
  there. `walker.destination` is the cell it ends on, `walker.heading` the
  direction of its step, `walker.can_step(direction)` whether a step would
  start; `step_progress` (0 to 1), `step_seconds`, `destination_level` and
  `step_count` describe its step. `walker.place_at(cell, level, facing)`
  puts it on a cell at once (a loaded game, a scene).
- **The level changes** as `Wildgrass.tiles.level_after()` says, and
  `z_index` is twice the level: 0 on the ground, 2 on a level 1 deck. Draw a
  deck of level L at `z_index` 2L − 1, and what covers every walker (roofs,
  treetops) above twice the highest level.
- **A diagonal** goes if one way round its corner is free, the vertical
  first (RPG Maker's rule). It turns the walker only if it faced the opposite
  side of one of its two ways: toward the other one.
- **`jump_by(offset, seconds, height)`** jumps any number of cells, none for
  a hop in place, as RPG Maker's jump: facing the way it goes furthest, onto
  a cell it may stand on, else not at all.
- A warp or a reload during a step abandons it, gives the cell back and puts
  the walker on its new cell. Freed, a walker gives its cells back.

## Ledges and ice

- **Ledge**: a tile whose `jump` data (`Vector2i`) is the direction of the
  step, solid (a ledge drawn as a wall) or one the walker could step into
  (Studio's: open, closed by an edge on its far side only). A step that way
  never walks onto it: the walker jumps it and lands one cell beyond, on a
  cell it may stand on; the edge between the ledge and the landing is its
  lip, jumped over (`Wildgrass.tiles.can_jump()`). One step of two cells, at
  `jump_pace`; the sprite rises in an arc of `jump_height` pixels while the
  node stays on the ground (sorting, camera, shadow). Nowhere to land, an
  edge before it, someone on it or on the landing: a bump, the walker staying
  where it is. From the sides, or for a walker that does not jump, an open
  ledge is a cell like any other; it is the ground's: a walker on a deck
  above it walks over it. Paths searched (`walk_to`, Studio's
  `find_path`) jump ledges the same way.
- **Ice**: `ice` data. A step that leads onto ice starts a slide: the walker
  goes on in the direction of that step, legs still, at its pace, until a step
  is refused or it lands off the ice. Nothing is asked of its controller
  meanwhile. `slides = false`: walks on ice as anywhere.

## The player

`WgPlayerInput` drives its walker:

- **Tap to turn, hold to walk**: from a standstill, a direction pressed turns
  the walker; still held after `hold_seconds`, it walks. While walking, a held
  direction steps on at once.
- **The last direction pressed wins**; released, the one still held takes
  over.
- **Run** while the run action is held, decided at each step.
- **Nothing is read** while a screen is open, a warp runs, or the walker
  slides.
- **After a door, the way back is blocked, and only it**: the direction that
  would take the player back (into the door, or out of the exit it arrived
  on), if held on arrival, is ignored until released. Any other held direction
  walks on into the new map.
- Actions are named in the `movement` config (`ui_up`, `ui_down`, `ui_left`,
  `ui_right`, `run` by default) and bound in Godot's input map.

The traveller (`Wildgrass.maps.traveller`) also, on its own:

- lands on a **contact door** → `Wildgrass.maps.use(door)`; else a trigger
  (feature 6), then maybe a wild Pokémon (feature 14);
- tries to step off an **exit door** in its direction → uses it instead of
  stepping, even toward a wall;
- lands anywhere → `Wildgrass.maps.cross()`: linked maps;
- arrives through a warp → faces the direction given.

A door is found by the cell it stands in: one door per cell. A passage of
three cells is three doors, each to its own point.

Crossing a seam takes the traveller out of the tree and back: its facing,
level, reserved cell and animation frame carry on.

## Animation

Animations of the `AnimatedSprite2D`, named `<state>_<direction>`:

| State | When | If missing |
|---|---|---|
| `idle` | standing | first frame of `walk`, paused |
| `walk` | walking, bumping | — |
| `run` | running | `walk`, faster |
| `turn` | turning in place, not looping | none: straight to `idle` |
| `jump` | jumping | `walk` |

Directions: `down`, `up`, `left`, `right`. The filter hook
`walker_animation(state, walker)` may name another state: `bike`, `surf`.
The walk animation runs on from step to step, so feet alternate; it is drawn
for the walk pace and sped up with the pace. A walk or run of four drawings
or more (a standing one, a foot, standing, the other foot) started from
rest starts on a foot, the other one than the last time: started on the
standing drawing, a character standing between steps (an event moving by
itself) seemed to slide, frozen, at each step's start, as the reference's.
One started while another step's plays (turning while walking, walking to
running) goes on with the same drawing. The movement config's `cadence`
([pace, drawings a second] pairs) sets how fast the drawings go at each
pace, as a game draws its characters: Studio's grow slower than the pace
(at speed 3, walking, 6.7 a second; at speed 4, running, 8.6), where
twice the pace twice as fast made a runner's legs flail.

`WgCharacterSprite` given another sheet (the player's look going from its
walk's sheet to its run's) goes on with the same animation, drawing and
progress, playing or not, as the reference's character keeps its drawing
when its sheet changes; only an animation the new sheet lacks starts again
on its first row's `idle`. Built anew, it showed its first row, facing
down, for a frame each time the player started or stopped running.

## Camera

`WgCamera` (`Camera2D`) follows its walker.

- **A map with links**: no limits; beyond the maps, the game's clear colour.
  A crossing never moves the camera.
- **A map without links** (a room, a cave): limited to the map; narrower than
  the screen on an axis, centred on it. Limits change only with a warp, under
  its transition.
- A map without a size: no limits.

## Config

`config/movement.json`:

```json
{
	"walk_pace": 4, "run_pace": 8, "jump_pace": 5, "jump_height": 8,
	"hold_seconds": 0.12,
	"actions": { "up": "ui_up", "down": "ui_down", "left": "ui_left", "right": "ui_right", "run": "run", "interact": "ui_accept", "menu": "ui_cancel", "shortcuts": "ui_focus_prev" }
}
```

Paces are cells per second. A pace or a length not positive is logged and
reset; an action missing from the input map is logged once, an empty one
is no key. `shortcuts` opens the registered items' screen (feature 8).

## Tests

Walkers, maps and TileSets are built by the tests, with their own services;
time is advanced by hand and input simulated with Godot's input actions.
Covered: snapping to a cell, steps and their end, distance after any split of
time, paces and the pace hook, a step during a step, bumps, backing away,
reservations between two walkers and across levels, `through`, `z_index`,
ledges both ways and with nowhere to land, open ledges (jumped their way,
walked onto from the sides, refused with nowhere to land, off the map, onto
someone or behind an edge, a deck above them, paths over and round them),
slides and how they end,
`slides = false`, tap and hold, the last direction pressed, running, input
while a screen is open or a warp runs, missing actions, the way back after a
door, doors of both kinds, crossing a seam and what survives it, steps cut by
a warp or a reload, settling on arrival, facing after a warp, every
animation, its fallback, feet carrying on between steps, the animation hook,
camera limits and centring, config errors; a walker `below` on any level,
`on_top` winning; diagonals round either side of
their corner and how they turn, jumps by any offset (landing, facing,
refused), passing walls on the map and not off it, a fixed direction, a walk
without animation.
