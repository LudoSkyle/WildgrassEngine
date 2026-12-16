extends GdUnitTestSuite

# Studio's credits (feature 11): the engine's credits drawn as the reference
# draws them; a palette and two bitmap fonts whose letters' advances and ink
# the test knows.

const World := preload("res://tests/support/walking_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

var _world: World
var _look: WgStudioLookConfig


func before_test() -> void:
	_world = World.new(self)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 0, Color(0, id / 32.0, 0))
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _world.sandbox.root + "skins/",
			"fonts":
			{
				"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
				"20": {"file": "PowerGreenSmall.ttf", "size": 11, "line": 13}
			}
		}
	)
	_world.screens.set_scene(
		&"credits", "res://addons/wildgrass/studio/look/studio_credits_screen.tscn"
	)
	_look = _world.config.get_config(&"look") as WgStudioLookConfig
	# Font 0's letters 6 wide, inked 5; font 20's 4 wide, inked 3.
	for font: Array in [["0", 13, 6], ["20", 11, 4]]:
		var path := _look.fonts_folder.path_join(str(_look.fonts[font[0]]["file"]))
		_look.built["font %s %d" % [path, font[1]]] = _bitmap_font(font[1], font[2])


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _bitmap_font(size: int, advance: int) -> FontFile:
	var font := FontFile.new()
	font.fixed_size = size
	var cell := Vector2i(size, 0)
	font.set_cache_ascent(0, size, size - 3.0)
	font.set_cache_descent(0, size, 3.0)
	font.set_texture_image(0, cell, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else [advance, 0, advance - 1]
		font.set_glyph_advance(0, size, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, cell, code, Vector2(glyph[1] - 1, 3 - size))
		font.set_glyph_size(0, cell, code, Vector2(glyph[2] + 2, size - 1))
		font.set_glyph_uv_rect(0, cell, code, Rect2(0, 0, glyph[2] + 2, size - 1))
		font.set_glyph_texture_idx(0, cell, code, 0)
	return font


## The credits with `given` as their config's fields.
func _open(given: Dictionary) -> WgStudioCreditsScreen:
	var settings := _world.config.get_config(&"credits") as WgCreditsConfig
	for field: String in given:
		if field == "leaders":
			settings.leaders.assign(given[field])
		else:
			settings.set(field, given[field])
	var screen := _world.screens.open(&"credits") as WgStudioCreditsScreen
	screen.set_process(false)
	return screen


## `holder`'s texts, not their shadows.
func _labels(holder: Node) -> Array[Label]:
	var found: Array[Label] = []
	for child: Node in holder.get_children():
		if child is Label:
			found.append(child as Label)
	return found


func _fill(label: Label) -> Color:
	return label.get_theme_color(&"font_color")


func _palette(id: int, row: int) -> Color:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, row)


func _shadowed(label: Label) -> bool:
	return label.get_child_count() > 0


func test_a_line_is_font_0_in_colour_10_shadowed_centred_by_its_ink_on_the_middle() -> void:
	var screen := _open({"text": "Ann\nBobby", "line_height": 16})
	var lines := _labels(screen.get_node(screen.scroll))
	(
		assert_array(lines.map(func(label: Label) -> String: return label.text))
		. is_equal(["Ann", "Bobby"])
	)
	# "Ann" inks 6 + 6 + 5 = 17: 9 left of 160, rounded down; "Bobby" 29: 15.
	assert_array([lines[0].position.x, lines[1].position.x]).is_equal([151.0, 145.0])
	# The first line's box at the screen's foot, in font 0 (size 13, ascent
	# 10); the next a line below.
	assert_float(lines[0].position.y).is_equal(Frame.text_top(240, 16, 13, 10))
	assert_float(lines[1].position.y - lines[0].position.y).is_equal(16.0)
	assert_array([_fill(lines[0]), _shadowed(lines[0])]).is_equal([_palette(10, 1), true])
	assert_object(lines[0].get_theme_font(&"font")).is_same(Look.font(_look, "0"))
	screen.close()


func test_a_title_is_font_20_outlined_in_its_colour_unshadowed_11_12_13_by_its_hashes() -> void:
	var screen := _open({"text": "# One\n## Two\n### Six\nAnn", "line_height": 16})
	var lines := _labels(screen.get_node(screen.scroll))
	for at in 3:
		var title := lines[at]
		var color := 11 + at
		(
			assert_array(
				[
					_fill(title),
					title.get_theme_color(&"font_outline_color"),
					title.get_theme_constant(&"outline_size"),
					_shadowed(title),
					title.get_theme_color(&"font_shadow_color").a
				]
			)
			. is_equal([_palette(color, 1), _palette(color, 0), 2, false, 0.0])
		)
		assert_object(title.get_theme_font(&"font")).is_same(Look.font(_look, "20"))
		# Three letters of 4, inked 4 + 4 + 3 = 11: 6 left of 160.
		assert_float(title.position.x).is_equal(154.0)
	assert_int(lines[3].get_theme_constant(&"outline_size")).is_equal(0)
	# A colour past the palette: the look's shadow colour.
	assert_object(screen.outline_color(32)).is_equal(_look.shadow_color)
	screen.close()


func test_two_columns_end_10_left_of_the_middle_and_start_10_right_of_it() -> void:
	var screen := _open({"text": "Left || Right"})
	var parts := _labels(screen.get_node(screen.scroll))
	# "Left" inks 6 × 3 + 5 = 23: it starts 23 before 150.
	assert_array([parts[0].text, parts[0].position.x]).is_equal(["Left", 127.0])
	assert_array([parts[1].text, parts[1].position.x]).is_equal(["Right", 170.0])
	assert_float(parts[0].position.y).is_equal(parts[1].position.y)
	# A text ending at a place ends there by its own font's ink: "Left" in
	# font 20 inks 4 × 3 + 3 = 15.
	var title := screen.studio_text(
		WgCreditsScreen.Kind.TITLE_1, "Left", 150.0, 0.0, HORIZONTAL_ALIGNMENT_RIGHT
	)
	assert_float(title.position.x).is_equal(135.0)
	title.free()
	screen.close()


func test_the_chief_s_and_leaders_titles_are_outlined_their_names_lines_about_the_middle() -> void:
	var screen := _open(
		{
			"chief_title": "Boss",
			"chief_name": "Dee",
			"leaders": [{"title": "Art", "name": "Eve"}, {"title": "Map", "name": "Fay"}],
			"leader_spacing": 20,
			"line_height": 16
		}
	)
	var chief := _labels(screen.groups[0])
	(
		assert_array(chief.map(func(label: Label) -> String: return label.text))
		. is_equal(["Boss", "Dee"])
	)
	(
		assert_array([_fill(chief[0]), _shadowed(chief[0]), _fill(chief[1]), _shadowed(chief[1])])
		. is_equal([_palette(11, 1), false, _palette(10, 1), true])
	)
	# "Boss" inks 15 in font 20: 8 left of 160; "Dee" 17 in font 0: 9.
	assert_array([chief[0].position.x, chief[1].position.x]).is_equal([152.0, 151.0])
	# A title's box a line above the middle (font 20: size 11, ascent 8),
	# its name's on it (font 0: size 13, ascent 10).
	assert_array([chief[0].position.y, chief[1].position.y]).is_equal(
		[Frame.text_top(104, 16, 11, 8), Frame.text_top(120, 16, 13, 10)]
	)
	var leaders := _labels(screen.groups[1])
	(
		assert_array(leaders.map(func(label: Label) -> String: return label.text))
		. is_equal(["Art", "Eve", "Map", "Fay"])
	)
	assert_int(leaders[0].get_theme_constant(&"outline_size")).is_equal(2)
	# The first the spacing above the middle, the second below it.
	(
		assert_array(leaders.map(func(label: Label) -> float: return label.position.y))
		. is_equal(
			[
				Frame.text_top(84, 16, 11, 8),
				Frame.text_top(100, 16, 13, 10),
				Frame.text_top(124, 16, 11, 8),
				Frame.text_top(140, 16, 13, 10)
			]
		)
	)
	screen.close()


func test_the_text_scrolls_and_the_names_show_at_the_engine_s_times() -> void:
	var screen := _open({"chief_title": "Boss", "chief_name": "Dee", "text": "Ann\nBob"})
	var moving := screen.get_node(screen.scroll) as Control
	var later := screen.scroll_start() + screen.scroll_seconds() / 2.0
	screen.draw_at(later)
	assert_float(moving.position.y).is_equal(
		float(-screen.scrolled_at(later - screen.scroll_start()))
	)
	assert_float(moving.position.y).is_less(0.0)
	screen.draw_at(screen.names_start() + screen.name_before)
	assert_bool(screen.groups[0].visible).is_true()
	screen.close()


func test_the_splash_turns_about_its_middle_rounded_down_as_the_reference_s_origin() -> void:
	var path := _world.sandbox.root + "splash.png"
	Image.create(41, 21, false, Image.FORMAT_RGBA8).save_png(path)
	var screen := _open({"splash": path, "text": "Thanks"})
	screen.draw_at(screen.start_wait + 0.1)
	var image := screen.get_node(screen.splash) as TextureRect
	assert_array([image.position, image.pivot_offset]).is_equal(
		[Vector2(140, 110), Vector2(20, 10)]
	)
	screen.close()
