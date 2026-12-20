extends GdUnitTestSuite

# The player's controls (feature 44): four key cells and one pad cell per
# row, changed in the input map, kept with the options, put back by reset.

const World := preload("res://tests/support/walking_world.gd")

const ACTIONS: Array[String] = ["test_go", "test_back", "test_extra"]

var _world: World


static func key(code: Key, location := KEY_LOCATION_UNSPECIFIED) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.location = location
	event.pressed = true
	return event


static func button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


static func axis(which: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	return event


func before_test() -> void:
	_world = World.new(self)
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
	var with_ctrl := key(KEY_S)
	with_ctrl.ctrl_pressed = true
	for event: InputEvent in [
		key(KEY_ENTER), key(KEY_C), with_ctrl, axis(JOY_AXIS_LEFT_Y, -1.0), button(JOY_BUTTON_A)
	]:
		InputMap.action_add_event("test_go", event)
	InputMap.action_add_event("test_back", key(KEY_X))
	InputMap.action_add_event("test_back", button(JOY_BUTTON_B))
	InputMap.action_add_event("test_extra", key(KEY_V))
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
					{"action": "test_extra", "name": "Extra", "description": "More."},
					{"action": "test_missing", "name": "Missing", "description": "None."},
				],
				"needed": ["test_go", "test_back"],
			}
		)
	)
	_world.controls.capture_defaults()


func after_test() -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	_world.root.free()
	_world.cleanup()


func _names(action: String) -> Array:
	var shown := []
	for at in WgControlsService.KEY_CELLS + 1:
		shown.append(WgControlsService.name_of(_world.controls.cell(action, at)))
	return shown


func test_a_row_shows_four_key_cells_and_a_pad_cell() -> void:
	var controls := _world.controls
	# A row whose action the input map lacks is not shown.
	assert_array(controls.actions()).is_equal(ACTIONS)
	assert_array(_names("test_go")).is_equal(["Enter", "C", "", "", "A"])
	assert_array(_names("test_back")).is_equal(["X", "", "", "", "B"])
	# Ctrl+S and the left stick are no cell's: kept, never shown.
	assert_object(controls.pad_of("test_extra")).is_null()
	# A trigger pushed is a pad cell; the left stick is not.
	InputMap.action_add_event("test_extra", axis(JOY_AXIS_LEFT_X, 1.0))
	assert_object(controls.pad_of("test_extra")).is_null()
	InputMap.action_add_event("test_extra", axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	assert_str(WgControlsService.name_of(controls.pad_of("test_extra"))).is_equal("RT")
	# A key with a modifier held is no cell's; a fifth key neither.
	var with_shift := key(KEY_B)
	with_shift.shift_pressed = true
	for event: InputEvent in [with_shift, key(KEY_D), key(KEY_E), key(KEY_F), key(KEY_G)]:
		InputMap.action_add_event("test_extra", event)
	assert_array(_names("test_extra")).is_equal(["V", "D", "E", "F", "RT"])
	# The right stick names each way it is pushed.
	var names := []
	for value: float in [-1.0, 1.0]:
		names.append(WgControlsService.name_of(axis(JOY_AXIS_RIGHT_X, value)))
	assert_array(names).is_not_equal([names[0], names[0]])


func test_a_cell_changed_changes_the_input_map_at_once_what_no_cell_shows_kept() -> void:
	var controls := _world.controls
	controls.set_cell("test_go", 2, key(KEY_SPACE))
	controls.set_cell("test_go", WgControlsService.PAD_CELL, button(JOY_BUTTON_Y))
	assert_array(_names("test_go")).is_equal(["Enter", "C", "Space", "", "Y"])
	assert_bool(InputMap.event_is_action(key(KEY_SPACE), "test_go", true)).is_true()
	assert_bool(InputMap.event_is_action(button(JOY_BUTTON_Y), "test_go", true)).is_true()
	assert_bool(InputMap.event_is_action(button(JOY_BUTTON_A), "test_go", true)).is_false()
	var with_ctrl := key(KEY_S)
	with_ctrl.ctrl_pressed = true
	assert_bool(InputMap.event_is_action(with_ctrl, "test_go", true)).is_true()
	assert_bool(InputMap.event_is_action(axis(JOY_AXIS_LEFT_Y, -1.0), "test_go")).is_true()
	# The same key in another cell of the row leaves it; the keys fill the
	# cells from the first.
	controls.set_cell("test_go", 3, key(KEY_ENTER))
	assert_array(_names("test_go")).is_equal(["C", "Space", "Enter", "", "Y"])
	# A cell emptied.
	controls.set_cell("test_go", 0, null)
	assert_bool(InputMap.event_is_action(key(KEY_C), "test_go", true)).is_false()


func test_a_key_another_row_has_is_found_and_taken_unless_it_is_its_last() -> void:
	var controls := _world.controls
	assert_array(controls.owners_of(key(KEY_X), "test_go")).is_equal(["test_back"])
	assert_array(controls.owners_of(button(JOY_BUTTON_B))).is_equal(["test_back"])
	assert_array(controls.owners_of(key(KEY_X), "test_back")).is_empty()
	assert_array(controls.owners_of(key(KEY_Q))).is_empty()
	# A key two rows have: both, in the rows' order.
	InputMap.action_add_event("test_extra", key(KEY_X))
	assert_array(controls.owners_of(key(KEY_X), "test_go")).is_equal(["test_back", "test_extra"])
	InputMap.action_erase_event("test_extra", key(KEY_X))
	# A row with it in two cells (either Shift) once.
	InputMap.action_add_event("test_extra", key(KEY_SHIFT, KEY_LOCATION_LEFT))
	InputMap.action_add_event("test_extra", key(KEY_SHIFT, KEY_LOCATION_RIGHT))
	assert_array(controls.owners_of(key(KEY_SHIFT))).is_equal(["test_extra"])
	# test_back keeps B: X is not its last.
	assert_bool(controls.would_empty("test_back", key(KEY_X))).is_false()
	controls.take("test_back", key(KEY_X))
	assert_array(_names("test_back")).is_equal(["", "", "", "", "B"])
	# B is now its last, and it is needed.
	assert_bool(controls.would_empty("test_back", button(JOY_BUTTON_B))).is_true()
	# test_extra is not needed: its last may go.
	assert_bool(controls.would_empty("test_extra", key(KEY_V))).is_false()


func test_same_is_a_key_by_its_place_a_button_an_axis_pushed_the_same_way() -> void:
	var left := key(KEY_SHIFT, KEY_LOCATION_LEFT)
	assert_bool(WgControlsService.same(left, key(KEY_SHIFT))).is_true()
	assert_bool(WgControlsService.same(left, key(KEY_SHIFT, KEY_LOCATION_RIGHT))).is_false()
	var by_code := InputEventKey.new()
	by_code.keycode = KEY_C
	assert_bool(WgControlsService.same(by_code, key(KEY_C))).is_true()
	assert_bool(WgControlsService.same(key(KEY_C), button(JOY_BUTTON_A))).is_false()
	assert_bool(WgControlsService.same(button(JOY_BUTTON_A), button(JOY_BUTTON_A))).is_true()
	assert_bool(WgControlsService.same(button(JOY_BUTTON_A), button(JOY_BUTTON_B))).is_false()
	(
		assert_bool(
			WgControlsService.same(
				axis(JOY_AXIS_TRIGGER_LEFT, 0.7), axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
			)
		)
		. is_true()
	)
	(
		assert_bool(
			WgControlsService.same(axis(JOY_AXIS_RIGHT_X, -1.0), axis(JOY_AXIS_RIGHT_X, 1.0))
		)
		. is_false()
	)
	assert_bool(WgControlsService.same(null, key(KEY_C))).is_false()


func test_a_cell_takes_a_key_pressed_or_a_button_or_an_axis_pushed_past_half() -> void:
	assert_bool(WgControlsService.takes(key(KEY_C), false)).is_true()
	var echo := key(KEY_C)
	echo.echo = true
	assert_bool(WgControlsService.takes(echo, false)).is_false()
	var released := key(KEY_C)
	released.pressed = false
	assert_bool(WgControlsService.takes(released, false)).is_false()
	assert_bool(WgControlsService.takes(button(JOY_BUTTON_A), false)).is_false()
	assert_bool(WgControlsService.takes(button(JOY_BUTTON_A), true)).is_true()
	assert_bool(WgControlsService.takes(axis(JOY_AXIS_TRIGGER_LEFT, 0.6), true)).is_true()
	assert_bool(WgControlsService.takes(axis(JOY_AXIS_TRIGGER_LEFT, 0.3), true)).is_false()
	assert_bool(WgControlsService.takes(key(KEY_C), true)).is_false()


func test_kept_with_the_options_and_read_again_unknown_rows_dropped() -> void:
	var controls := _world.controls
	controls.set_cell("test_back", 1, key(KEY_SHIFT, KEY_LOCATION_RIGHT))
	controls.set_cell("test_back", WgControlsService.PAD_CELL, axis(JOY_AXIS_TRIGGER_LEFT, 0.8))
	controls.keep()
	# Only the changed row.
	var kept: Dictionary = _world.options.stored(WgControlsService.STORED)
	assert_array(kept.keys()).is_equal(["test_back"])
	_world.options.write()
	# Back to the defaults, then the file read again.
	controls.reset()
	assert_array(_names("test_back")).is_equal(["X", "", "", "", "B"])
	var file := FileAccess.get_file_as_string(_world.options.file_path)
	var data: Dictionary = JSON.parse_string(file)
	data[WgControlsService.STORED] = kept.merged({"test_gone": {"keys": []}})
	_world.sandbox.write_json("options.json", data)
	_world.options.read()
	controls.read()
	assert_array(_names("test_back")).is_equal(["X", "Shift", "", "", "LT"])
	(
		assert_bool(InputMap.event_is_action(key(KEY_SHIFT, KEY_LOCATION_RIGHT), "test_back", true))
		. is_true()
	)
	assert_bool(InputMap.event_is_action(button(JOY_BUTTON_B), "test_back", true)).is_false()
	assert_array(_world.logged).contains(
		["WARN kept controls of 'test_gone': no such row; dropped"]
	)


func test_starting_adds_the_options_entry_that_opens_the_screen() -> void:
	assert_bool(_world.options.has_option(&"controls")).is_false()
	_world.controls.start()
	assert_dict(_world.options.option(&"controls")).contains_key_value("opens", &"controls")


func test_reset_puts_back_every_default_and_forgets_the_kept_changes() -> void:
	var controls := _world.controls
	controls.set_cell("test_go", 0, key(KEY_Q))
	controls.take("test_back", key(KEY_X))
	assert_bool(controls.is_changed("test_go")).is_true()
	controls.keep()
	controls.reset()
	assert_array(_names("test_go")).is_equal(["Enter", "C", "", "", "A"])
	assert_array(_names("test_back")).is_equal(["X", "", "", "", "B"])
	assert_bool(controls.is_changed("test_go")).is_false()
	assert_object(_world.options.stored(WgControlsService.STORED)).is_null()
	var with_ctrl := key(KEY_S)
	with_ctrl.ctrl_pressed = true
	assert_bool(InputMap.event_is_action(with_ctrl, "test_go", true)).is_true()
