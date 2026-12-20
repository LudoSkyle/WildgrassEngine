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
## Let go where it was pressed, even if the press took `control` away.
static func press_on(control: Control, at := Vector2.INF, button := MOUSE_BUTTON_LEFT) -> void:
	var viewport := control.get_viewport()
	var point := _point(control, at)
	for down: bool in [true, false]:
		_send(viewport, _button(button, down), point)


## `button` pressed on `control`'s middle, or at `at` in it, and held.
static func down_on(control: Control, at := Vector2.INF, button := MOUSE_BUTTON_LEFT) -> void:
	_push(control, _button(button, true), at)


## `button` let go at `at` in `control`, or its middle, wherever pressed.
static func up_on(control: Control, at := Vector2.INF, button := MOUSE_BUTTON_LEFT) -> void:
	_push(control, _button(button, false), at)


static func _button(button: MouseButton, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	return event


## The pointer's `button` (the right one, the wheel) pressed as the engine
## gives it: to `screens`' top screen as a key of `dialogue`'s
## (`handle_pointer_key()`), before Godot's controls. True if taken.
static func key(
	screens: WgScreensService, dialogue: WgDialogueService, button: MouseButton
) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return screens.handle_pointer_key(event, dialogue.config().actions)


static func _push(control: Control, event: InputEventMouse, at: Vector2) -> void:
	_send(control.get_viewport(), event, _point(control, at))


static func _point(control: Control, at: Vector2) -> Vector2:
	return (
		control.get_global_rect().get_center()
		if at == Vector2.INF
		else control.get_global_transform() * at
	)


static func _send(viewport: Viewport, event: InputEventMouse, point: Vector2) -> void:
	event.position = point
	event.global_position = point
	# Already in the picture's pixels, not the window's.
	viewport.push_input(event, true)
