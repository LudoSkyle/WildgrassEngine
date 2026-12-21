## The pointer resting at the top or the bottom edge of a list steps it,
## slowly (`pointer.gd` `scroll_at_edges()`): the screen's up or down key
## each `STEP_SECONDS` while it stays in the edge, the first one
## `STEP_SECONDS` after it came, none past the list's ends.
## Only a move into the edge arms it; leaving the edge, a key, the pointer
## leaving the window or the list hidden stop it. Over the rest of the list
## the pointer scrolls nothing: a list sliding under a pointer moving to a
## line would bring other lines under it, and none could be clicked.
extends Node

## The edges' height, a share of the list's.
const EDGE_SHARE := 0.08
## Seconds between two steps while the pointer rests in an edge.
const STEP_SECONDS := 0.3

## The list's rows: the list is the rectangle that holds them all.
var _rows: Array[Control] = []
## Called with -1 or 1 at each step.
var _on_step: Callable
## -1 in the top edge, 1 in the bottom one, 0 elsewhere.
var _direction := 0
var _wait := 0.0


func _init(rows: Array[Control], on_step: Callable) -> void:
	_rows = rows
	_on_step = on_step
	name = "PointerEdges"


func _ready() -> void:
	set_process(false)


func _input(event: InputEvent) -> void:
	var moved := event as InputEventMouseMotion
	if moved != null:
		_aim(edge_at(moved.position))
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction:
		if event.is_pressed():
			_aim(0)


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_aim(0)


## The edge at `point`, in the viewport's pixels: -1 the top one, 1 the
## bottom one, 0 elsewhere or outside the list.
func edge_at(point: Vector2) -> int:
	if not _shown():
		return 0
	var list := Rect2()
	for row in _rows:
		var place := row.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, row.size)
		list = place if list.size == Vector2.ZERO else list.merge(place)
	if not list.has_point(point):
		return 0
	var edge := list.size.y * EDGE_SHARE
	if point.y < list.position.y + edge:
		return -1
	if point.y >= list.end.y - edge:
		return 1
	return 0


## The edge the pointer rests in, 0 for none.
func direction() -> int:
	return _direction


## `delta` seconds more: a step each `STEP_SECONDS` the pointer rested in
## an edge, never two at once after a long frame.
func advance(delta: float) -> void:
	if _direction == 0:
		return
	if not _shown():
		_aim(0)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = STEP_SECONDS
	_on_step.call(_direction)


## True while a row shows: those past the list's ends may hide.
func _shown() -> bool:
	for row in _rows:
		if is_instance_valid(row) and row.is_visible_in_tree():
			return true
	return false


func _aim(direction: int) -> void:
	if direction == _direction:
		return
	_direction = direction
	_wait = STEP_SECONDS
	set_process(direction != 0)
