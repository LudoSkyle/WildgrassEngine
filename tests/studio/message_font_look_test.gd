extends GdUnitTestSuite

# Studio's fonts in the message box (feature 27, steps 20 and 21): a font
# of the look for a message, its file at the text's size; big text drawn
# where the reference draws it.

const World := preload("res://tests/support/walking_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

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
	_plant_font(look, "A.ttf", 13, 10.0, 3.0)
	var seven := _plant_font(look, "B.ttf", 13, 12.0, 3.0)
	var theme := Look.message_theme(look)
	assert_str(theme.get_type_variation_base(&"MessageText_7")).is_equal("RichTextLabel")
	for kind: StringName in [&"normal_font", &"bold_font", &"italics_font", &"bold_italics_font"]:
		assert_object(theme.get_font(kind, &"MessageText_7")).is_same(seven)
	# 15 high: 1 between its lines, 16 apart; font 0's own 3.
	assert_int(theme.get_constant(&"line_separation", &"MessageText_7")).is_equal(1)
	assert_int(theme.get_constant(&"line_separation", &"MessageText_0")).is_equal(3)
	# No file: no variation, the text's own font.
	assert_bool(theme.is_type_variation(&"MessageText_9", &"RichTextLabel")).is_false()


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
# down: its baseline 23 below the line's top, Godot's at 2 + 20; a pixel
# lower. In font 5, Godot's line put at its ascent of 12: 21 against 0 + 24,
# a pixel higher.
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
		"[font_size=26][studio_big]AAAAH!!![/studio_big][/font_size]"
	)
	var tags: Array = box.get(&"_tags")
	assert_int(tags[0]["at"]).is_equal(8)
	var big: RichTextEffect = text.custom_effects[0]
	var shadow := box.get_node("Frame/Margin/Text/Shadow01") as RichTextLabel
	assert_object(shadow.custom_effects[0]).is_same(big)
	var letter := CharFXTransform.new()
	big._process_custom_fx(letter)
	assert_that(letter.offset).is_equal(Vector2(0, 1))
	box.advance(10.0)
	_press("ui_accept")
	box.advance(10.0)
	letter = CharFXTransform.new()
	big._process_custom_fx(letter)
	assert_that(letter.offset).is_equal(Vector2(0, -1))
	assert_array(_world.logged).is_empty()


func test_without_studio_s_font_1_no_text_is_big() -> void:
	_big_box(false)
	_world.dialogue.say("[font_size=13]AAAAH!!![/font_size]")
	await get_tree().process_frame
	var text := _world.dialogue.box.get_node("Frame/Margin/Text") as RichTextLabel
	assert_str(text.text.strip_edges()).is_equal("[font_size=13]AAAAH!!![/font_size]")
