## The pointer on a screen (feature 44), one way for every screen: a
## control wired by `listen()` calls its screen when the pointer moves over
## it and when it is clicked. Hover acts on movement only: a list scrolled
## by a key brings another row under a still pointer, and that row is not
## chosen. The right button and the wheel are the screen's keys
## (`key_of()`, read by the screens' registry before Godot's controls).
extends RefCounted

## A press of these buttons is the `dialogue` config's key named here.
const KEYS: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_RIGHT: "cancel",
	MOUSE_BUTTON_WHEEL_UP: "up",
	MOUSE_BUTTON_WHEEL_DOWN: "down",
}


## Wires `control`: the pointer moving over it calls `on_point`, a left
## press on it `on_click`; the press taken, Godot's control does not act
## on it too.
static func listen(control: Control, on_point: Callable, on_click: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.gui_input.connect(_on_input.bind(control, on_point, on_click))


## Wires `control` as `listen()` does, `on_point` and `on_click` called
## with the pointer's place in it: a control standing for many things, as
## a grid of cells drawn in one.
static func listen_at(control: Control, on_point: Callable, on_click: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.gui_input.connect(_on_input_at.bind(control, on_point, on_click))


## Wires `tree`'s rows as `listen()` wires a control: `on_point` and
## `on_click` are called with the place, among the root's, of the row under
## the pointer.
static func listen_rows(tree: Tree, on_point: Callable, on_click: Callable) -> void:
	tree.mouse_filter = Control.MOUSE_FILTER_STOP
	tree.gui_input.connect(_on_rows_input.bind(tree, on_point, on_click))


## Wires `tree`'s cells as `listen_rows()` wires its rows: `on_point` and
## `on_click` are called with the row's place and the column under the
## pointer.
static func listen_cells(tree: Tree, on_point: Callable, on_click: Callable) -> void:
	tree.mouse_filter = Control.MOUSE_FILTER_STOP
	tree.gui_input.connect(_on_cells_input.bind(tree, on_point, on_click))


## The `dialogue` key a press of the pointer is: the right button cancel,
## the wheel up and down, a step a notch; "" for any other.
static func key_of(event: InputEvent) -> String:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return ""
	return KEYS.get(button.button_index, "")


static func _on_input(
	event: InputEvent, control: Control, on_point: Callable, on_click: Callable
) -> void:
	var moved := event as InputEventMouseMotion
	if moved != null and moved.relative != Vector2.ZERO:
		on_point.call()
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		control.accept_event()
		on_click.call()


static func _on_input_at(
	event: InputEvent, control: Control, on_point: Callable, on_click: Callable
) -> void:
	var mouse := event as InputEventMouse
	if mouse != null:
		_on_input(event, control, on_point.bind(mouse.position), on_click.bind(mouse.position))


static func _on_rows_input(
	event: InputEvent, tree: Tree, on_point: Callable, on_click: Callable
) -> void:
	var mouse := event as InputEventMouse
	var row := tree.get_item_at_position(mouse.position) if mouse != null else null
	if row != null:
		_on_input(event, tree, on_point.bind(row.get_index()), on_click.bind(row.get_index()))


static func _on_cells_input(
	event: InputEvent, tree: Tree, on_point: Callable, on_click: Callable
) -> void:
	var mouse := event as InputEventMouse
	var row := tree.get_item_at_position(mouse.position) if mouse != null else null
	if row != null:
		var at := [row.get_index(), tree.get_column_at_position(mouse.position)]
		_on_input(event, tree, on_point.bindv(at), on_click.bindv(at))
