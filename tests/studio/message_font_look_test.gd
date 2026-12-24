extends GdUnitTestSuite

# Studio's fonts in the message box (feature 27, steps 20 and 21): a font
# of the look for a message, its file at the text's size; big text drawn
# where the reference draws it.

const World := preload("res://tests/support/walking_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")

var _world: World
var _skins := ""


func before_test() -> void:
	_world = World.new(self)
	_skins = _world.sandbox.root + "graphics/windowskins/"
	DirAccess.make_dir_recursive_absolute(_skins)
	Image.create(40, 40, false, Image.FORMAT_RGBA8).save_png(_skins + "message.png")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	var look := WgStudioLookConfig.new()
	look.skins_folder = _skins
	look.fonts_folder = _world.sandbox.root + "Fonts/"
	look.frames = [{"skin": "message", "name": "X/Y"}]
	return look


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## A font as Studio's would be at `size`, `ascent` and `descent` high,
## twice that at twice the size, planted in the look as read from `file`.
func _plant_font(
	look: WgStudioLookConfig, file: String, size: int, ascent: float, descent: float
) -> FontFile:
	var font := FontFile.new()
	font.fixed_size = size
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.set_cache_ascent(0, size, ascent)
	font.set_cache_descent(0, size, descent)
	look.built["font %s %d" % [look.fonts_folder.path_join(file), size]] = font
	return font


# The reference's message window writes in a font's file at its text's size
# (step 21): font 7's file at font 0's 13, its lines 16 apart as font 0's.
func test_each_font_is_a_text_variation_its_file_at_font_0_s_size_its_lines_as_font_0_s() -> void:
	var look := _look()
	look.fonts = {
		"0": {"file": "A.ttf", "size": 13, "line": 16},
		"7": {"file": "B.ttf", "size": 26, "line": 32},
		"9": {"file": "None.ttf", "size": 13, "line": 16},
	}
	_plant_font(look, "A.ttf", 13, 10.0, 0.0)
	var seven := _plant_font(look, "B.ttf", 13, 12.0, 3.0)
	var theme := Look.message_theme(look)
	assert_str(theme.get_type_variation_base(&"MessageText_7")).is_equal("RichTextLabel")
	for kind: StringName in [&"normal_font", &"bold_font"]:
		assert_object(theme.get_font(kind, &"MessageText_7")).is_same(seven)
	# Italics: the same letters, leaning right as they go up.
	for kind: StringName in [&"italics_font", &"bold_italics_font"]:
		for type: StringName in [&"MessageText_7", &"RichTextLabel"]:
			var leaning := theme.get_font(kind, type) as FontVariation
			assert_float(leaning.variation_transform.x.y).is_equal(0.25)
		var base := theme.get_font(kind, &"MessageText_7") as FontVariation
		assert_object(base.base_font).is_same(seven)
	# 15 high: 1 between its lines, 16 apart; font 0's, 10 high, 6, the
	# message's own too (step 24); a Label's lines kept 16 - 13 apart.
	assert_int(theme.get_constant(&"line_separation", &"MessageText_7")).is_equal(1)
	assert_int(theme.get_constant(&"line_separation", &"MessageText_0")).is_equal(6)
	assert_int(theme.get_constant(&"line_separation", &"RichTextLabel")).is_equal(6)
	assert_int(theme.get_constant(&"line_spacing", &"Label")).is_equal(3)
	# No file: no variation, the text's own font.
	assert_bool(theme.is_type_variation(&"MessageText_9", &"RichTextLabel")).is_false()


# A screen's long text (step 4) a line height a line too: its font 10
# high, 6 between its lines, as a message's.
func test_a_screen_s_long_text_is_a_line_height_a_line_whatever_its_font_s_height() -> void:
	var look := _look()
	look.fonts = {"0": {"file": "A.ttf", "size": 13, "line": 16}}
	_plant_font(look, "A.ttf", 13, 10.0, 0.0)
	var parent := Control.new()
	var made := Frame.new(look, _world.texts).label(
		parent, Vector2.ZERO, 100, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true
	)
	assert_int(made.get_theme_constant(&"line_spacing")).is_equal(6)
	parent.free()


# A message in another font (step 21): its lines placed for its ascent, its
# shadow in it too; the next message in the text's own.
func test_a_message_in_another_font_stands_for_its_ascent_its_shadow_written_in_it() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	(
		_world
		. sandbox
		. write_json(
			"config/look.json",
			{
				"skins_folder": _skins,
				"fonts_folder": _world.sandbox.root + "Fonts/",
				"fonts":
				{
					"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
					"5": {"file": "Unown.ttf", "size": 26, "line": 26},
				},
				"frames": [{"skin": "message", "name": "X/Y"}]
			}
		)
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	_plant_font(look, "PokemonDS.ttf", 13, 10.0, 3.0)
	_plant_font(look, "Unown.ttf", 13, 12.0, 1.0)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	var both := func() -> void:
		await _world.dialogue.say("In Unown.", {"font": "5", "align": "center"})
		await _world.dialogue.say("Back.")
	both.call()
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var margins := box.get_node("Frame/Margin") as MarginContainer
	var shadow := box.get_node("Frame/Margin/Text/Shadow10") as RichTextLabel
	# An ascent of 12: as high as Godot's line.
	assert_int(margins.get_theme_constant(&"margin_top")).is_equal(0)
	assert_str(shadow.theme_type_variation).is_equal("MessageText_5")
	assert_int(shadow.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	_press("ui_accept")
	box.advance(10.0)
	await get_tree().process_frame
	assert_int(margins.get_theme_constant(&"margin_top")).is_equal(2)
	assert_str(shadow.theme_type_variation).is_empty()
	assert_int(shadow.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)


## The Studio box shown `message` with fonts 0, 1 and 5 planted: 0 and 1
## PokemonDS (ascent 10 at 13, 20 at 26), 5 Unown (12 at 13, 24 at 26); no
## font 1 without `big`.
func _big_box(big := true) -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	var fonts := {
		"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
		"5": {"file": "Unown.ttf", "size": 13, "line": 26},
	}
	if big:
		fonts["1"] = {"file": "PokemonDS.ttf", "size": 26, "line": 32}
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"fonts": fonts,
			"frames": [{"skin": "message", "name": "X/Y"}]
		}
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	_plant_font(look, "PokemonDS.ttf", 13, 10.0, 0.0)
	_plant_font(look, "Unown.ttf", 13, 12.0, 0.0)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)


# The reference draws big text (`\^`, step 20) in a line-high box 4 pixels
# down: its baseline 23 below the line's top. Its line brought back to the
# text's height (step 24), Godot's baseline is the text's, 2 + 10: 11 pixels
# lower. In font 5, Godot's line put at its ascent of 12, its baseline 0 + 12,
# 11 higher too (the reference's 23 dropping its ascent of 24 by 1 + 24 - 12).
func test_big_text_is_drawn_where_the_reference_draws_it_a_tag_after_it_in_place() -> void:
	_big_box()
	var both := func() -> void:
		await _world.dialogue.say("[align=center][font_size=26]AAAAH!!![/font_size][speed=2]")
		await _world.dialogue.say("[font_size=26]Big[/font_size]", {"font": "5"})
	both.call()
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	var text := box.get_node("Frame/Margin/Text") as RichTextLabel
	assert_str(text.text.strip_edges()).is_equal(
		(
			"[font top_spacing=-10 bottom_spacing=0][font_size=26][studio_big]AAAAH!!!"
			+ "[/studio_big][/font_size][/font]"
		)
	)
	var tags: Array = box.get(&"_tags")
	assert_int(tags[0]["at"]).is_equal(8)
	var big: RichTextEffect = text.custom_effects[0]
	var shadow := box.get_node("Frame/Margin/Text/Shadow01") as RichTextLabel
	assert_object(shadow.custom_effects[0]).is_same(big)
	var letter := CharFXTransform.new()
	big._process_custom_fx(letter)
	assert_that(letter.offset).is_equal(Vector2(0, 11))
	box.advance(10.0)
	_press("ui_accept")
	box.advance(10.0)
	# Font 5's line at 13 is Unown's: 12 taken off its 24.
	assert_str(text.text.strip_edges()).is_equal(
		(
			"[font top_spacing=-12 bottom_spacing=0][font_size=26][studio_big]Big"
			+ "[/studio_big][/font_size][/font]"
		)
	)
	letter = CharFXTransform.new()
	big._process_custom_fx(letter)
	assert_that(letter.offset).is_equal(Vector2(0, 11))
	assert_array(_world.logged).is_empty()


## The lines of the Studio box's message as drawn, its blank lines below
## left out: each line's top and height.
func _lines(text: RichTextLabel) -> Array[Vector2]:
	var lines: Array[Vector2] = []
	for line in text.text.strip_edges(false, true).count("\n") + 1:
		lines.append(Vector2(text.get_line_offset(line), text.get_line_height(line)))
	return lines


## The lines of `message` said with `options` in the Studio box, then the
## message read to its end.
func _said_lines(message: String, options := {}) -> Array[Vector2]:
	var said := func() -> void: await _world.dialogue.say(message, options)
	said.call()
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	var lines := _lines(box.get_node("Frame/Margin/Text") as RichTextLabel)
	for _page in 4:
		if not _world.dialogue.is_busy():
			break
		_press("ui_accept")
		box.advance(10.0)
		await get_tree().process_frame
	assert_bool(_world.dialogue.is_busy()).is_false()
	return lines


# The reference writes every line of a message a line height below the
# last (16 for Studio's font 0), whatever its font's own height (step 24):
# Godot's line of PokemonDS at 13 is 10 high (ascent 10, descent 0): 6
# between two. Big text's line (`\^`) as high as the text's, its baseline
# the text's: the line after it 16 lower too, in font 0 and in font 5, a
# line big from its middle too.
func test_every_line_of_a_message_is_a_line_height_below_the_last_big_or_not() -> void:
	_big_box()
	# Fonts with letters, the lines measured as drawn: Godot's own.
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	for file: String in ["PokemonDS.ttf", "Unown.ttf"]:
		look.built["font %s %d" % [look.fonts_folder.path_join(file), 13]] = (
			ThemeDB.fallback_font.duplicate()
		)
	var line := Vector2(16, 16)
	assert_array(await _said_lines("A\nB")).is_equal([Vector2(0, 16), Vector2(16, 16)])
	assert_array(await _said_lines("Hey\n[font_size=26]AAAAH[/font_size]\nOH")).is_equal(
		[Vector2(0, 16), line, line * Vector2(2, 1)]
	)
	assert_array(await _said_lines("[font_size=26]AAAAH\nOH[/font_size]\nAh")).is_equal(
		[Vector2(0, 16), line, line * Vector2(2, 1)]
	)
	assert_array(await _said_lines("Ho [font_size=26]Big[/font_size]\nAh", {"font": "5"})).is_equal(
		[Vector2(0, 16), line]
	)
	assert_array(await _said_lines("A\nB", {"font": "5"})).is_equal([Vector2(0, 16), line])
	for style: String in ["b", "i"]:
		var styled := "A\n[font_size=26][{0}]B[/{0}][/font_size]\nC".format([style])
		assert_array(await _said_lines(styled)).is_equal(
			[Vector2(0, 16), line, line * Vector2(2, 1)]
		)
	assert_array(_world.logged).is_empty()


func test_without_studio_s_font_1_no_text_is_big() -> void:
	_big_box(false)
	_world.dialogue.say("[font_size=13]AAAAH!!![/font_size]")
	await get_tree().process_frame
	var text := _world.dialogue.box.get_node("Frame/Margin/Text") as RichTextLabel
	assert_str(text.text.strip_edges()).is_equal("[font_size=13]AAAAH!!![/font_size]")


## The Studio box's text of `message` said with `options`, then the
## message read to its end.
func _said_text(message: String, options := {}) -> String:
	var said := func() -> void: await _world.dialogue.say(message, options)
	said.call()
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	var text := (box.get_node("Frame/Margin/Text") as RichTextLabel).text.strip_edges()
	for _page in 4:
		box.advance(10.0)
		if not _world.dialogue.is_busy():
			break
		_press("ui_accept")
		await get_tree().process_frame
	assert_bool(_world.dialogue.is_busy()).is_false()
	return text


# Each text of a message between two tags as wide as the reference makes it
# (step 26), measured in the message's font: font 5's "1" inked to its 4th
# pixel of 6, its next text a pixel back; a pause stands for a marker too.
# Font 0's letters unknown, only its spaces are a pixel wider.
func test_a_message_s_texts_are_spaced_as_the_reference_s_in_the_message_s_font() -> void:
	_big_box()
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	look.built["font %s %d" % [look.fonts_folder.path_join("Unown.ttf"), 13]] = BitmapFont.make()
	assert_str(await _said_text("a1[color=#ff0000]b[/color]", {"font": "5"})).is_equal(
		"a[font glyph_spacing=-1]1[/font][color=#ff0000]b[/color]"
	)
	assert_str(await _said_text("a [pause=0.5]b", {"font": "5"})).is_equal(
		"a[font glyph_spacing=1] [/font]b"
	)
	assert_str(await _said_text("a1[color=#ff0000]b [/color][b]c[/b]")).is_equal(
		"a1[color=#ff0000]b[font glyph_spacing=1] [/font][/color][b]c[/b]"
	)
	assert_array(_world.logged).is_empty()
