extends GdUnitTestSuite

# Studio's keys (feature 10 bis): added to the Godot actions the engine takes
# for its buttons, Godot's own kept, at play time and into a project.

const StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")
const PadDefaults := preload("res://addons/wildgrass/controls/pad_defaults.gd")


static func _key(
	code: Key, physical := false, location := KEY_LOCATION_UNSPECIFIED
) -> InputEventKey:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = code
	else:
		event.keycode = code
	event.location = location
	return event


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


## The keys of `events`, its joypad's left out: [code, side].
static func _codes(events: Array) -> Array:
	var codes := []
	for event: InputEvent in events:
		var key := event as InputEventKey
		if key != null:
			var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			codes.append([code, key.location])
	return codes


func test_each_button_gets_studio_s_keys_by_their_place_godot_s_kept_once() -> void:
	var shift_tab := _key(KEY_TAB)
	shift_tab.shift_pressed = true
	var now := {"ui_accept": [_key(KEY_ENTER), _key(KEY_SPACE)], "ui_focus_prev": [shift_tab]}
	var all := StudioKeys.added(func(action: String) -> Array: return now.get(action, []))
	assert_array(_codes(all["ui_accept"])).is_equal(
		[[KEY_ENTER, 0], [KEY_SPACE, 0], [KEY_C, 0], [KEY_KP_ENTER, 0]]
	)
	(
		assert_bool(
			(
				all["ui_accept"][2].physical_keycode == KEY_C
				and all["ui_accept"][2].keycode == KEY_NONE
			)
		)
		. is_true()
	)
	assert_array(_codes(all["ui_cancel"])).is_equal(
		[[KEY_X, 0], [KEY_BACKSPACE, 0], [KEY_ESCAPE, 0], [KEY_SHIFT, KEY_LOCATION_LEFT]]
	)
	assert_array(_codes(all["ui_focus_next"])).is_equal([[KEY_V, 0], [KEY_MENU, 0], [KEY_KP_3, 0]])
	# Shift+Tab is not Tab: Y's keys all added after it.
	assert_array(_codes(all["ui_focus_prev"])).is_equal(
		[[KEY_TAB, 0], [KEY_B, 0], [KEY_KP_1, 0], [KEY_SHIFT, KEY_LOCATION_RIGHT]]
	)
	# Z Q S D on an AZERTY keyboard: W A S D by their place.
	(
		assert_array(
			[
				_codes(all["ui_up"]),
				_codes(all["ui_left"]),
				_codes(all["ui_down"]),
				_codes(all["ui_right"])
			]
		)
		. is_equal(
			[
				[[KEY_UP, 0], [KEY_W, 0], [KEY_KP_8, 0]],
				[[KEY_LEFT, 0], [KEY_A, 0], [KEY_KP_4, 0]],
				[[KEY_DOWN, 0], [KEY_S, 0], [KEY_KP_2, 0]],
				[[KEY_RIGHT, 0], [KEY_D, 0], [KEY_KP_6, 0]]
			]
		)
	)
	assert_array(_codes(all["menu"])).is_equal(
		[[KEY_V, 0], [KEY_MENU, 0], [KEY_KP_3, 0], [KEY_ESCAPE, 0]]
	)


func test_each_button_gets_the_reference_s_joypad_button_and_the_stick_godot_s_kept_once() -> void:
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -0.8
	var now := {"ui_up": [PadDefaults.button_event(JOY_BUTTON_DPAD_UP), stick]}
	var all := StudioKeys.added(func(action: String) -> Array: return now.get(action, []))
	(
		assert_array(
			[
				_pads(all["ui_accept"]),
				_pads(all["ui_cancel"]),
				_pads(all["ui_focus_next"]),
				_pads(all["ui_focus_prev"]),
				_pads(all["menu"]),
			]
		)
		. is_equal(
			[
				[JOY_BUTTON_A],
				[JOY_BUTTON_B],
				[JOY_BUTTON_X],
				[JOY_BUTTON_Y],
				[JOY_BUTTON_X, JOY_BUTTON_START]
			]
		)
	)
	# Those only scripts read, HOME with none; one there kept once.
	now["button_select"] = [PadDefaults.button_event(JOY_BUTTON_BACK)]
	all = StudioKeys.added(func(action: String) -> Array: return now.get(action, []))
	(
		assert_array(
			[
				_pads(all["button_l3"]),
				_pads(all["button_r3"]),
				_pads(all["button_start"]),
				_pads(all["button_select"]),
				_pads(all["button_home"]),
			]
		)
		. is_equal(
			[
				[JOY_BUTTON_LEFT_STICK],
				[JOY_BUTTON_RIGHT_STICK],
				[JOY_BUTTON_START],
				[JOY_BUTTON_BACK],
				[]
			]
		)
	)
	# The pad's directions and the left stick, those there kept once.
	(
		assert_array(
			[
				_pads(all["ui_up"]),
				_pads(all["ui_down"]),
				_pads(all["ui_left"]),
				_pads(all["ui_right"])
			]
		)
		. is_equal(
			[
				[JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]],
				[JOY_BUTTON_DPAD_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
				[JOY_BUTTON_DPAD_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
				[JOY_BUTTON_DPAD_RIGHT, [JOY_AXIS_LEFT_X, 1.0]]
			]
		)
	)
	# The stick pushed the other way is another.
	(
		assert_bool(
			PadDefaults.has_button([stick], PadDefaults.button_event([JOY_AXIS_LEFT_Y, 1.0]))
		)
		. is_false()
	)
	(
		assert_bool(PadDefaults.has_button([_key(KEY_C)], PadDefaults.button_event(JOY_BUTTON_A)))
		. is_false()
	)
	var b := PadDefaults.button_event(JOY_BUTTON_B)
	assert_bool(PadDefaults.has_button([b], PadDefaults.button_event(JOY_BUTTON_A))).is_false()


func test_a_key_already_there_is_one_on_the_same_side_alone() -> void:
	assert_bool(StudioKeys.has_key([_key(KEY_C, true)], _key(KEY_C, true))).is_true()
	assert_bool(StudioKeys.has_key([_key(KEY_C)], _key(KEY_C, true))).is_true()
	(
		assert_bool(
			StudioKeys.has_key(
				[_key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)],
				_key(KEY_SHIFT, true, KEY_LOCATION_LEFT)
			)
		)
		. is_false()
	)
	var with_control := _key(KEY_C)
	with_control.ctrl_pressed = true
	(
		assert_bool(
			StudioKeys.has_key([with_control, InputEventJoypadButton.new()], _key(KEY_C, true))
		)
		. is_false()
	)


func test_added_to_godot_s_input_map_then_taken_back_as_it_was() -> void:
	var before := InputMap.action_get_events("ui_accept").size()
	# The engine's `menu`, made as it started, out for this test.
	var engine_menu := InputMap.action_get_events("menu")
	InputMap.erase_action("menu")
	var done := StudioKeys.add_to_input_map()
	assert_bool(InputMap.has_action("menu")).is_true()
	assert_array(_codes(InputMap.action_get_events("menu"))).is_equal(
		[[KEY_V, 0], [KEY_MENU, 0], [KEY_KP_3, 0], [KEY_ESCAPE, 0]]
	)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_C
	press.keycode = KEY_C
	press.pressed = true
	assert_bool(InputMap.event_is_action(press, "ui_accept", true)).is_true()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	assert_bool(InputMap.event_is_action(pad, "ui_accept", true)).is_true()
	# Twice adds nothing more.
	var again := StudioKeys.add_to_input_map()
	assert_array([again["made"], again["added"]]).is_equal([[], {}])
	StudioKeys.remove(done)
	assert_bool(InputMap.has_action("menu")).is_false()
	assert_int(InputMap.action_get_events("ui_accept").size()).is_equal(before)
	assert_bool(InputMap.event_is_action(press, "ui_accept", true)).is_false()
	# The pad's A is the engine's (feature 44): it stays.
	assert_bool(InputMap.event_is_action(pad, "ui_accept", true)).is_true()
	InputMap.add_action("menu", PadDefaults.DEAD_ZONE)
	for event: InputEvent in engine_menu:
		InputMap.action_add_event("menu", event)


func test_written_into_a_project_s_input_settings_its_dead_zones_kept_once() -> void:
	var project := {
		"input/ui_accept":
		{
			"deadzone": 0.5,
			"events":
			[
				_key(KEY_ENTER),
				_key(KEY_C, true),
				_key(KEY_SPACE),
				_key(KEY_KP_ENTER),
				PadDefaults.button_event(JOY_BUTTON_A)
			]
		},
		"input/ui_cancel": {"deadzone": 0.5, "events": [_key(KEY_ESCAPE)]}
	}
	var written := StudioKeys.settings(
		func(setting: String) -> Dictionary: return project.get(setting, {})
	)
	# ui_accept has them all already: left as it is.
	assert_bool(written.has("input/ui_accept")).is_false()
	assert_float(written["input/ui_cancel"]["deadzone"]).is_equal(0.5)
	assert_array(_codes(written["input/ui_cancel"]["events"])).is_equal(
		[[KEY_ESCAPE, 0], [KEY_X, 0], [KEY_BACKSPACE, 0], [KEY_SHIFT, KEY_LOCATION_LEFT]]
	)
	assert_float(written["input/menu"]["deadzone"]).is_equal(0.2)
	assert_array(written.keys()).is_equal(
		[
			"input/ui_cancel",
			"input/ui_focus_next",
			"input/ui_focus_prev",
			"input/ui_up",
			"input/ui_down",
			"input/ui_left",
			"input/ui_right",
			"input/menu",
			"input/button_l",
			"input/button_r",
			"input/button_l2",
			"input/button_r2",
			"input/button_l3",
			"input/button_r3",
			"input/button_start",
			"input/button_select",
			"input/button_home"
		]
	)
	project.merge(written, true)
	(
		assert_dict(
			StudioKeys.settings(
				func(setting: String) -> Dictionary: return project.get(setting, {})
			)
		)
		. is_empty()
	)
