extends GdUnitTestSuite

# Studio's options screen (feature 27): the engine's options screen drawn as
# the reference draws it; pictures made by the test, their sizes Studio's,
# and a bitmap font whose letters' advances and ink the test knows.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

var _world: World
var _folder := ""
var _words := Translation.new()


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["options/description", 159, 157],
		["options/option", 135, 38],
		["options/arrow", 16, 14],
		["options/frame", 320, 28],
	]:
		var path := _folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.sandbox.write_json(
		"config/dialogue.json",
		{"frames": [{"style": "", "name": "Plain"}, {"style": "gold", "name": "Gold"}]}
	)
	_world.sandbox.write_json(
		"config/language.json", {"choosable": ["en", "fr"], "names": ["English", "French"]}
	)
	_world.sandbox.write_json(
		"config/options.json", {"order": ["message_speed", "message_frame", "volume", "language"]}
	)
	_world.options.add_engine_options(_world.dialogue, _world.texts)
	_world.screens.set_scene(
		&"options", "res://addons/wildgrass/studio/look/studio_options_screen.tscn"
	)
	_words.locale = "en"
	_words.add_message("wg.options.key_quit", ": quit")
	_words.add_message("test.options.long", "aa aa aa aa aa aa aa aa aa aa aa aa aa")
	TranslationServer.add_translation(_words)
	# Letters the test measures: each 6 wide, its ink 5 from its start; a
	# space 3.
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(bus, 0.0)
	AudioServer.set_bus_mute(bus, false)
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else [6, 0, 5]
		font.set_glyph_advance(0, 13, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, size, code, Vector2(glyph[1] - 1, -10))
		font.set_glyph_size(0, size, code, Vector2(glyph[2] + 2, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, glyph[2] + 2, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


func _open() -> WgStudioOptionsScreen:
	return _world.screens.open(&"options") as WgStudioOptionsScreen


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)
	return event


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


## A text's top as the reference places it in a box `height` high at `y`:
## font 0's size 13 and ascent 10.
func _top(y: float, height := 16) -> float:
	return y - 2 + floori((height - 13) / 2.0) + 13 - 10


func _color(screen: Node, path: String) -> Color:
	return (screen.get_node(path) as Label).get_theme_color(&"font_color")


func test_the_pictures_stand_where_the_reference_puts_them() -> void:
	var screen := _open()
	assert_vector(_node(screen, "Background").position).is_equal(Vector2(-16, -16))
	assert_int(_node(screen, "Background").get_index()).is_equal(0)
	assert_vector(_node(screen, "Description").position).is_equal(Vector2(0, 45))
	assert_vector(_node(screen, "Description").size).is_equal(Vector2(159, 157))
	assert_vector(_node(screen, "Header").position).is_equal(Vector2.ZERO)
	assert_vector(_node(screen, "Header").size).is_equal(Vector2(320, 28))
	var window := _node(screen, "Buttons")
	assert_vector(window.position).is_equal(Vector2(160, 45))
	assert_vector(window.size).is_equal(Vector2(156, 156))
	assert_bool(window.clip_contents).is_true()
	for at in 4:
		var made := screen.button(at)
		assert_vector(made.position).is_equal(Vector2(19, 40 * at))
		assert_vector(made.size).is_equal(Vector2(135, 38))
	assert_object(screen.button(4)).is_null()
	# The quit key alone, and the buttons over all else.
	(
		assert_array(
			[0, 1, 2, 3].map(func(at: int) -> bool: return _node(screen, "Keys/Key%d" % at).visible)
		)
		. is_equal([false, false, false, true])
	)
	assert_str((screen.get_node("Keys/Key3/Word") as Label).text).is_equal(": quit")
	assert_int(window.get_index()).is_equal(screen.get_child_count() - 1)


func test_a_button_shows_its_option_s_name_and_its_value_centred_by_its_ink() -> void:
	var screen := _open()
	var name_label := _node(screen, "Buttons/List/Button0/Name") as Label
	assert_str(name_label.text).is_equal("Text speed")
	assert_vector(name_label.position).is_equal(Vector2(8, _top(3)))
	assert_that(_color(screen, "Buttons/List/Button0/Name")).is_equal(_look_color(10))
	var value := _node(screen, "Buttons/List/Button0/Value") as Label
	assert_str(value.text).is_equal("Normal")
	# "Normal" inks 6 × 5 + 5 = 35: (96 − 35) / 2, rounded down, past 14.
	assert_vector(value.position).is_equal(Vector2(14 + 30, _top(19)))
	assert_that(_color(screen, "Buttons/List/Button0/Value")).is_equal(_look_color(0))
	# "100%" inks 23: 36 in.
	assert_str((_node(screen, "Buttons/List/Button2/Value") as Label).text).is_equal("100%")
	assert_float(_node(screen, "Buttons/List/Button2/Value").position.x).is_equal(50.0)


func _look_color(id: int) -> Color:
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	return palette.get_pixel(id, 1)


func test_the_description_shows_the_option_s_name_and_its_words_broken_as_the_reference() -> void:
	_world.options.option(&"message_speed")["description"] = "test.options.long"
	var screen := _open()
	var title := _node(screen, "Description/Title") as Label
	assert_str(title.text).is_equal("Text speed")
	assert_vector(title.position).is_equal(Vector2(3, _top(19, 13)))
	assert_that(_color(screen, "Description/Title")).is_equal(_look_color(25))
	var text := _node(screen, "Description/Text") as Label
	# "aa" counts 12 whole and a space 5: nine words fit in 151.
	assert_str(text.text).is_equal("aa aa aa aa aa aa aa aa aa\naa aa aa aa")
	assert_vector(text.position).is_equal(Vector2(3, _top(37)))
	assert_that(_color(screen, "Description/Text")).is_equal(_look_color(0))
	_press("ui_down")
	assert_str(title.text).is_equal("Message frame")
	assert_str(text.text).is_equal(
		Text.wrapped(_look(), _world.texts.label("wg.options.message_frame_help"), 151)
	)


func test_the_arrow_stands_before_the_chosen_button_and_steps_right_every_other_half_second(
) -> void:
	var screen := _open()
	screen.set_process(false)
	var arrow := _node(screen, "Buttons/List/Arrow")
	assert_vector(arrow.position).is_equal(Vector2(0, 12))
	assert_vector(arrow.size).is_equal(Vector2(16, 14))
	_press("ui_down")
	assert_float(arrow.position.y).is_equal(52.0)
	screen._process(0.49)
	assert_float(arrow.position.x).is_equal(0.0)
	screen._process(0.02)
	assert_float(arrow.position.x).is_equal(1.0)
	screen._process(0.48)
	assert_float(arrow.position.x).is_equal(1.0)
	screen._process(0.02)
	assert_float(arrow.position.x).is_equal(0.0)
	assert_int(arrow.get_index()).is_equal(arrow.get_parent().get_child_count() - 1)


func test_past_four_options_the_list_scrolls_with_the_cursor_as_the_reference() -> void:
	for id: StringName in [&"one", &"two"]:
		_world.options.add_option(id, {"name": str(id), "values": [false, true], "default": false})
	_world.options.config().order.append_array(["one", "two"])
	var screen := _open()
	var list := _node(screen, "Buttons/List")
	assert_object(screen.button(5)).is_not_null()
	var scrolls := []
	for at in 6:
		scrolls.append(list.position.y)
		_press("ui_down")
	# Two rows in, the cursor stays second; the last four stop it.
	assert_array(scrolls).is_equal([0.0, 0.0, -40.0, -80.0, -80.0, -80.0])
	for at in 6:
		_press("ui_up")
	assert_float(list.position.y).is_equal(0.0)


func test_four_options_or_fewer_never_scroll() -> void:
	var screen := _open()
	for at in 4:
		_press("ui_down")
	assert_int(screen.cursor).is_equal(3)
	assert_float(_node(screen, "Buttons/List").position.y).is_equal(0.0)
	screen.close()
	_world.options.config().order.erase("language")
	screen = _open()
	for at in 3:
		_press("ui_down")
	assert_int(screen.cursor).is_equal(2)
	assert_float(_node(screen, "Buttons/List").position.y).is_equal(0.0)


func test_a_value_changed_writes_its_button_again_and_keeps_every_node() -> void:
	var screen := _open()
	var buttons := _node(screen, "Buttons/List").get_children()
	_press("ui_right")
	var value := _node(screen, "Buttons/List/Button0/Value") as Label
	assert_str(value.text).is_equal("Fast")
	# "Fast" inks 23: 36 in.
	assert_float(value.position.x).is_equal(50.0)
	for copy: Node in value.get_children():
		assert_str((copy as Label).text).is_equal("Fast")
	assert_array(_node(screen, "Buttons/List").get_children()).is_equal(buttons)


func test_a_language_changed_writes_the_buttons_again_in_it() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.options.text_speed", "Vitesse")
	TranslationServer.add_translation(french)
	var screen := _open()
	var buttons := _node(screen, "Buttons/List").get_children()
	_world.texts.language = "fr"
	assert_str((_node(screen, "Buttons/List/Button0/Name") as Label).text).is_equal("Vitesse")
	assert_str((_node(screen, "Description/Title") as Label).text).is_equal("Vitesse")
	assert_array(_node(screen, "Buttons/List").get_children()).is_equal(buttons)
	TranslationServer.remove_translation(french)


func test_cancel_closes_without_a_sound_and_confirm_on_the_frame_says_its_name() -> void:
	var screen := _open()
	_press("ui_down")
	_press("ui_right")
	_press("ui_accept")
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str(box.shown_text()).is_equal("Gold")
	_world.dialogue.close()
	assert_bool(_press("ui_cancel").has_meta(&"quiet")).is_true()
	assert_bool(screen.is_closed()).is_true()


# Feature 45: a button takes the pointer, the cursor on it; a click
# confirms there, the frame saying its sample.
func test_the_mouse_moves_the_cursor_on_a_button_a_click_confirms_there() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	Mouse.move_onto(screen.button(2))
	assert_int(screen.cursor).is_equal(2)
	Mouse.press_on(screen.button(1))
	assert_int(screen.cursor).is_equal(1)
	assert_bool(_world.dialogue.is_busy()).is_true()
	_world.dialogue.close()


# Past four options, the pointer moves the cursor only where the list
# stays; resting at the list's bottom edge steps it, to the last.
func test_past_four_the_pointer_moves_where_the_list_stays_its_edge_steps_it() -> void:
	for id: StringName in [&"one", &"two"]:
		_world.options.add_option(id, {"name": str(id), "values": [false, true], "default": false})
	_world.options.config().order.append_array(["one", "two"])
	var screen := _open()
	_world.screens.advance(1.0)
	Mouse.move_onto(screen.button(2))
	assert_int(screen.cursor).is_equal(0)
	Mouse.move_onto(screen.button(1))
	assert_int(screen.cursor).is_equal(1)
	var window := _node(screen, "Buttons")
	Mouse.move_onto(window, Vector2(20, window.size.y - 1))
	var edges := screen.get_node("PointerEdges") as Edges
	edges.advance(Edges.STEP_SECONDS)
	assert_array([screen.cursor, _node(screen, "Buttons/List").position.y]).is_equal([2, -40.0])
	for step in 6:
		edges.advance(Edges.STEP_SECONDS)
	assert_int(screen.cursor).is_equal(5)


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var look := _look()
	look.fonts = {
		"0": look.fonts["0"],
		"20": {"file": "Small.ttf", "size": 11, "line": 13},
	}
	WgStudioOptionsScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	var screen := _open()
	for action: String in ["ui_down", "ui_right", "ui_down", "ui_left", "ui_up"]:
		_press(action)
	assert_dict(look.built).is_equal(built)
	screen.close()


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_quit_s_key_button_leaves_the_options() -> void:
	var screen := _open()
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
