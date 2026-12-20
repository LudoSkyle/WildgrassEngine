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
