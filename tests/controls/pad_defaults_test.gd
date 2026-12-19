extends GdUnitTestSuite

# The joypad every game gets (feature 44): Studio's buttons on Godot's
# actions, the actions the engine reads made if missing, a game's own kept.

const PadDefaults := preload("res://addons/wildgrass/controls/pad_defaults.gd")


## The joypad's of `events`: a button's index, or [axis, side].
static func _pads(events: Array) -> Array:
	var pads := []
	for event: InputEvent in events:
		if event is InputEventJoypadButton:
			pads.append((event as InputEventJoypadButton).button_index)
		elif event is InputEventJoypadMotion:
			var motion := event as InputEventJoypadMotion
			pads.append([motion.axis, signf(motion.axis_value)])
	return pads


## The physical keys of `events`.
static func _keys(events: Array) -> Array:
	var keys := []
	for event: InputEvent in events:
		if event is InputEventKey:
			keys.append((event as InputEventKey).physical_keycode)
	return keys


static func _press(button: JoyButton) -> InputEventJoypadButton:
	var pad := InputEventJoypadButton.new()
	pad.button_index = button
	pad.pressed = true
	return pad


## Runs `check` with `actions` out of the input map, then puts them back as
## they were.
func _without(actions: Array[String], check: Callable) -> void:
	var kept := {}
	for action in actions:
		if InputMap.has_action(action):
			kept[action] = [
				InputMap.action_get_deadzone(action), InputMap.action_get_events(action)
			]
			InputMap.erase_action(action)
	check.call()
	for action in actions:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		if kept.has(action):
			InputMap.add_action(action, kept[action][0])
			for event: InputEvent in kept[action][1]:
				InputMap.action_add_event(action, event)


func test_every_game_gets_studio_s_joypad_buttons() -> void:
	# The engine added them as it started; added again here for those
	# another suite took, then taken back.
	var done := PadDefaults.add_to_input_map()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_A), "ui_accept", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_B), "ui_cancel", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_X), "ui_focus_next", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_Y), "ui_focus_prev", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_X), "menu", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_START), "menu", true)).is_true()
	assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_B), "run", true)).is_true()
	(
		assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_LEFT_SHOULDER), "button_l", true))
		. is_true()
	)
	(
		assert_bool(InputMap.event_is_action(_press(JOY_BUTTON_RIGHT_SHOULDER), "button_r", true))
		. is_true()
	)
	assert_array(_pads(InputMap.action_get_events("button_l2"))).contains(
		[[JOY_AXIS_TRIGGER_LEFT, 1.0]]
	)
	assert_array(_pads(InputMap.action_get_events("button_r2"))).contains(
		[[JOY_AXIS_TRIGGER_RIGHT, 1.0]]
	)
	# Godot's directions and stick there, none twice.
	assert_array(_pads(InputMap.action_get_events("ui_up"))).is_equal(
		[JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]]
	)
	PadDefaults.remove(done)


func test_an_action_the_game_lacks_is_made_with_the_keys_of_before() -> void:
	_without(
		["menu", "run", "button_l"],
		func() -> void:
			var done := PadDefaults.add_to_input_map()
			assert_array(done["made"]).contains_exactly_in_any_order(["menu", "run", "button_l"])
			assert_array(_keys(InputMap.action_get_events("menu"))).is_equal([KEY_ESCAPE])
			assert_array(_keys(InputMap.action_get_events("run"))).is_equal([KEY_SHIFT])
			assert_array(_keys(InputMap.action_get_events("button_l"))).is_empty()
			assert_array(_pads(InputMap.action_get_events("menu"))).is_equal(
				[JOY_BUTTON_X, JOY_BUTTON_START]
			)
			assert_float(InputMap.action_get_deadzone("run")).is_equal_approx(
				PadDefaults.DEAD_ZONE, 0.001
			)
			PadDefaults.remove(done)
			assert_bool(InputMap.has_action("menu")).is_false()
			assert_bool(InputMap.has_action("run")).is_false()
	)


func test_a_game_s_own_buttons_are_kept_and_none_added_twice() -> void:
	var y := PadDefaults.button_event(JOY_BUTTON_Y)
	# A game's Y on cancel stays; B joins it.
	assert_array(_pads(PadDefaults.with_buttons("ui_cancel", [y]))).is_equal(
		[JOY_BUTTON_Y, JOY_BUTTON_B]
	)
	var b := PadDefaults.button_event(JOY_BUTTON_B)
	assert_array(_pads(PadDefaults.with_buttons("ui_cancel", [b]))).is_equal([JOY_BUTTON_B])
	# The stick pushed up at 0.8 is the stick up already; down is another.
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -0.8
	assert_bool(PadDefaults.has_button([stick], PadDefaults.button_event([JOY_AXIS_LEFT_Y, -1.0])))
	(
		assert_bool(
			PadDefaults.has_button([stick], PadDefaults.button_event([JOY_AXIS_LEFT_Y, 1.0]))
		)
		. is_false()
	)
	assert_bool(PadDefaults.has_button([b], PadDefaults.button_event(JOY_BUTTON_A))).is_false()
	# An action with no buttons of the engine's gets none.
	assert_array(PadDefaults.with_buttons("ui_page_up", [])).is_empty()
	# Twice adds nothing more.
	var first := PadDefaults.add_to_input_map()
	var again := PadDefaults.add_to_input_map()
	PadDefaults.remove(first)
	assert_array([again["made"], again["added"]]).is_equal([[], {}])


func test_a_game_that_wants_no_joypad_gets_none() -> void:
	assert_bool(WgControlsConfig.new().joypad).is_true()
	_without(
		["menu"],
		func() -> void:
			assert_dict(PadDefaults.install(false)).is_empty()
			assert_bool(InputMap.has_action("menu")).is_false()
			var done := PadDefaults.install(true)
			assert_bool(InputMap.has_action("menu")).is_true()
			PadDefaults.remove(done)
	)


func test_the_map_s_menu_and_the_pc_s_keys_are_the_joypad_s() -> void:
	assert_str(WgMovementConfig.new().actions["menu"]).is_equal("menu")
	var pc := WgBoxesConfig.new().actions
	(
		assert_array(
			[pc["switch_view"], pc["switch_mode"], pc["previous_battle"], pc["next_battle"]]
		)
		. is_equal(["button_r2", "button_l2", "button_l", "button_r"])
	)
	assert_array([pc["move_marked"], pc["details"]]).is_equal(["", ""])
