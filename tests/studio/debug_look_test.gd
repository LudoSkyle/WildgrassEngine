extends GdUnitTestSuite

# Studio's debug screen (design 43): the debug tools drawn as Studio's
# screens; pictures made by the test.

const Mouse := preload("res://tests/support/mouse.gd")
const World := preload("res://tests/support/walking_world.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_world.maps.traveller = _world.walker(Vector2i(5, 5))
	var skins := _world.sandbox.root + "skins/"
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		[skins + "message", 24, 24],
		[skins + "m_3", 24, 24],
		[skins + "cursor", 16, 16],
		[folder + "team/fond", 336, 256],
		[folder + "tcard/button_background", 320, 26],
		[folder + "pokedex/buttons", 149, 39],
	]:
		DirAccess.make_dir_recursive_absolute(str(picture[0]).get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(
			picture[0] + ".png"
		)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": skins,
			"interface_folder": folder,
			"frames": [{"skin": "message", "name": "X"}]
		}
	)
	_world.screens.set_scene(
		&"debug", "res://addons/wildgrass/studio/look/studio_debug_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _open() -> WgStudioDebugScreen:
	return _world.debug.open() as WgStudioDebugScreen


## A game page of `count` tools, each staying.
func _tools(count: int) -> void:
	for at in count:
		_world.debug.add_tool(
			StringName("tool_%d" % at), "Tool %d" % at, func() -> bool: return true
		)


## Opens the tools on the game's page, second on the first.
func _open_game() -> WgStudioDebugScreen:
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	return screen


## Rows relative to the first shown.
func _rows(state: Array) -> Array:
	var rows: Array = state[1]
	return rows.map(func(y: float) -> float: return y - rows[0])


func _ten_rows() -> Array:
	return range(0, 160, 16).map(func(y: int) -> float: return float(y))


## The lines shown in the window, top to bottom, and the cursor's row.
func _window_state(screen: WgStudioDebugScreen) -> Array:
	var shown: Array = []
	var rows: Array = []
	for line: Control in screen._buttons:
		if line.visible:
			shown.append((line as Label).text)
			rows.append(line.position.y)
	var cursor := screen.get_node("Window/Cursor") as Control
	return [shown, rows, cursor.position]


func test_a_band_with_the_title_the_lines_in_the_player_s_frame_the_keys_at_the_bottom() -> void:
	var screen := _open()
	assert_object(screen).is_not_null()
	assert_object(screen.get_node("Background")).is_not_null()
	var band := screen.get_node("Band") as Control
	assert_object(Rect2(band.position, band.size)).is_equal(Rect2(0, 0, 320, 24))
	var heading := screen.get_node("Band/Title") as Label
	assert_str(heading.text).is_equal(
		_world.debug.label_of({"label": screen.pages[0]["title"]}, _world.texts)
	)
	var window := screen.get_node("Window") as Panel
	assert_object(Rect2(window.position, window.size)).is_equal(Rect2(40, 34, 240, 176))
	var box := window.get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "message"))
	var arrow := screen.get_node("Window/Cursor") as TextureRect
	assert_object(arrow.texture).is_same(_Look.skin(_look(), "cursor"))
	(
		assert_array(
			[
				(screen.get_node("Keys/Key0") as Control).visible,
				(screen.get_node("Keys/Key3") as Control).visible
			]
		)
		. is_equal([true, true])
	)
	# The engine's lines, Back last, written as Studio writes.
	assert_array(screen.labels()).is_equal(
		(
			_world.debug.lines(_world.debug.first_page()).map(
				func(line: Dictionary) -> String: return _world.debug.label_of(line, _world.texts)
			)
			+ [_world.texts.label("wg.back")]
		)
	)
	screen.close()
	_world.dialogue.style = "m_3"
	screen = _open()
	box = (screen.get_node("Window") as Panel).get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "m_3"))


func test_ten_lines_at_a_time_the_window_following_the_cursor_round() -> void:
	_tools(13)
	var screen := _open_game()
	# The game's page: 13 tools and Back.
	assert_int(screen.labels().size()).is_equal(14)
	var state := _window_state(screen)
	assert_array(state[0]).is_equal(range(10).map(func(at: int) -> String: return "Tool %d" % at))
	assert_array(_rows(state)).is_equal(_ten_rows())
	var first_row: float = state[1][0]
	assert_vector(state[2]).is_equal(Vector2(10, 8))
	for _step in 11:
		_press("ui_down")
	state = _window_state(screen)
	# The cursor on Tool 11, the last row: Tool 2 to Tool 11 shown.
	assert_array(state[0]).is_equal(
		range(2, 12).map(func(at: int) -> String: return "Tool %d" % at)
	)
	assert_vector(state[2]).is_equal(Vector2(10, 8 + 16 * 9))
	# Round from the first to Back, the last ten shown.
	for _step in 11:
		_press("ui_up")
	_press("ui_up")
	assert_int(screen.cursor).is_equal(13)
	state = _window_state(screen)
	assert_str(str(state[0][-1])).is_equal(_world.texts.label("wg.back"))
	assert_vector(state[2]).is_equal(Vector2(10, 8 + 16 * 9))
	# Up to Tool 5, the window kept; a tool staying keeps it too.
	for _step in 8:
		_press("ui_up")
	state = _window_state(screen)
	var last_ten := range(4, 13).map(func(at: int) -> String: return "Tool %d" % at)
	last_ten.append(_world.texts.label("wg.back"))
	assert_array(state[0]).is_equal(last_ten)
	assert_array(state[1]).is_equal(_ten_rows().map(func(y: float) -> float: return y + first_row))
	assert_vector(state[2]).is_equal(Vector2(10, 8 + 16))
	_press("ui_accept")
	assert_array(_window_state(screen)[0]).is_equal(last_ten)


func test_a_page_grown_shorter_shows_from_its_first_line() -> void:
	_tools(12)
	# The last tool takes five away and stays.
	_world.debug.add_tool(
		&"tool_12",
		"Tool 12",
		func() -> bool:
			for at in 5:
				_world.debug.remove_tool(StringName("tool_%d" % at))
			return true
	)
	var screen := _open_game()
	_press("ui_up")
	_press("ui_up")
	assert_int(screen.cursor).is_equal(12)
	_press("ui_accept")
	var shown := range(5, 13).map(func(at: int) -> String: return "Tool %d" % at)
	shown.append(_world.texts.label("wg.back"))
	var state := _window_state(screen)
	assert_array(state[0]).is_equal(shown)
	assert_vector(state[2]).is_equal(Vector2(10, 8 + 16 * 8))


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_back_s_key_button_closes_the_tools() -> void:
	var screen := _open()
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
