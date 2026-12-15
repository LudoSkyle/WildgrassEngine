extends GdUnitTestSuite

# Studio's shortcuts screen (feature 27): the engine's shortcuts drawn as
# the reference draws them; pictures made by the test, their sizes
# Studio's, and a bitmap font whose letters' advances and ink the test
# knows.

const World := preload("res://tests/support/walking_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

var _world: World
var _folder := ""
var _used: Array[StringName] = []
var _icon := ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_used = []
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["shop/button_list", 178, 36],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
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
	_world.screens.set_scene(
		&"shortcuts", "res://addons/wildgrass/studio/look/studio_shortcuts_screen.tscn"
	)
	for id: StringName in [&"potion", &"bicycle"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.pocket = &"items"
		item.usable = true
		item.icon = _icon
		_world.items.register(item)
	_world.items.add_use(
		&"bicycle",
		func(id: StringName) -> bool:
			_used.append(id)
			return true
	)
	# Letters the test measures: each 6 wide, its ink 5 from its start.
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()


func after_test() -> void:
	StudioWords.remove()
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


func _open() -> WgStudioShortcutsScreen:
	return _world.screens.open(&"shortcuts") as WgStudioShortcutsScreen


func _row(screen: Control, key: String) -> TextureRect:
	return screen.get_node("Rows/" + key) as TextureRect


## A text's top as the reference places it in a box `height` high at `y`:
## font 0's size 13 and ascent 10.
func _top(y: float, height: int) -> float:
	return y - 2 + floori((height - 13) / 2.0) + 13 - 10


func _look_color(id: int) -> Color:
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	return palette.get_pixel(id, 1)


func test_a_row_per_key_up_the_highest_centred_each_with_its_key_s_picture() -> void:
	var screen := _open()
	var keys := [
		["Up", 60, Frame.KEY_UP], ["Left", 98, Frame.KEY_LEFT], ["Down", 136, Frame.KEY_DOWN]
	]
	keys.append(["Right", 174, Frame.KEY_RIGHT])
	for shown: Array in keys:
		var row := _row(screen, shown[0])
		assert_vector(row.position).override_failure_message(shown[0]).is_equal(
			Vector2(71, shown[1])
		)
		var key := row.get_node("Key") as TextureRect
		assert_vector(key.position).is_equal(Vector2(168, 9))
		var cell: int = shown[2]
		assert_that((key.texture as AtlasTexture).region).is_equal(
			Rect2(16 * (cell % 10), 16 * (cell / 10), 16, 16)
		)
	# The quit key alone.
	var buttons := []
	for at in 4:
		buttons.append((screen.get_node("Keys/Key%d" % at) as Control).visible)
	assert_array(buttons).is_equal([false, false, false, true])
	assert_str((screen.get_node("Keys/Key3/Word") as Label).text).is_equal(": quit")


func test_a_key_s_item_its_icon_its_name_centred_in_colour_10_its_count_after_an_x() -> void:
	_world.bag.add(&"potion", 3)
	_world.bag.register(&"potion", &"left")
	# Registered, none held: its count 0.
	_world.bag.register(&"bicycle", &"down")
	var screen := _open()
	var row := _row(screen, "Left")
	var icon := row.get_node("Icon") as TextureRect
	assert_array([icon.texture, icon.position]).is_equal([_icon, Vector2(3, 2)])
	var written := row.get_node("Name") as Label
	assert_str(written.text).is_equal("Potion")
	# "Potion" inks 5 × 6 + 5 = 35: centred in the box from 37, 92 wide.
	assert_vector(written.position).is_equal(Vector2(37 + 28, _top(8, 18)))
	assert_that(written.get_theme_color(&"font_color")).is_equal(_look_color(10))
	var count := row.get_node("Count") as Label
	assert_str(count.text).is_equal("ｘ" + Frame.figures(3))
	assert_array([count.position.x, count.size.x, count.horizontal_alignment]).is_equal(
		[130.0, 38.0, HORIZONTAL_ALIGNMENT_RIGHT]
	)
	assert_float(count.position.y).is_equal(_top(8, 16))
	assert_that(count.get_theme_color(&"font_color")).is_equal(_look_color(0))
	var bicycle := _row(screen, "Down")
	assert_str((bicycle.get_node("Count") as Label).text).is_equal("ｘ" + Frame.figures(0))
	# A key without an item: Studio's item 0, no icon, no count.
	var empty := _row(screen, "Up")
	assert_str((empty.get_node("Name") as Label).text).is_equal("None")
	assert_object((empty.get_node("Icon") as TextureRect).texture).is_null()
	assert_str((empty.get_node("Count") as Label).text).is_empty()
	# The bag changing, the count follows.
	_world.bag.add(&"potion", 1)
	assert_str(count.text).is_equal("ｘ" + Frame.figures(4))


func _click(pressed: bool, at: Vector2, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = at
	return click


func test_a_click_on_a_row_uses_its_item_and_on_the_quit_key_closes() -> void:
	_world.bag.add(&"bicycle")
	_world.bag.register(&"bicycle", &"right")
	var screen := _open()
	_world.screens.advance(1.0)
	var row := _row(screen, "Right")
	assert_int(row.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	row.gui_input.emit(_click(true, Vector2(10, 10), MOUSE_BUTTON_RIGHT))
	assert_array(_used).is_empty()
	row.gui_input.emit(_click(true, Vector2(10, 10)))
	await get_tree().process_frame
	_world.screens.advance(1.0)
	assert_array(_used).is_equal([&"bicycle"])
	assert_bool(screen.is_closed()).is_true()
	screen = _open()
	_world.screens.advance(1.0)
	var quit := screen.get_node("Keys/Key3") as Control
	quit.gui_input.emit(_click(true, Vector2(10, 5)))
	# Past any crossfade a close would start.
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_false()
	quit.gui_input.emit(_click(false, Vector2(10, 5)))
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var look := _look()
	look.fonts = {
		"0": look.fonts["0"],
		"20": {"file": "Small.ttf", "size": 11, "line": 13},
	}
	# Font 0 not read yet either.
	look.built.erase("font %s 13" % look.fonts_folder.path_join(str(look.fonts["0"]["file"])))
	WgStudioShortcutsScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	_world.bag.add(&"potion")
	_world.bag.register(&"potion", &"up")
	_open()
	assert_dict(look.built).is_equal(built)
