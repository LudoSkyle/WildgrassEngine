extends GdUnitTestSuite

# The controls screen (feature 44): a row per action, its cells, Reset; a
# key awaited and put in a cell, a key another row has asked for.

const World := preload("res://tests/support/walking_world.gd")
const Controls := preload("res://tests/controls/controls_test.gd")
const Mouse := preload("res://tests/support/mouse.gd")

const ACTIONS: Array[String] = ["test_go", "test_back"]
## A row shown only by the test that makes its action.
const MORE := "test_more"

var _world: World


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
	InputMap.action_add_event("test_go", Controls.key(KEY_ENTER))
	InputMap.action_add_event("test_go", Controls.button(JOY_BUTTON_A))
	InputMap.action_add_event("test_back", Controls.key(KEY_X))
	InputMap.action_add_event("test_back", Controls.key(KEY_BACKSPACE))
	(
		_world
		. sandbox
		. write_json(
			"config/controls.json",
			{
				"rows":
				[
					{"action": "test_go", "name": "Go", "description": "Goes."},
					{"action": "test_back", "name": "Back", "description": "Goes back."},
					{"action": MORE, "name": "More", "description": "More."},
				],
				"needed": ["test_go"],
			}
		)
	)
	_world.controls.capture_defaults()


func after_test() -> void:
	for action: String in ACTIONS + [MORE]:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	_world.root.free()
	_world.cleanup()


func _open() -> WgControlsScreen:
	return _world.screens.open(&"controls") as WgControlsScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _send(event: InputEvent) -> void:
	_world.screens.handle_input(event)


## Writes the message shown at once.
func _write() -> void:
	if _world.dialogue.box != null:
		_world.dialogue.box.set_process(false)
		_world.dialogue.box.advance(10.0)


func _answer(action := "ui_accept") -> void:
	_press(action)
	_write()


func _rows(screen: WgControlsScreen) -> Array:
	var shown := []
	for line: TreeItem in (screen.get_node("Box/List") as Tree).get_root().get_children():
		var texts := []
		for column in 6:
			texts.append(line.get_text(column))
		shown.append(texts)
	return shown


func _description(screen: WgControlsScreen) -> String:
	return (screen.get_node("Box/Description") as Label).text


func test_a_row_per_action_its_cells_then_reset_the_cursor_on_a_cell() -> void:
	var screen := _open()
	(
		assert_array(_rows(screen))
		. is_equal(
			[
				["Go", "Enter", "", "", "", "A"],
				["Back", "X", "Backspace", "", "", ""],
				["Reset", "", "", "", "", ""],
			]
		)
	)
	assert_str(_description(screen)).is_equal("Goes.")
	# Left stops at the first cell; right goes to the pad cell and stops.
	_press("ui_left")
	assert_int(screen.cell).is_equal(0)
	for step in 6:
		_press("ui_right")
	assert_int(screen.cell).is_equal(WgControlsScreen.PAD_CELL)
	# Up goes round to Reset; the cell is kept.
	_press("ui_up")
	assert_bool(screen.on_reset()).is_true()
	assert_str(_description(screen)).is_equal("Puts back the default controls.")
	_press("ui_down")
	assert_array([screen.row, screen.cell]).is_equal([0, WgControlsScreen.PAD_CELL])
	_press("ui_down")
	assert_str(screen.selected()).is_equal("test_back")
	assert_str(_description(screen)).is_equal("Goes back.")


func test_confirm_waits_for_a_key_and_puts_it_in_the_cell_kept_as_it_closes() -> void:
	var screen := _open()
	_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.waiting).is_true()
	assert_str(_description(screen)).is_equal("Press a key")
	# An echo and a released key are not taken; a key pressed is.
	var echo := Controls.key(KEY_Q)
	echo.echo = true
	_send(echo)
	assert_bool(screen.waiting).is_true()
	_send(Controls.key(KEY_SPACE))
	assert_bool(screen.waiting).is_false()
	assert_str(_description(screen)).is_equal("Goes.")
	assert_array(_rows(screen)[0]).is_equal(["Go", "Enter", "Space", "", "", "A"])
	assert_bool(InputMap.event_is_action(Controls.key(KEY_SPACE), "test_go", true)).is_true()
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	var kept: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.options.file_path)
	)
	assert_array((kept[WgControlsService.STORED] as Dictionary).keys()).is_equal(["test_go"])


func test_a_key_another_row_has_asks_no_keeps_it_yes_moves_it() -> void:
	var screen := _open()
	_press("ui_accept")
	_send(Controls.key(KEY_X))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"This key is already assigned to 'Back'. Use it anyway?"
	)
	# No.
	_press("ui_down")
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[0]).is_equal(["Go", "Enter", "", "", "", "A"])
	assert_array(_rows(screen)[1]).is_equal(["Back", "X", "Backspace", "", "", ""])
	# Yes: X leaves Back and goes in Go's first cell.
	_press("ui_accept")
	_send(Controls.key(KEY_X))
	_write()
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[0]).is_equal(["Go", "X", "", "", "", "A"])
	assert_array(_rows(screen)[1]).is_equal(["Back", "Backspace", "", "", "", ""])
	assert_bool(InputMap.event_is_action(Controls.key(KEY_X), "test_back", true)).is_false()


func test_a_key_two_rows_have_asks_once_naming_both_and_leaves_both() -> void:
	InputMap.add_action(MORE)
	InputMap.action_add_event(MORE, Controls.key(KEY_X))
	var screen := _open()
	_press("ui_accept")
	_send(Controls.key(KEY_X))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"This key is already assigned to 'Back, More'. Use it anyway?"
	)
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[0]).is_equal(["Go", "X", "", "", "", "A"])
	assert_array(_rows(screen)[1]).is_equal(["Back", "Backspace", "", "", "", ""])
	assert_array(_rows(screen)[2]).is_equal(["More", "", "", "", "", ""])
	assert_bool(InputMap.event_is_action(Controls.key(KEY_X), MORE, true)).is_false()


func test_a_key_a_needed_action_would_lose_its_last_of_is_refused() -> void:
	# Go keeps only Enter.
	_world.controls.set_cell("test_go", WgControlsService.PAD_CELL, null)
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	_send(Controls.key(KEY_ENTER))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Go needs at least one key.")
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[0]).is_equal(["Go", "Enter", "", "", "", ""])
	assert_array(_rows(screen)[1]).is_equal(["Back", "X", "Backspace", "", "", ""])


func test_escape_on_a_key_cell_asks_and_cancels_the_pad_cell() -> void:
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	_send(Controls.key(KEY_ESCAPE))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Do you want to cancel or use this key?")
	# Cancel, the first choice.
	_answer()
	await get_tree().process_frame
	assert_bool(screen.waiting).is_false()
	assert_array(_rows(screen)[1]).is_equal(["Back", "X", "Backspace", "", "", ""])
	# Use key.
	_press("ui_accept")
	_send(Controls.key(KEY_ESCAPE))
	_write()
	_press("ui_down")
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[1]).is_equal(["Back", "Escape", "Backspace", "", "", ""])
	# On the pad cell, Escape cancels.
	screen.has_joypad = func() -> bool: return true
	screen.move_to(1, WgControlsScreen.PAD_CELL)
	_press("ui_accept")
	assert_bool(screen.waiting).is_true()
	_send(Controls.key(KEY_ESCAPE))
	assert_bool(screen.waiting).is_false()


func test_the_pad_cell_takes_a_button_and_says_so_with_no_joypad() -> void:
	var screen := _open()
	screen.move_to(1, WgControlsScreen.PAD_CELL)
	_press("ui_accept")
	_write()
	assert_bool(screen.waiting).is_false()
	assert_str(_world.dialogue.box.shown_text()).is_equal("No joypad connected.")
	_answer()
	await get_tree().process_frame
	screen.has_joypad = func() -> bool: return true
	_press("ui_accept")
	# A key is not a pad cell's.
	_send(Controls.key(KEY_Q))
	assert_bool(screen.waiting).is_true()
	_send(Controls.button(JOY_BUTTON_Y))
	assert_bool(screen.waiting).is_false()
	assert_array(_rows(screen)[1]).is_equal(["Back", "X", "Backspace", "", "", "Y"])


func test_reset_asks_then_puts_back_every_default() -> void:
	_world.controls.set_cell("test_back", 0, Controls.key(KEY_Q))
	var screen := _open()
	assert_array(_rows(screen)[1]).is_equal(["Back", "Q", "Backspace", "", "", ""])
	_press("ui_up")
	# No keeps every cell.
	_press("ui_accept")
	_write()
	_answer("ui_cancel")
	await get_tree().process_frame
	assert_array(_rows(screen)[1]).is_equal(["Back", "Q", "Backspace", "", "", ""])
	_press("ui_accept")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Put back the default controls?")
	_answer()
	await get_tree().process_frame
	assert_array(_rows(screen)[1]).is_equal(["Back", "X", "Backspace", "", "", ""])


## The middle of row `at`'s column `column` in the engine's list.
func _cell_point(screen: WgControlsScreen, at: int, column: int) -> Vector2:
	var tree := screen.get_node("Box/List") as Tree
	return tree.get_item_area_rect(tree.get_root().get_child(at), column).get_center()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func test_the_pointer_puts_the_cursor_on_a_cell_a_click_waits_for_a_key() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var screen := _open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	Mouse.move_onto(tree, _cell_point(screen, 1, 3))
	Mouse.move_onto(tree, _cell_point(screen, 1, 3))
	assert_array([screen.row, screen.cell, sounds.played]).is_equal([1, 2, [&"cursor"]])
	# Over a row's name, the row, its cell kept; a click there, the same.
	Mouse.move_onto(tree, _cell_point(screen, 0, 0))
	assert_array([screen.row, screen.cell]).is_equal([0, 2])
	Mouse.press_on(tree, _cell_point(screen, 1, 0))
	assert_array([screen.row, screen.cell, screen.waiting]).is_equal([1, 2, false])
	Mouse.press_on(tree, _cell_point(screen, 1, 0))
	assert_int(sounds.played.size()).is_equal(3)
	# Past the rows or the cells, nothing.
	screen.point_at(3, 0)
	screen.point_at(-1, 0)
	screen.point_at(0, 5)
	screen.click_on(0, 5)
	assert_array([screen.row, screen.cell, screen.waiting]).is_equal([1, 2, false])
	# A click on a cell waits for a key there; meanwhile the pointer moves
	# nothing, and the right button stops waiting.
	sounds.played.clear()
	Mouse.press_on(tree, _cell_point(screen, 0, 1))
	assert_array([screen.row, screen.cell, screen.waiting, sounds.played]).is_equal(
		[0, 0, true, [&"confirm"]]
	)
	assert_str(_description(screen)).is_equal("Press a key")
	screen.point_at(1, 3)
	screen.click_on(1, 3)
	assert_array([screen.row, screen.cell]).is_equal([0, 0])
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(screen.waiting).is_false()
	assert_array(_rows(screen)[0]).is_equal(["Go", "Enter", "", "", "", "A"])
	# The wheel goes through the rows.
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(screen.row).is_equal(1)
	_button(MOUSE_BUTTON_WHEEL_UP)
	assert_int(screen.row).is_equal(0)


func test_a_click_on_reset_asks_it_meanwhile_the_pointer_moves_nothing() -> void:
	var screen := _open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	# Over Reset's cells, the cell kept: it has none.
	Mouse.move_onto(tree, _cell_point(screen, 2, 4))
	assert_array([screen.on_reset(), screen.cell]).is_equal([true, 0])
	Mouse.press_on(tree, _cell_point(screen, 2, 0))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Put back the default controls?")
	screen.point_at(0, 1)
	assert_bool(screen.on_reset()).is_true()
	_answer("ui_cancel")
	await get_tree().process_frame
	# The right button closes; closed, the pointer does nothing.
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(screen.is_closed()).is_true()
	screen.point_at(0, 1)
	assert_bool(screen.on_reset()).is_true()
