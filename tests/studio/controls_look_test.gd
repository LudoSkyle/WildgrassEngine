extends GdUnitTestSuite

# Studio's controls screen (feature 44): the engine's controls screen drawn
# as the reference draws it; pictures made by the test, their sizes
# Studio's.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const Controls := preload("res://tests/controls/controls_test.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const Mouse := preload("res://tests/support/mouse.gd")

## Ten rows: more than the eight shown.
const ACTIONS: Array[String] = [
	"test_go",
	"test_back",
	"test_2",
	"test_3",
	"test_4",
	"test_5",
	"test_6",
	"test_7",
	"test_8",
	"test_9",
]

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["team/win_txt", 241, 23],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["pokedex/key_short_xbox", 128, 80],
		["key_binding/cadre", 314, 164],
		["key_binding/overlay_en", 320, 28],
		["key_binding/selecteur_blue", 50, 15],
		["key_binding/selecteur_red", 14, 14],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"interface_folder": folder})
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
	InputMap.action_add_event("test_go", Controls.key(KEY_ENTER))
	InputMap.action_add_event("test_go", Controls.button(JOY_BUTTON_A))
	InputMap.action_add_event("test_back", Controls.key(KEY_X))
	InputMap.action_add_event("test_back", Controls.key(KEY_F5))
	var rows := []
	for action in ACTIONS:
		rows.append({"action": action, "name": action, "description": action + " help"})
	rows[0] = {"action": "test_go", "name": "Go", "description": "Goes."}
	_world.sandbox.write_json("config/controls.json", {"rows": rows, "needed": []})
	_world.controls.capture_defaults()
	_world.screens.set_scene(
		&"controls", "res://addons/wildgrass/studio/look/studio_controls_screen.tscn"
	)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	_world.root.free()
	_world.cleanup()


func _open() -> WgStudioControlsScreen:
	return _world.screens.open(&"controls") as WgStudioControlsScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)


func _send(event: InputEvent) -> void:
	_world.screens.handle_input(event)


func _write() -> void:
	if _world.dialogue.box != null:
		_world.dialogue.box.set_process(false)
		_world.dialogue.box.advance(10.0)


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


func _text(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


## The sheet's cell a picture shows: its index, `columns` to a row.
func _cell(picture: TextureRect, columns: int) -> int:
	var region := (picture.texture as AtlasTexture).region
	return int(region.position.y / 16) * columns + int(region.position.x / 16)


func _row_cells(screen: WgStudioControlsScreen, at: int) -> Array:
	var cells := []
	for at_cell in WgControlsScreen.PAD_CELL + 1:
		var columns := 8 if at_cell == WgControlsScreen.PAD_CELL else 10
		cells.append(_cell(screen.cell_picture(at, at_cell), columns))
	return cells


func test_the_frame_its_columns_and_a_row_per_action_as_the_reference_draws_them() -> void:
	var screen := _open()
	assert_that(_node(screen, "Header").position).is_equal(Vector2.ZERO)
	assert_that(_node(screen, "Frame").position).is_equal(Vector2(3, 48))
	var columns := []
	for at in 3:
		columns.append(_node(screen, "Frame/Column%d" % at).position.x)
		columns.append(_text(screen, "Frame/Column%d" % at))
	assert_array(columns).is_equal([12.0, "Key", 72.0, "Description", 208.0, "Binding"])
	assert_that(_node(screen, "Frame/Rows").position).is_equal(Vector2(0, 26))
	assert_that(_node(screen, "Frame/Rows").size).is_equal(Vector2(314, 128))
	assert_bool(_node(screen, "Frame/Rows").clip_contents).is_true()
	var list := "Frame/Rows/List/"
	assert_that(_node(screen, list + "Row1").position).is_equal(Vector2(0, 16))
	assert_str(_text(screen, list + "Row0/Name")).is_equal("Go")
	assert_that(_node(screen, list + "Row0/Name").position.x).is_equal(12.0)
	assert_str(_text(screen, list + "Row0/Description/Text")).is_equal("Goes.")
	# A description is cut where the keys start.
	assert_that(_node(screen, list + "Row0/Description").position).is_equal(Vector2(72, 0))
	assert_that(_node(screen, list + "Row0/Description").size).is_equal(Vector2(134, 16))
	assert_bool(_node(screen, list + "Row0/Description").clip_contents).is_true()
	var places := []
	for at_cell in 5:
		places.append(_node(screen, list + "Row0/Cell%d" % at_cell).position)
	assert_array(places).is_equal(
		[Vector2(208, 0), Vector2(224, 0), Vector2(240, 0), Vector2(256, 0), Vector2(272, 0)]
	)
	# Enter, three blank keys, the pad's A; X, F5 (no picture: blank), the
	# blank pad.
	assert_array(_row_cells(screen, 0)).is_equal([38, 49, 49, 49, 0])
	assert_array(_row_cells(screen, 1)).is_equal([23, 49, 49, 49, 32])
	# No Reset row: ten rows, as many lines.
	assert_int(_node(screen, "Frame/Rows/List").get_child_count()).is_equal(10 + 2)


func test_the_selectors_follow_the_cursor_and_the_list_scrolls_round_without_reset() -> void:
	var screen := _open()
	var selectors := func() -> Array:
		return [
			_node(screen, "Frame/Rows/List/RowSelector").position,
			_node(screen, "Frame/Rows/List/CellSelector").position,
			_node(screen, "Frame/Rows/List").position.y,
		]
	assert_array(selectors.call()).is_equal([Vector2(11, 1), Vector2(209, 1), 0.0])
	_press("ui_right")
	_press("ui_down")
	assert_array(selectors.call()).is_equal([Vector2(11, 17), Vector2(225, 17), 0.0])
	# Down to the fifth row: the list scrolls, the cursor's row fourth shown.
	for step in 3:
		_press("ui_down")
	assert_array(selectors.call()).is_equal([Vector2(11, 65), Vector2(225, 65), -16.0])
	# Up from the first goes round to the last, past no Reset row.
	for step in 5:
		_press("ui_up")
	assert_int(screen.row).is_equal(9)
	assert_bool(screen.on_reset()).is_false()
	assert_float(_node(screen, "Frame/Rows/List").position.y).is_equal(-32.0)
	_press("ui_down")
	assert_int(screen.row).is_equal(0)


func test_the_selectors_are_under_every_row_s_words_and_keys() -> void:
	var screen := _open()
	var under := func() -> Array:
		var names: Array = []
		for at in 3:
			names.append(str(_node(screen, "Frame/Rows/List").get_child(at).name))
		return names
	assert_array(under.call()).is_equal(["RowSelector", "CellSelector", "Row0"])
	# The rows made again: still under them.
	screen._show_rows()
	assert_array(under.call()).is_equal(["RowSelector", "CellSelector", "Row0"])


func test_the_key_buttons_show_the_actions_keys_as_bound_now() -> void:
	var screen := _open()
	var words := []
	for at in 4:
		words.append(_text(screen, "Keys/Key%d/Word" % at))
	assert_array(words).is_equal([": Chg. key", ": Sel. key", ": Reset", ": Quit"])
	var cells := []
	for at in 4:
		cells.append(_cell(_node(screen, "Keys/Key%d/Key" % at) as TextureRect, 10))
	(
		assert_array(cells)
		. is_equal(
			[
				screen.key_cell_of("ui_accept"),
				screen.key_cell_of("ui_right"),
				screen.key_cell_of("ui_focus_prev"),
				screen.key_cell_of("ui_cancel"),
			]
		)
	)
	# The first key the sheet has: F5 has no picture, X has.
	InputMap.action_erase_events("test_back")
	InputMap.action_add_event("test_back", Controls.key(KEY_F5))
	InputMap.action_add_event("test_back", Controls.key(KEY_X))
	assert_int(screen.key_cell_of("test_back")).is_equal(23)
	assert_int(screen.key_cell_of("test_none")).is_equal(49)


func test_a_key_awaited_blinks_its_cell_says_so_on_the_line_and_cancel_alone() -> void:
	var screen := _open()
	# The blink starts as the key is awaited, whatever the time before.
	screen._process(0.5)
	_press("ui_accept")
	assert_bool(screen.waiting).is_true()
	assert_bool(_node(screen, "Line").visible).is_true()
	assert_str(_text(screen, "Line/Text")).is_equal("Press a key")
	assert_bool(_node(screen, "Keys/Key0").visible).is_false()
	assert_str(_text(screen, "Keys/Key3/Word")).is_equal(": cancel")
	var picture := screen.cell_picture(0, 0)
	screen._process(0.25)
	assert_bool(picture.visible).is_true()
	screen._process(0.5)
	assert_bool(picture.visible).is_false()
	screen._process(0.5)
	assert_bool(picture.visible).is_true()
	_send(Controls.key(KEY_P))
	assert_bool(screen.waiting).is_false()
	assert_bool(_node(screen, "Line").visible).is_false()
	assert_str(_text(screen, "Keys/Key3/Word")).is_equal(": Quit")
	assert_array(_row_cells(screen, 0)).is_equal([15, 49, 49, 49, 0])
	# Not waiting, the cell shows whatever the time.
	screen._process(0.5)
	assert_bool(picture.visible).is_true()


func test_an_input_no_picture_shows_is_refused_as_the_reference_takes_only_those() -> void:
	var screen := _open()
	screen.has_joypad = func() -> bool: return true
	_press("ui_accept")
	_send(Controls.key(KEY_F5))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Invalid key")
	assert_bool(screen.waiting).is_false()
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_row_cells(screen, 0)).is_equal([38, 49, 49, 49, 0])
	assert_bool(InputMap.event_is_action(Controls.key(KEY_F5), "test_go", true)).is_false()
	# The pad cell: the right stick has no picture, a trigger has.
	for step in 4:
		_press("ui_right")
	_press("ui_accept")
	_send(Controls.axis(JOY_AXIS_RIGHT_X, 1.0))
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Invalid key")
	_press("ui_accept")
	await get_tree().process_frame
	_press("ui_accept")
	_send(Controls.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	assert_array(_row_cells(screen, 0)).is_equal([38, 49, 49, 49, 13])


func test_with_no_row_shown_confirm_does_nothing() -> void:
	for action in ACTIONS:
		InputMap.erase_action(action)
	var screen := _open()
	_press("ui_accept")
	assert_bool(screen.waiting).is_false()
	assert_bool(screen._busy).is_false()
	assert_bool(screen.on_reset()).is_false()


func test_studio_s_y_asks_to_reset_then_puts_back_every_default() -> void:
	var screen := _open()
	_world.controls.set_cell("test_go", 0, Controls.key(KEY_P))
	_press("ui_focus_prev")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Put back the default controls?")
	_press("ui_accept")
	_write()
	await get_tree().process_frame
	assert_array(_row_cells(screen, 0)).is_equal([38, 49, 49, 49, 0])
	# Not while a key is awaited: Y is that key, nothing asked.
	_press("ui_accept")
	_press("ui_focus_prev")
	assert_bool(screen.waiting).is_true()
	assert_bool(screen._busy).is_false()


func test_a_key_s_picture_is_the_letter_the_keyboard_shows_a_pad_s_its_button() -> void:
	var cells := []
	for code: Key in [KEY_A, KEY_Z, KEY_0, KEY_9, KEY_KP_0, KEY_KP_9, KEY_SPACE, KEY_ESCAPE]:
		cells.append(WgStudioControlsScreen.key_cell(Controls.key(code)))
	assert_array(cells).is_equal([0, 25, 26, 35, 26, 35, 36, 42])
	var sides := [
		Controls.key(KEY_SHIFT, KEY_LOCATION_RIGHT), Controls.key(KEY_CTRL), Controls.key(KEY_DOWN)
	]
	cells = sides.map(func(key: InputEvent) -> int: return WgStudioControlsScreen.key_cell(key))
	assert_array(cells).is_equal([39, 40, 46])
	assert_int(WgStudioControlsScreen.key_cell(Controls.key(KEY_F5))).is_equal(-1)
	assert_int(WgStudioControlsScreen.key_cell(Controls.button(JOY_BUTTON_A))).is_equal(-1)
	var pads := []
	for given: InputEvent in [
		Controls.button(JOY_BUTTON_B),
		Controls.button(JOY_BUTTON_DPAD_LEFT),
		Controls.button(JOY_BUTTON_START),
		Controls.button(JOY_BUTTON_RIGHT_STICK),
		Controls.axis(JOY_AXIS_TRIGGER_LEFT, 1.0),
		Controls.axis(JOY_AXIS_TRIGGER_LEFT, -1.0),
		Controls.axis(JOY_AXIS_RIGHT_Y, 1.0),
		Controls.button(JOY_BUTTON_GUIDE),
		Controls.key(KEY_A),
	]:
		pads.append(WgStudioControlsScreen.pad_cell(given))
	assert_array(pads).is_equal([1, 7, 9, 15, 12, -1, -1, -1, -1])


func test_a_studio_project_shows_its_buttons_first_in_the_reference_s_order() -> void:
	var actions := []
	for row: Dictionary in StudioProject.Studio.controls_config()["rows"]:
		actions.append(row["action"])
	(
		assert_array(actions)
		. is_equal(
			[
				"ui_accept",
				"ui_cancel",
				"ui_focus_next",
				"ui_focus_prev",
				"ui_up",
				"ui_down",
				"ui_right",
				"ui_left",
				"run",
				"menu",
				"button_l",
				"button_r",
				"button_l2",
				"button_r2",
			]
		)
	)
	# Installed, it is the config's, a game's own file left out.
	DirAccess.remove_absolute(_world.sandbox.root + "config/controls.json")
	_studio = StudioProject.install(_world)
	assert_str(str(_world.controls.config().rows[2]["action"])).is_equal("ui_focus_next")


func test_the_mouse_reaches_a_key_s_picture_a_row_scrolled_away_none() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	await get_tree().process_frame
	Mouse.move_onto(screen.cell_picture(1, 2))
	assert_array([screen.row, screen.cell]).is_equal([1, 2])
	assert_vector(_node(screen, "Frame/Rows/List/CellSelector").position).is_equal(Vector2(241, 17))
	# The tenth row, past the eight shown: cut away, out of the pointer's
	# reach.
	Mouse.move_onto(screen.cell_picture(9, 0))
	assert_int(screen.row).is_equal(1)
	# Row 5 would scroll the list under the pointer: nothing.
	Mouse.move_onto(screen.cell_picture(5, 0))
	assert_int(screen.row).is_equal(1)
	# Resting at the list's bottom edge: a row at a time.
	var window := _node(screen, "Frame/Rows")
	Mouse.move_onto(window, Vector2(4, window.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_array([screen.row, screen.cell]).is_equal([2, 2])
	Mouse.press_on(screen.cell_picture(0, WgControlsScreen.PAD_CELL))
	assert_array([screen.row, screen.cell]).is_equal([0, WgControlsScreen.PAD_CELL])
	# No joypad: the pad cell says so; a key cell waits.
	assert_bool(screen.waiting).is_false()
	_write()
	_press("ui_accept")
	await get_tree().process_frame
	Mouse.press_on(screen.cell_picture(0, 0))
	assert_bool(screen.waiting).is_true()


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_a_key_button_presses_the_action_it_shows_cancel_while_awaiting() -> void:
	var screen := _open()
	_click_key(screen, 2)
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Put back the default controls?")
	_press("ui_cancel")
	_write()
	await get_tree().process_frame
	_press("ui_accept")
	assert_bool(screen.waiting).is_true()
	_click_key(screen, 3)
	assert_bool(screen.waiting).is_false()
	assert_bool(screen.is_closed()).is_false()
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
