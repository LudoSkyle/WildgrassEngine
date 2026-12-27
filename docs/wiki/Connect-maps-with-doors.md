This page covers doors and arrival points: a door to another map, where the player arrives and faces, the transitions shown on the way, and a transition of your own.

> **Example:** the player walks into the door of the Pokémon Center in `town`, the screen fades to black, and the player appears inside `town_center`, one step in front of the doormat, facing up. Walking down off the doormat takes the player back outside, below the door.

## Principle

A door is a `WgDoor` node (an `Area2D`) placed in a map: it sends the traveller to a named point of a map. A named point is a `WgSpawnPoint` (a `Marker2D`) or another door.

- **A door is found by the cell it stands in**: one door per cell. A passage three cells wide is three doors. It needs no collision shape (Godot's warning about one can be ignored), and it never blocks.
- **Two kinds of door.** A *contact* door is used by stepping onto it (a house door, a map's edge). An *exit* door is used by stepping off it in its `direction`, even toward a wall (a doormat, stairs).
- **Where you arrive** depends on the point you arrive at:

  | Arrival point | You arrive | You face |
  |---|---|---|
  | `WgSpawnPoint` | on it | its `direction` |
  | contact `WgDoor` | one cell away along its `direction` | its `direction` |
  | exit `WgDoor` | on it | the opposite of its `direction` |

- **The way back is blocked** while held: after a door, the direction that would take the player straight back is ignored until its key is released.
- Only the traveller uses doors; a door's warp plays the sound role `door` ([Play music and sounds](Play-music-and-sounds)).

## Where things go

| What | Where | Format |
|---|---|---|
| Doors, spawn points | anywhere inside a map scene | `WgDoor`, `WgSpawnPoint` nodes |
| A transition of your own | `res://screens/<name>_transition.tscn` (any path) | scene, root extending `WgTransition` |
| Its name | project setting *wildgrass/screens/transition_<name>* | the scene's path |

## Steps

1. **Add the door outside.** In `town.tscn`, add a `WgDoor` named `CenterDoor` and move it inside the cell of the door drawn on the tiles. Set:
   - `target_map`: `town_center` (empty: this same map);
   - `target_door`: `Mat`, the name of the point to arrive at;
   - `kind`: `Contact`;
   - `direction`: `(0, 1)`, down: when the player comes back through `Mat`, it arrives one cell below this door, facing down;
   - `transition`: `fade` (the default).
2. **Add the doormat inside.** In `town_center.tscn`, add a `WgDoor` named `Mat` in the doormat's cell. Set `target_map` `town`, `target_door` `CenterDoor`, `kind` `Exit`, `direction` `(0, 1)`: walking down off it goes out; arriving on it, the player faces up.
3. **Try it.** Walk into the door: the player arrives on the mat facing up; holding down does nothing until the key is released.
4. **A point that is no door.** For a warp from a scene, an event or a new game, add a `WgSpawnPoint` and set its `direction`. Warp to it in code:

   ```gdscript
   await Wildgrass.maps.warp(&"cave", &"Ladder")                     # fade, the point's facing
   await Wildgrass.maps.warp(&"cave", &"Ladder", &"none", Vector2i(0, 1), Vector2i.DOWN)
   ```

   The second warps with no transition to the cell below `Ladder`, facing down.

## A door that opens

A house's door can open before the player goes in, and shut behind:

1. Under the outside `WgDoor` (kind `Contact`), add an `AnimatedSprite2D` named `Sprite`, placed over the door drawn on the tiles.
2. In its *Sprite Frames*, add an animation named `open`: its first frame the door shut, its last the door open. Its *Loop* does not matter.
3. Set the door's `open_sound` and `close_sound`, effects of `res://audio/effects/`, if you want others than the `door` role as it opens and nothing as it shuts.

The player walking onto it waits for the door to open, walks in, and the door shuts (`open` backwards) before the transition. Coming back to that door, the player comes out of it once the map shows, and it shuts behind. When a scene starts on arrival (an `AUTORUN` event, a list still running), the player arrives one cell out, the door shut, as at any door. A step by a script, or a slide, does not open it.

The maps service emits `door_moved(door, opening)` as it starts opening or shutting.

## The fields

| `WgDoor` field | Default | Meaning |
|---|---|---|
| `target_map` | empty | the map's id; empty: this map |
| `target_door` | empty | the name of a door or spawn point there; empty: the map's first spawn point |
| `kind` | `Contact` | `Contact`: used by stepping onto it; `Exit`: by stepping off it in `direction` |
| `direction` | down | contact: where you arrive and face on arriving at it; exit: the way out |
| `transition` | `fade` | the transition's name, without its `transition_` prefix |
| `level` | `0` | the level the player stands on arriving at it: `0` the ground, `1` a bridge's deck |
| `open_sound` | empty | a door that opens: the effect as it opens; empty: the `door` role |
| `close_sound` | empty | a door that opens: the effect as it shuts; empty: none |

A contact door with no direction is logged and taken as down. `WgSpawnPoint` has two fields, `direction` (down) and `level` (`0`).

**A door on a deck** (a house on a raised walkway, [Set up tiles](Set-up-tiles)): set `level` to `1` on the door outside. Leaving the house, the player stands on the deck; the door inside keeps `0`, the house's ground. Where no deck of that level is, the player stands on the ground and the log says so.

A door used in code goes the same way: `await Wildgrass.maps.use(door)`. The maps service emits `door_used(door)` before the warp. On any map, `map.find_point(&"Mat")` returns the door or spawn point of that name; `map.first_spawn_point()` the first spawn point.

## Transitions

A transition is a screen named `transition_<name>` that covers the screen while the map changes. It swallows every key while open. The engine ships six:

| Name | Shows |
|---|---|
| `none` | nothing: a cut |
| `fade` | fades to black, then back |
| `dissolve` | keeps the last picture and dissolves it into the new map (an event's transfer, by default) |
| `circle` | closes a circle on the middle of the screen, its edge three rings a quarter lighter each, holds black, then opens it |
| `sweep` | the dark comes from the side the player faces, its edge nine steps a tenth lighter each; it holds black, then leaves from that side |
| `zoom` | keeps the last picture and, over the new map, grows it slowly, then faster as it fades out |

`none`, `fade` and `dissolve` last the `map` config's `fade_seconds` (`0.25`), unless the warp gives its own length (`transfer(..., seconds)`). The other three have their own, set on their scripts: `length` (1 s to close, 1 s to open, for the zoom 1 s before it fades), `held` (0.25 s black) and the zoom's `fading` (0.5 s). An unknown transition is logged and the warp happens without one.

An event's transfer can be sent through one of them by the story: the `map` config's `transition_value` numbers the next transfer's transition, and its `zoom_flag` zooms a transfer with none onto a map not warped out of ([Add a map](Add-a-map)).

**Your own transition**: make a scene whose root is a full-screen `Control` with a script extending `WgTransition`, and a `ColorRect` child named `Veil` (white, *Modulate* alpha 0):

```gdscript
extends WgTransition

@onready var _veil: ColorRect = $Veil


## Awaited by the engine before it changes the map.
func cover() -> void:
	await _fade_to(1.0)


## Awaited by the engine once the new map is placed.
func uncover() -> void:
	await _fade_to(0.0)


func _fade_to(alpha: float) -> void:
	if seconds <= 0.0:
		_veil.modulate.a = alpha
		return
	var tween := create_tween()
	tween.tween_property(_veil, "modulate:a", alpha, seconds)
	await tween.finished
```

Set the project setting *wildgrass/screens/transition_white* to that scene, and `white` in a door's `transition`. The same setting with an engine name (*wildgrass/screens/transition_fade*) replaces the engine's ([Replace a screen](Replace-a-screen)).

## Check it

The log's `maps` channel tells an unknown map or point, and a contact door with no direction ([Read the log](Read-the-log)).

## See also

- [Add a map](Add-a-map): every way to warp, and the order of a warp.
- [Link two maps](Link-two-maps): maps walked into with no door.
- [Event commands](Event-commands): `WgEventTransfer`, an event's warp.
