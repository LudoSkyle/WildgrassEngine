extends RefCounted

# The mouse as Godot sends it: a move or a press pushed through a viewport,
# at a place in the picture's pixels, so it reaches the control drawn there
# as a player's would.


## The pointer moved onto `control`'s middle, or onto `at` in it.
static func move_onto(control: Control, at := Vector2.INF) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(1, 1)
	_push(control, event, at)


## `button` pressed and let go on `control`'s middle, or at `at` in it, the
## left one by default: held, Godot would send the next events to it alone.
static func press_on(control: Control, at := Vector2.INF, button := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		_push(control, event, at)


static func _push(control: Control, event: InputEventMouse, at: Vector2) -> void:
	event.position = (
		control.get_global_rect().get_center()
		if at == Vector2.INF
		else control.get_global_transform() * at
	)
	event.global_position = event.position
	# Already in the picture's pixels, not the window's.
	control.get_viewport().push_input(event, true)
