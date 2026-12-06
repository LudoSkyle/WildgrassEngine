## The engine's transition into a wild battle (feature 33), the reference's
## of its first games without their picture sheet: three white and three
## black flashes in `FLASHES` seconds (alpha `sin²`), then a fade to black
## in `FADE` seconds. It stays black: the battle screen opens over it, and
## the battle closes it. A game points `wildgrass/screens/battle_transition`
## to its own: a `WgScreen` whose `run()` returns once the screen is hidden.
class_name WgBattleTransition
extends WgScreen

signal finished

const FLASHES := 1.5
const FADE := 0.5
## White, black, white…
const FLASH_COUNT := 6

@export_group("Nodes")
## A `ColorRect` over all: its colour and alpha flash, then black.
@export var veil: NodePath = ^"Veil"

## Seconds into it; -1 before `run()` and once over.
var clock := -1.0


func _on_open(_args: Dictionary) -> void:
	draw_at(0.0)
	var shown := get_node_or_null(veil) as CanvasItem
	if shown != null:
		shown.modulate.a = 0.0


## Plays it; returns once the screen is black.
func run() -> void:
	if is_closed() or clock >= 0.0:
		return
	clock = 0.0
	await finished


## Draws it `seconds` in.
func draw_at(seconds: float) -> void:
	var shown := get_node_or_null(veil) as ColorRect
	if shown == null:
		return
	if seconds < FLASHES:
		var each := FLASHES / FLASH_COUNT
		var flash := int(seconds / each)
		shown.color = Color.WHITE if flash % 2 == 0 else Color.BLACK
		shown.modulate.a = pow(sin(PI * fmod(seconds, each) / each), 2.0)
	else:
		shown.color = Color.BLACK
		shown.modulate.a = clampf((seconds - FLASHES) / FADE, 0.0, 1.0)


func advance(delta: float) -> void:
	if clock < 0.0:
		return
	clock += delta
	draw_at(clock)
	# Time sums drift: it ends this close to its end.
	if clock >= FLASHES + FADE - 0.0001:
		clock = -1.0
		finished.emit()


func _process(delta: float) -> void:
	advance(delta)


## Nothing goes through while it plays.
func _on_input(_event: InputEvent) -> bool:
	return true
