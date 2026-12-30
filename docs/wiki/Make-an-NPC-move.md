This page covers moving characters: wandering and patrolling by themselves, walks in a scene, finding a way round obstacles, leading another walker, routes of steps, and sheet animations.

> **Example:** the professor wanders in his lab; when the player comes in, he walks up to the player, then leads the player to the table of Poké Balls, and a door slides open, its sheet played cell by cell.

## Principle

A character moves in one of three ways, the first that applies winning:

1. **A walk asked by code** (`Wildgrass.walkers.walk()`, `walk_to()`), or a route or path imposed (`WgEventMoveRoute`, `Wildgrass.events.walk_path()`): its controller waits meanwhile.
2. **Its controller** (`WgWander`, `WgPatrol`, your own), or its event page's `move_type`.
3. Nothing: it stands.

- **Cells.** A controller's `area` and `route`, and a route's `rect`, are cells of the character's own map, counted from its top-left. `walk_to()` and `walk_path()` take **world cells**, like `walker.cell`: `Wildgrass.walkers.world_cell(map, Vector2i(3, 4))` turns a map's cell into one.
- Nobody moves by themselves while a screen is open, a warp runs or the player is held (movement config `still_during_dialogue`, true).
- Someone in the way: a walk waits for the cell up to `patience` seconds (2), then gives up.

## Where things go

| What | Where | Format |
|---|---|---|
| Wandering, patrolling | a child of the character | `WgWander`, `WgPatrol` node |
| A route of steps | an event page's `move_route`, or a `WgEventMoveRoute`'s `route` | `WgMoveRoute` resource of `WgMoveStep`s |
| Patience, path size | `res://config/movement.json` | `WgMovementConfig`: `patience` (2), `path_cells` (400), `still_during_dialogue` (true) |

## Steps

1. **Let the professor wander.** Add a child `WgWander` to his scene; set `area` to `Rect2i(2, 2, 6, 3)`, the cells of his lab he stays in.
2. **Walk him up to the player** when the player comes in, from a `WgTrigger` on the doormat (see [Add a sign](Add-a-sign)) or any code:

   ```gdscript
   var professor := Wildgrass.walkers.at(Vector2i(14, 7))
   await Wildgrass.walkers.walk_to(professor, player.cell + Vector2i.UP)
   professor.turn_toward(player)
   ```

3. **Let him lead the player**, the player a step behind, to the table:

   ```gdscript
   Wildgrass.walkers.lead(professor, player)
   await Wildgrass.walkers.walk(professor, [Vector2i.UP, Vector2i.UP, Vector2i.RIGHT])
   Wildgrass.walkers.let_go(professor)
   ```

4. **Play the door's sheet**, columns 0 to 3 of row 0, 4 ticks each (60 ticks a second):

   ```gdscript
   door.animate_sheet([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], 4)
   ```

## Moving by themselves

`WgWander`: after each pause, turns to a random direction and, most of the time, steps that way. It never leaves its map, its area or its tiles, never steps onto a ledge or ice.

| Field | Default | |
|---|---|---|
| `pause` | `(1, 3)` | seconds between two gestures, at least and at most |
| `step_chance` | 0.7 | how often a gesture is a step, not only a turn |
| `area` | empty: anywhere | cells of its map it stays in |
| `tile_data` | empty: any | it stays on tiles whose custom data of that name is set (`grass`) |
| `layer` | empty: any | a layer of its map (path from the map): it stays on the cells that layer draws |
| `random_seed` | 0: random | a seed, for a wander that plays the same again |

`WgPatrol`: walks to each cell of its `route` (cells of its map) in turn, in a straight line (across, then along), and loops; waits while someone is in the way. A point off its map is logged and skipped.

An event's page moves it with `move_type` (`RANDOM`, `APPROACH` toward the player, `ROUTE`), `move_speed` and `move_frequency` (see [Add an event](Add-an-event)).

## Walks in a scene

`Wildgrass.walkers` moves any walker, the player too. Each call returns `true` once done, `false` if cut short: a warp or a reload, the walker freed, another walk for it, or a cell taken for `patience` seconds.

```gdscript
await Wildgrass.walkers.walk(guard, [Vector2i.LEFT, Vector2i.LEFT, Vector2i.UP])
await Wildgrass.walkers.walk(guard, [Vector2i.DOWN], {"face": false})   # backs away
await Wildgrass.walkers.walk(guard, [Vector2i.RIGHT], {"run": true, "skip_blocked": true})
```

| Option | Default | |
|---|---|---|
| `face` | true | faces each step; false backs away |
| `run` | false | at the running pace |
| `skip_blocked` | false | a taken cell is skipped instead of waited for |

`walk_to(walker, cell, options)` searches a way to the world cell `cell` first, over a few frames, at most `path_cells` cells (400); none: `false`. Characters in the way do not block the search.

**A path that adapts**: `Wildgrass.events.walk_path(walker, target, options)` walks to a world cell or to another walker, searched again when its way is blocked or the walker it goes to moves. It returns at once; a `WgEventWaitForMoves` (or the script word `wait_for_moves()`, once the script ends; `await moves_ended()` in the middle of one) waits for it.

| Option | Default | |
|---|---|---|
| `radius` | 0 | it stops within that many cells of the target |
| `running` | false | runs (an event at speed 4) |
| `tries` | 5 | searches when none is found; -1 or `&"infinity"`: until one is |

```gdscript
Wildgrass.events.walk_path(guide, Vector2i(18, 46), {"radius": 1})
Wildgrass.events.walk_path(guide, player, {"tries": -1})
```

A cell costs 10 to cross; the filter hook `path_cost(cost, cell, walker)` changes it (deep water to avoid, see [Hook into the engine](Hook-into-the-engine)).

## Leading

`lead(leader, follower)`: the follower takes a step each time the leader does, toward the cell the leader left, at its pace (one slowed behind goes on at once, drawn catching up); placed on the leader's cell when the leader is. One leads one; a walker led may lead another. `let_go(leader)` ends it; `led_by(leader)` returns the walker led, or null. For Pokémon following the player, see [Add a follower](Add-a-follower).

## Routes

A `WgMoveRoute` is a list of steps one after another: steps, turns, waits, changes of look.

| `WgMoveRoute` field | Default | |
|---|---|---|
| `steps` | empty | `WgMoveStep` resources |
| `repeat` | false | starts over once it ends |
| `skippable` | false | a step blocked is skipped; else tried again until it goes |

`WgMoveStep.kind`, and the field each reads:

| Kinds | Field | Does |
|---|---|---|
| `MOVE_DOWN`, `MOVE_LEFT`, `MOVE_RIGHT`, `MOVE_UP`, `MOVE_LOWER_LEFT`, `MOVE_LOWER_RIGHT`, `MOVE_UPPER_LEFT`, `MOVE_UPPER_RIGHT` | | one step that way |
| `MOVE_RANDOM`, `MOVE_TOWARD_PLAYER`, `MOVE_AWAY_FROM_PLAYER`, `MOVE_FORWARD`, `MOVE_BACKWARD` | | one step |
| `MOVE_RANDOM_WITHIN` | `rect` | a random step within `rect` (cells of its map); outside it, toward its centre |
| `MOVE_RANDOM_ON_TILE` | `tile_data`, `tile_value` | a random step onto a cell whose tile data `tile_data` is `tile_value` |
| `JUMP` | `offset` | jumps by `offset` cells; zero: a hop in place |
| `WAIT` | `value` | waits `value / 30` seconds |
| `TURN_DOWN`, `TURN_LEFT`, `TURN_RIGHT`, `TURN_UP`, `TURN_RIGHT_90`, `TURN_LEFT_90`, `TURN_180`, `TURN_RIGHT_OR_LEFT_90`, `TURN_RANDOM`, `TURN_TOWARD_PLAYER`, `TURN_AWAY_FROM_PLAYER` | | turns |
| `SWITCH_ON`, `SWITCH_OFF` | `value` | switch `value` (flag `switch_<value>`) |
| `SPEED`, `FREQUENCY` | `value` | 1 to 6, as an event page's `move_speed`, `move_frequency` |
| `WALK_ANIMATION_ON/OFF`, `STEP_ANIMATION_ON/OFF`, `FIXED_DIRECTION_ON/OFF`, `THROUGH_ON/OFF`, `ON_TOP_ON/OFF` | | as an event page's fields (`THROUGH`: through walls and walkers) |
| `GRAPHIC` | `sheet`, `direction`, `pattern` | shows that sheet (none: nothing), facing `direction`, column `pattern` |
| `OPACITY` | `value` | 0 to 255 |
| `BLENDING` | `value` | 0 plain, 1 the sheet added to the map, 2 taken away from it, until the next page |
| `SOUND` | `sound`, `volume`, `pitch` (percent, 100) | a sound effect |
| `CALL` | `call` | GDScript in the script words, run at once (see [Write an event script](Write-an-event-script)) |

A step, a turn, a jump and a wait take their time; the others are done at once, with the next.

**Impose a route** on any walker, the player too: a `WgEventMoveRoute` (`character`, `route`) in a list, or in code:

```gdscript
var route := WgMoveRoute.new()
for kind: WgMoveStep.Kind in [WgMoveStep.Kind.MOVE_LEFT, WgMoveStep.Kind.TURN_UP]:
	var step := WgMoveStep.new()
	step.kind = kind
	route.steps.append(step)
Wildgrass.events.routes.force_route(guard, route)
```

Its own moves wait until it ends. `Wildgrass.events.routes.is_forced(walker)` and `any_forced_route()` tell whether one runs. `stop_path(walker)` ends a path; `step_random_within(walker, rect)` and `step_random_on_tile(walker, data, value)` take one step as the route kinds of those names do; `wait_moves(walker, ticks)` holds a walker's route or own moves that many sixtieths of a second.

## Sheet animations

`walker.animate_sheet(cells, ticks, options)` shows `cells` of its sheet in turn (`Vector2i(column, row)`), each for `ticks` sixtieths of a second; it faces each cell's row; its walk waits meanwhile.

| Option | | |
|---|---|---|
| `repeat` | once | `true`: for ever; a number: that many times |
| `last_frame_delay` | false | the last cell holds its ticks too, when it repeats |
| `reset_at_end` | false | the first cell is shown at the end; else the last stays, its column the one it shows at rest |
| `sheet` | its own | another sheet shown meanwhile (a pose); its own and its facing come back at the end |

An empty `cells` stops it (`stop_sheet_animation()`). `is_sheet_animating()` tells whether one plays. Not saved.

## The walkers in code

`Wildgrass.walkers` is a `WgWalkersService`.

| Call | Does |
|---|---|
| `walk(walker, directions, options)`, `walk_to(walker, cell, options)` | walks; see above |
| `is_scripted(walker)` | true while a walk, a route or a path moves it |
| `lead(leader, follower)`, `let_go(leader)`, `led_by(leader)` | leading |
| `set_still(walker, still)` | keeps its controller from acting |
| `at(cell, level := 0)`, `all()` | the walker on a world cell, or null; every walker of the maps |
| `world_cell(map, local)`, `map_of(node)` | a map's cell as a world cell; the map a node is on |
| `faced_cells(walker)`, `interact(walker)`, `is_busy(walker)` | what the action key reads, see [Add a sign](Add-a-sign) |
| `occupy(walker, owner) -> int`, `release(walker, number)` | holds the player for `owner` until released: it reads no input |
| `may_act(walker)` | true when its controller may act now |
| `drive(walker, driver)`, `undrive(walker)` | `driver(walker, delta)` decides its steps instead of its controller |
| `movement()`, `is_held(action)`, `is_pressed(action)` | the movement config; whether the input of one of its `actions` keys (`"run"`, `"interact"`) is held, or pressed this frame |

Signals: `walker_left(walker, cell, direction, running)` as a step starts, `walker_entered(walker, cell)` halfway into the next cell.

## See also

- [Add an NPC](Add-an-NPC): the character scene and controllers.
- [Make the player walk](Make-the-player-walk): `WgWalker` and the movement config.
- [Event commands](Event-commands): `WgEventMoveRoute`, `WgEventWaitForMoves`, `WgEventSetEventLocation`.
- [Show an emotion](Show-an-emotion): a bubble over a character.
