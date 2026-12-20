## The pointer on the message box (feature 45): a click on the frame or on
## the number does what the confirm key does, hovering a choice selects it;
## the right button and the wheel come as keys (`pointer.gd`), never as a
## walk away, and through a message held to the screen beneath.
extends RefCounted


## Wires the box's frame and its number: a left press on either confirms.
static func listen(box: WgMessageBox, frame: Control, number: Control) -> void:
	frame.gui_input.connect(_on_frame_input.bind(box, frame))
	if number != null:
		number.gui_input.connect(_on_frame_input.bind(box, number))


## Wires choice `index`'s button: the pointer moving over it selects it.
## Its click stays the button's own (`pressed`), not a second one.
static func listen_choice(box: WgMessageBox, button: Button, index: int) -> void:
	button.gui_input.connect(_on_choice_input.bind(box, index))


## True if the box takes the pointer's keys now: always, but held, when the
## screen beneath, which the keys go to, does.
static func takes_keys(box: WgMessageBox) -> bool:
	if box.state != WgMessageBox.State.HELD:
		return true
	var screens := box.services.screens.stack() if box.services != null else []
	var at := screens.find(box)
	return at > 0 and screens[at - 1]._takes_pointer_keys()


## True if `event` is a key the pointer gave (`WgScreenRegistry`).
static func is_pointer(event: InputEvent) -> bool:
	return event.has_meta(&"pointer")


static func _on_frame_input(event: InputEvent, box: WgMessageBox, control: Control) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	control.accept_event()
	if box.state != WgMessageBox.State.NUMBER:
		box.confirm()
		return
	var confirm := InputEventAction.new()
	confirm.action = str(box.dialogue.config().actions["confirm"])
	confirm.pressed = true
	box._on_number_input(confirm)
	if box.services != null and box.services.audio != null:
		box.services.audio.play(&"confirm")


static func _on_choice_input(event: InputEvent, box: WgMessageBox, index: int) -> void:
	var moved := event as InputEventMouseMotion
	if moved == null or moved.relative == Vector2.ZERO:
		return
	if box.state != WgMessageBox.State.CHOOSING or index == box._selected:
		return
	box._select(index)
	if box.services != null and box.services.audio != null:
		box.services.audio.play(&"cursor")
