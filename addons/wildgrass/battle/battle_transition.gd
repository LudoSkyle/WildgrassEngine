## The engine's transition into a wild battle (feature 33), the reference's
## of its first games without their picture sheet: three white and three
## black flashes in `FLASHES` seconds (alpha `sin²`), then a fade to black
## in `FADE` seconds, whatever the battle's transition id. It stays black:
## the battle screen opens over it, and the battle closes it. A game points
## `wildgrass/screens/battle_transition` to its own, which may extend this
## one: it opens with the battle (`battle`), its `id()` and `trainer()`
## saying which to play, and draws it `length()` long in `draw_at()`.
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
## The battle it leads to; none: a wild one's default.
var battle: WgBattle

var _freed := false


## Freed as it plays (the game quitting), it is over: the battle waiting
## for it would be kept, and every service with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_freed = true
		finished.emit()


## Whether it is being freed: the battle it leads to is not played.
func is_freed() -> bool:
	return _freed


func _on_open(args: Dictionary) -> void:
	battle = args.get("battle") as WgBattle
	draw_at(0.0)


## The battle's transition id (`WgBattleSetup.transition`); 0 without one.
func id() -> int:
	return battle.setup.transition if battle != null else 0


## Whether it leads to a trainer's battle, not a wild one.
func trainer() -> bool:
	return battle != null and battle.setup.kind == &"trainer"


## How long it plays, in seconds.
func length() -> float:
	return FLASHES + FADE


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
	if clock >= length() - 0.0001:
		clock = -1.0
		finished.emit()


func _process(delta: float) -> void:
	advance(delta)


## Nothing goes through while it plays.
func _on_input(_event: InputEvent) -> bool:
	return true
