extends GdUnitTestSuite

# Studio's column menu (design 43): the pause menu as an older game draws
# it, with Studio's pictures; pictures made by the test.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	for picture: Array in [["message", 24, 24], ["m_3", 24, 24], ["cursor", 16, 16]]:
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(
			skins + picture[0] + ".png"
		)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json", {"skins_folder": skins, "frames": [{"skin": "message", "name": "X"}]}
	)
	_world.screens.set_scene(
		&"menu", "res://addons/wildgrass/studio/look/studio_column_menu_screen.tscn"
	)
	_world.trainer.reset()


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


func _opened() -> WgStudioColumnMenuScreen:
	var screen := _world.menu.open() as WgStudioColumnMenuScreen
	await get_tree().process_frame
	return screen


func _window(screen: WgStudioColumnMenuScreen) -> Panel:
	return screen.get_node("Menu") as Panel


## The cursor's place in the window.
func _cursor_at(screen: WgStudioColumnMenuScreen) -> Vector2:
	return (screen.get_node("Menu/Cursor") as Control).position


func test_a_column_of_the_entries_in_a_window_fitting_them_in_the_top_right_corner() -> void:
	var screen := await _opened()
	var shown := _world.menu.shown()
	assert_int(shown.size()).is_greater(1)
	var window := _window(screen)
	var screen_size := screen.get_viewport_rect().size
	assert_object(window.get_global_rect()).is_equal(
		Rect2(screen_size.x - 96, 0, 96, 16 + 16 * shown.size())
	)
	var written: Array = []
	var places: Array = []
	for line: Control in screen._buttons:
		written.append((line as Label).text)
		places.append(line.position.y - (screen._buttons[0] as Control).position.y)
	assert_array(written).is_equal(
		shown.map(func(entry: Dictionary) -> String: return _world.texts.label(entry["text"]))
	)
	assert_array(places).is_equal(
		range(0, 16 * shown.size(), 16).map(func(y: int) -> float: return float(y))
	)
	assert_vector((screen.get_node("Menu/Entries") as Control).position).is_equal(Vector2(18, 8))


func test_its_window_is_the_player_s_message_frame_and_studio_s_cursor() -> void:
	var screen := await _opened()
	var box := _window(screen).get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "message"))
	var arrow := screen.get_node("Menu/Cursor") as TextureRect
	assert_object(arrow.texture).is_same(_Look.skin(_look(), "cursor"))
	screen.close()
	_world.dialogue.style = "m_3"
	screen = await _opened()
	box = _window(screen).get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "m_3"))


func test_the_cursor_goes_round_and_each_opening_starts_on_the_first_entry() -> void:
	var screen := await _opened()
	var shown := _world.menu.shown()
	assert_vector(_cursor_at(screen)).is_equal(Vector2(6, 8))
	_press("ui_down")
	_press("ui_down")
	assert_vector(_cursor_at(screen)).is_equal(Vector2(6, 40))
	assert_str(String(screen.selected())).is_equal(String(shown[2]["id"]))
	_press("ui_up")
	_press("ui_up")
	_press("ui_up")
	assert_str(String(screen.selected())).is_equal(String(shown[-1]["id"]))
	assert_vector(_cursor_at(screen)).is_equal(Vector2(6, 8 + 16 * (shown.size() - 1)))
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	screen = await _opened()
	assert_str(String(screen.selected())).is_equal(String(shown[0]["id"]))
	assert_vector(_cursor_at(screen)).is_equal(Vector2(6, 8))


func test_the_mouse_reaches_the_lines_through_the_window() -> void:
	var screen: WgStudioColumnMenuScreen = await _opened()
	var lines := screen._buttons
	Mouse.move_onto(lines[2])
	assert_str(screen.selected()).is_equal("save")
	assert_vector(_cursor_at(screen)).is_equal(Vector2(6, 8 + 2 * 16))
	Mouse.press_on(lines[3])
	assert_bool(screen.is_closed()).is_true()
