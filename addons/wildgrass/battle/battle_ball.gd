## The ball of the battle screen (feature 33): thrown at a wild Pokémon,
## and each Pokémon's as it comes out. The screen moves it, by its middle,
## and tells it each step of a throw, 0 to 1, to draw it its own way: the
## engine's is a plain ball that rocks as it shakes, sparkles and dims once
## it caught and fades as it breaks. A look of your own extends it.
class_name WgBattleBall
extends Panel

## How far it rocks as it shakes, in radians.
const TILT := 0.35
## The dots of its sparkle once it caught.
const SPARKLE_DOTS := 6
## Once it caught, it stays this dim until the battle ends.
const CAUGHT_DIM := Color(0.7, 0.7, 0.7)

## Its sparkle once it caught, 0 to 1; 0: none.
var sparkle := 0.0


## It becomes `item`'s ball (none: the engine's plain one), closed and
## still.
func hold(_item: WgItem) -> void:
	pivot_offset = size / 2.0
	rotation = 0.0
	modulate = Color.WHITE
	sparkle = 0.0
	queue_redraw()


## Its middle at `centre`.
func centre_on(centre: Vector2) -> void:
	position = centre - size / 2.0


## Its middle.
func centre() -> Vector2:
	return position + size / 2.0


## On its way to the Pokémon.
func throwing(_t: float) -> void:
	pass


## Opening at the Pokémon, before it goes in.
func opening(_t: float) -> void:
	pass


## Closing on it, before it falls.
func closing(_t: float) -> void:
	pass


## One of its shakes.
func shaking(t: float) -> void:
	rotation = TILT * sin(TAU * t)


## Holding the Pokémon caught: its sparkle, then dim.
func catching(t: float) -> void:
	sparkle = t if t < 1.0 else 0.0
	if t >= 1.0:
		modulate = CAUGHT_DIM
	queue_redraw()


## Breaking, the Pokémon out.
func breaking(t: float) -> void:
	modulate.a = 1.0 - t


func _draw() -> void:
	if sparkle <= 0.0:
		return
	for dot in SPARKLE_DOTS:
		var direction := Vector2.UP.rotated(TAU * dot / SPARKLE_DOTS)
		draw_circle(
			size / 2.0 + direction * (8.0 + 16.0 * sparkle),
			1.5,
			Color(1.0, 1.0, 0.8, 1.0 - sparkle)
		)
