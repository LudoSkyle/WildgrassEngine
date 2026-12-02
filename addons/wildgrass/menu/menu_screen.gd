## The pause menu's screen: a column of the entries shown, against the top
## right corner. Up and down move round, confirm runs the entry, cancel closes
## it; the pointer over an entry chooses it, a click runs it. The engine's
## scene uses Godot's default theme; a game points `wildgrass/screens/menu`
## to its own, and may move it through the hooks `_appear()`, `_leave()`,
## `_hide_for_entry()` and `_show_after_entry()`, each awaited.
##
## Opened by `Wildgrass.menu.open()`; arguments: `menu`, `dialogue`, `texts`,
## `audio`, the services (the engine's).
class_name WgMenuScreen
extends WgScreen

const _Menu := preload("res://addons/wildgrass/menu/menu.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@export_group("Nodes")
## The container the entries are added to.
@export var list: NodePath = ^"Panel/Margin/Entries"

var menu: _Menu
var dialogue: _Dialogue
var texts: _Texts
## Plays the pointer's sounds; none in a test without it.
var audio: Object

## The entries shown, in order.
var _shown: Array[Dictionary] = []
## A control per entry shown, in order.
var _buttons: Array[Control] = []
## True while an entry, or a hook, runs: keys and the pointer wait.
var _busy := false
## True while hidden for an entry's screen.
var _hidden := false


func _on_open(args: Dictionary) -> void:
	menu = _service(args, &"menu")
	dialogue = _service(args, &"dialogue")
	texts = _service(args, &"texts")
	audio = _service(args, &"audio")
	if menu == null or dialogue == null or texts == null:
		push_error("menu screen: no menu, dialogue or texts service")
		close()
		return
	refresh()
	texts.language_changed.connect(_on_language_changed)
	_busy = true
	await _appear()
	_busy = false


func _on_close() -> void:
	if texts != null and texts.language_changed.is_connected(_on_language_changed):
		texts.language_changed.disconnect(_on_language_changed)


func _on_input(event: InputEvent) -> bool:
	if _busy:
		take_quietly()
		return true
	if dialogue.is_action(event, "cancel"):
		_leave_menu()
	elif dialogue.is_action(event, "confirm"):
		_run()
	elif dialogue.is_action(event, "up"):
		_move(-1)
	elif dialogue.is_action(event, "down"):
		_move(1)
	else:
		return false
	return true


## The id of the entry under the cursor.
func selected() -> StringName:
	var at := _cursor()
	return _shown[at]["id"] if at >= 0 else &""


## True while an entry or a hook runs.
func is_busy() -> bool:
	return _busy


## Shows the entries whose condition holds now: the buttons made again only
## when the entries shown changed, else their texts written again (the
## reference keeps its buttons through an entry).
func refresh() -> void:
	var shown := menu.shown()
	var same := not _buttons.is_empty() and _ids(shown) == _ids(_shown) and _buttons_in_place()
	_shown = shown
	if same:
		_retext()
	else:
		_build()
	if _cursor() < 0 and not _shown.is_empty():
		menu.cursor = _shown[0]["id"]
	_show_cursor()


## Hides the menu for an entry's screen; awaited by `Wildgrass.menu` before
## it opens one.
func hide_for_entry() -> void:
	if _hidden or is_closed():
		return
	_hidden = true
	await _hide_for_entry()


## The pointer over entry `index`: chosen, with the cursor's sound.
func point_at(index: int) -> void:
	if not _pointable(index) or index == _cursor():
		return
	menu.cursor = _shown[index]["id"]
	_show_cursor()
	_play(&"cursor")


## A click on entry `index`: chosen and run, with the confirm sound.
func click_on(index: int) -> void:
	if not _pointable(index):
		return
	menu.cursor = _shown[index]["id"]
	_show_cursor()
	_play(&"confirm")
	_run()


## Hooks: the engine's appear and leave at once, and hide for an entry.
func _appear() -> void:
	pass


func _leave() -> void:
	pass


func _hide_for_entry() -> void:
	visible = false


func _show_after_entry() -> void:
	visible = true


static func _ids(entries: Array) -> Array:
	return entries.map(func(entry: Dictionary) -> StringName: return entry["id"])


## True if the buttons made are still where they show: the list's.
func _buttons_in_place() -> bool:
	return _buttons[0].get_parent() == get_node_or_null(list)


## Writes the buttons' texts again, the entries shown the same.
func _retext() -> void:
	for index in _buttons.size():
		var button := _buttons[index] as Button
		if button != null:
			button.text = texts.label(_shown[index]["text"])


## Makes a button per entry shown in the list.
func _build() -> void:
	var box := get_node_or_null(list)
	for button in _buttons:
		button.queue_free()
		if button.get_parent() != null:
			button.get_parent().remove_child(button)
	_buttons.clear()
	# A scene without a list shows its choices its own way: no button left
	# without a parent.
	for entry in _shown if box != null else []:
		var button := Button.new()
		button.text = texts.label(entry["text"])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_listen(button, _buttons.size())
		_buttons.append(button)
		box.add_child(button)


## The pointer's events on `control`, entry `index`'s.
func _listen(control: Control, index: int) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.mouse_entered.connect(point_at.bind(index))
	control.gui_input.connect(_on_entry_input.bind(control, index))


func _on_entry_input(event: InputEvent, control: Control, index: int) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		control.accept_event()
		click_on(index)


## The pointer is read when nothing runs and no key was taken this frame.
func _pointable(index: int) -> bool:
	return not _busy and not is_closed() and not _hidden and index >= 0 and index < _shown.size() and not menu.took_key()


func _cursor() -> int:
	for index in _shown.size():
		if _shown[index]["id"] == menu.cursor:
			return index
	return -1


func _move(step: int) -> void:
	if _shown.is_empty():
		return
	menu.cursor = _shown[wrapi(_cursor() + step, 0, _shown.size())]["id"]
	_show_cursor()


func _show_cursor() -> void:
	var at := _cursor()
	for index in _buttons.size():
		var button := _buttons[index] as BaseButton
		if button != null:
			button.set_pressed_no_signal(index == at)


## Runs the entry under the cursor. True from it closes the menu: Exit
## leaves first, any other at once. Else the menu shows again.
func _run() -> void:
	var at := _cursor()
	if at < 0:
		return
	var entry := _shown[at]
	var callable: Callable = entry["callable"]
	if not callable.is_valid():
		return
	_busy = true
	var done: Variant = await callable.call()
	if is_closed():
		return
	if done is bool and done:
		if entry["id"] == &"exit":
			await _leave()
		close()
		return
	refresh()
	if _hidden:
		_hidden = false
		await _show_after_entry()
	_busy = false


func _leave_menu() -> void:
	_busy = true
	await _leave()
	close()


func _play(role: StringName) -> void:
	if audio != null and audio.has_method(&"play"):
		audio.call(&"play", role)


func _on_language_changed(_code: String) -> void:
	refresh()


func _service(args: Dictionary, key: StringName) -> Variant:
	if args.has(key):
		return args[key]
	var engine := get_node_or_null(^"/root/Wildgrass")
	return engine.get(key) if engine != null else null
