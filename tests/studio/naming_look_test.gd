extends GdUnitTestSuite

# Studio's naming screen (feature 27): the engine's naming screen drawn as
# the reference draws it; a skin made by the test, a bitmap font whose
# letters' advances and ink the test knows.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _words := Translation.new()
var _locale := ""


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(40, 40, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/message.png"
	)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"skins_folder": _world.sandbox.root + "skins/"})
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var font_path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % font_path] = _bitmap_font()
	_world.screens.set_scene(
		&"naming", "res://addons/wildgrass/studio/look/studio_naming_screen.tscn"
	)
	# A language of the test's own: its hint, long.
	_locale = TranslationServer.get_locale()
	_words.locale = "xx"
	_words.add_message(
		"wg.naming.hint", "Use your keyboard to type the name then press ENTER to keep it"
	)
	TranslationServer.add_translation(_words)
	TranslationServer.set_locale("xx")


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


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


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


## A text's top as the reference places it in a box 16 high at `y`: font
## 0's size 13 and ascent 10.
func _top(y: float) -> float:
	return y - 2 + 1 + 13 - 10


func test_two_windows_in_the_message_skin_the_map_blurred_behind() -> void:
	var screen := _world.screens.open(&"naming", {"name": "Ed", "max": 4}) as WgNamingScreen
	var blur := (_node(screen, "Behind") as ColorRect).material as ShaderMaterial
	assert_str(blur.shader.resource_path).ends_with("studio_blur.gdshader")
	assert_array([_node(screen, "Window").get_rect(), _node(screen, "Hint").get_rect()]).is_equal(
		[Rect2(2, 2, 316, 64), Rect2(2, 190, 316, 48)]
	)
	var skin := _node(screen, "Window").get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_vector(skin.texture.get_size()).is_equal(Vector2(40, 40))
	assert_int(int(skin.content_margin_left)).is_equal(16)


func test_the_sheet_the_phrase_and_each_letter_where_the_reference_writes_them() -> void:
	var sheet := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	var screen := (
		_world.screens.open(&"naming", {"name": "Ed", "max": 4, "character": sheet})
		as WgNamingScreen
	)
	# The contents 16 right and 8 down in the window: the sheet's cell, its
	# foot at (16, 40) of them.
	var shown := _node(screen, "Window/Character") as TextureRect
	assert_array([shown.visible, shown.position, shown.size]).is_equal(
		[true, Vector2(24, 32), Vector2(16, 16)]
	)
	var said := _node(screen, "Window/Phrase") as Label
	assert_vector(said.position).is_equal(Vector2(56, _top(16)))
	assert_str((said.get_child(0) as Label).text).is_equal(said.text)
	assert_vector(_node(screen, "Window/Slots").position).is_equal(Vector2(56, 32))
	# A slot every 8; each letter (5 of ink) centred in it, a pixel in.
	var places := _node(screen, "Window/Slots").get_children().map(
		func(slot: Label) -> Array: return [slot.text, slot.position]
	)
	assert_array(places).is_equal(
		[
			["E", Vector2(1, _top(0))],
			["d", Vector2(9, _top(0))],
			["_", Vector2(17, _top(0))],
			["_", Vector2(25, _top(0))]
		]
	)
	# The letter's color 0, its shadow following its text.
	var slot := _node(screen, "Window/Slots/Slot0") as Label
	assert_float(slot.get_theme_color(&"font_color").r).is_equal(0.0)
	(screen as WgNamingScreen).add_char("!")
	assert_str((slot.get_child(0) as Label).text).is_equal("E")
	var third := _node(screen, "Window/Slots/Slot2") as Label
	assert_str((third.get_child(0) as Label).text).is_equal("!")


func test_the_hint_breaks_in_284_as_studio_breaks_a_long_text() -> void:
	var screen := _world.screens.open(&"naming", {"name": "Ed"}) as WgNamingScreen
	var hint := _node(screen, "Hint/Text") as Label
	assert_vector(hint.position).is_equal(Vector2(16, _top(8)))
	assert_str(hint.text).is_equal(
		"Use your keyboard to type the name then press\nENTER to keep it"
	)
	assert_str((hint.get_child(0) as Label).text).is_equal(hint.text)
	# A line every 16: the font's 13 and a gap of 3.
	assert_int(hint.get_theme_constant(&"line_spacing")).is_equal(3)
