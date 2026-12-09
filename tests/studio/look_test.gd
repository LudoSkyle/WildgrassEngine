extends GdUnitTestSuite

# Studio's look (feature 27): windowskins cut by their builders, the theme,
# the configs read, the message box placed as Studio's, the importer.

const World := preload("res://tests/support/walking_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Source := preload("res://addons/wildgrass/studio/look/studio_look_source.gd")
const Arrow := preload("res://addons/wildgrass/studio/look/studio_pause_arrow.gd")
const StudioText := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

var _world: World
var _skins := ""


func before_test() -> void:
	_world = World.new(self)
	_skins = _world.sandbox.root + "graphics/windowskins/"
	DirAccess.make_dir_recursive_absolute(_skins)
	for pair: Array in [
		["message", 40, 40], ["m_1", 44, 22], ["pause2", 20, 24], ["cursor", 16, 16]
	]:
		Image.create(pair[1], pair[2], false, Image.FORMAT_RGBA8).save_png(
			_skins + pair[0] + ".png"
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	var look := WgStudioLookConfig.new()
	look.skins_folder = _skins
	look.fonts_folder = _world.sandbox.root + "Fonts/"
	look.frames = [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
	return look


func test_a_skin_named_m_is_cut_by_the_message_box_builder_any_other_by_the_generic_one() -> void:
	var builders := {"generic": [16, 16, 8, 8, 16, 8], "message_box": [14, 7, 8, 8, 16, 8, 12, 6]}
	assert_array(Look.builder_of("m_12", builders)).is_equal([14, 7, 8, 8, 16, 8, 12, 6])
	assert_array(Look.builder_of("M_3", builders)).is_equal([14, 7, 8, 8, 16, 8, 12, 6])
	# Six numbers: the right and bottom margins are the left and top ones.
	assert_array(Look.builder_of("message", builders)).is_equal([16, 16, 8, 8, 16, 8, 16, 8])


func test_a_skin_keeps_its_corners_tiles_its_edges_and_holds_its_text_in_its_margins() -> void:
	var texture := ImageTexture.create_from_image(Image.create(44, 22, false, Image.FORMAT_RGBA8))
	var box := Look.skin_box(texture, [14, 7, 8, 8, 16, 8, 16, 8])
	(
		assert_array(
			[
				box.texture_margin_left,
				box.texture_margin_top,
				box.texture_margin_right,
				box.texture_margin_bottom
			]
		)
		. is_equal([14.0, 7.0, 22.0, 7.0])
	)
	(
		assert_array(
			[
				box.content_margin_left,
				box.content_margin_top,
				box.content_margin_right,
				box.content_margin_bottom
			]
		)
		. is_equal([16.0, 8.0, 16.0, 8.0])
	)
	assert_array([box.axis_stretch_horizontal, box.axis_stretch_vertical]).is_equal(
		[StyleBoxTexture.AXIS_STRETCH_MODE_TILE, StyleBoxTexture.AXIS_STRETCH_MODE_TILE]
	)


func test_the_theme_has_a_frame_and_a_choices_window_for_each_frame_and_the_name_s_window() -> void:
	var theme := Look.message_theme(_look())
	var plain := theme.get_stylebox(&"panel", &"MessageFrame_message") as StyleBoxTexture
	var gold := theme.get_stylebox(&"panel", &"StudioChoices_m_1") as StyleBoxTexture
	assert_float(plain.texture_margin_left).is_equal(16.0)
	(
		assert_float(
			(
				(theme.get_stylebox(&"panel", &"MessageFrame_m_1") as StyleBoxTexture)
				. texture_margin_left
			)
		)
		. is_equal(14.0)
	)
	# An m_ skin's choices are 10 pixels wider.
	assert_float(gold.content_margin_right).is_equal(26.0)
	(
		assert_float(
			(
				(theme.get_stylebox(&"panel", &"StudioChoices_message") as StyleBoxTexture)
				. content_margin_right
			)
		)
		. is_equal(16.0)
	)
	assert_bool(theme.has_stylebox(&"panel", &"StudioName")).is_true()
	# A speaker's window in a frame's skin: its builder, not the choices' width.
	var speaker := theme.get_stylebox(&"panel", &"MessageSpeaker_m_1") as StyleBoxTexture
	assert_array([speaker.texture_margin_left, speaker.content_margin_right]).is_equal([14.0, 16.0])
	(
		assert_array(
			[
				theme.default_font_size,
				theme.get_color(&"default_color", &"RichTextLabel"),
				theme.get_color(&"font_shadow_color", &"RichTextLabel")
			]
		)
		. is_equal([13, Color("101821"), Color("d0d0c8")])
	)
	(
		assert_array(
			[
				theme.get_constant(&"shadow_offset_x", &"RichTextLabel"),
				theme.get_constant(&"shadow_offset_y", &"RichTextLabel"),
				theme.get_constant(&"line_separation", &"RichTextLabel")
			]
		)
		. is_equal([1, 1, 3])
	)
	# No font file: Godot's.
	assert_object(Look.font(_look(), "0")).is_null()


func test_a_look_reads_its_fonts_and_skins_once_and_builds_its_themes_once_for_the_game() -> void:
	var look := _look()
	var fonts := _world.sandbox.root + "Fonts/"
	DirAccess.make_dir_recursive_absolute(fonts)
	FileAccess.open(fonts + "Default.woff2", FileAccess.WRITE).store_buffer(
		(ThemeDB.fallback_font as FontFile).data
	)
	look.fonts = {"0": {"file": "Default.woff2", "size": 13, "line": 16}}
	var font := Look.font(look, "0")
	assert_object(font).is_not_null()
	assert_object(Look.font(look, "0")).is_same(font)
	assert_object(Look.skin(look, "message")).is_same(Look.skin(look, "message"))
	# Its pixels too, read once: the colours' palette.
	assert_object(Look.image(look, _skins, "message")).is_not_null()
	assert_object(Look.image(look, _skins, "message")).is_same(Look.image(look, _skins, "message"))
	# A box opened again, or the menu, takes what was built.
	var box_theme := Look.message_theme(look)
	var text_theme := Look.text_theme(look)
	assert_object(Look.message_theme(look)).is_same(box_theme)
	assert_object(Look.text_theme(look)).is_same(text_theme)
	assert_object(box_theme.default_font).is_same(font)
	# The box's theme is its own: the text's has no button.
	assert_bool(text_theme.has_stylebox(&"normal", &"Button")).is_false()
	# A look changed builds anew; another look builds its own.
	look.frames = [{"skin": "m_1", "name": "Gold"}]
	var changed := Look.message_theme(look)
	assert_object(changed).is_not_same(box_theme)
	assert_bool(changed.has_stylebox(&"panel", &"MessageFrame_message")).is_false()
	assert_object(Look.text_theme(look)).is_same(text_theme)
	assert_object(Look.message_theme(_look())).is_not_same(box_theme)


func test_the_box_and_the_menu_build_studio_s_look_as_the_game_starts() -> void:
	var services := _world.services
	var look := Look.config_of(_world.config)
	look.skins_folder = _skins
	look.frames = [{"skin": "message", "name": "X/Y"}]
	WgStudioMessageBox._prepare(services)
	(load("res://addons/wildgrass/studio/look/studio_menu_screen.gd") as GDScript).call(
		&"_prepare", services
	)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	# What an opening asks is all there.
	Look.message_theme(look)
	Look.text_theme(look)
	for picture: Array in [
		[_skins, "pause2"],
		[_skins, "cursor"],
		[look.interface_folder, "menu_button"],
		[look.interface_folder, "menu_icons"]
	]:
		Look.picture(look, picture[0], picture[1])
	assert_dict(look.built).is_equal(built)


func test_studio_s_configs_give_the_fonts_the_box_s_lines_the_builders_and_the_frames_in_order(
) -> void:
	_world.sandbox.write_json(
		"Data/configs/texts_config.json",
		{
			"fonts":
			{
				"ttfFiles":
				[
					{"id": 0, "name": "PokemonDS", "size": 13, "lineHeight": 16},
					{"id": 20, "name": "PowerGreenSmall", "size": 11, "lineHeight": 13}
				]
			},
			"messages": {"any": {"lineCount": 3, "borderSpacing": 4}}
		}
	)
	# Written as Studio writes it: the frames in its order, the first the default.
	_world.sandbox.write(
		"Data/configs/window.json",
		(
			'{"message_frames": {"message": "X/Y", "m_1": "Gold"}, '
			+ '"builders": {"generic": [16, 16, 8, 8, 16, 8]}}'
		)
	)
	var read := Source.read(
		_world.sandbox.root + "Data",
		"res://fonts/",
		"res://graphics/windowskins/",
		"res://graphics/interface/"
	)
	assert_dict(read).is_equal(
		{
			"fonts_folder": "res://fonts/",
			"skins_folder": "res://graphics/windowskins/",
			"interface_folder": "res://graphics/interface/",
			"fonts":
			{
				"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
				"20": {"file": "PowerGreenSmall.ttf", "size": 11, "line": 13}
			},
			"message_lines": 3,
			"border": 4,
			"builders": {"generic": [16.0, 16.0, 8.0, 8.0, 16.0, 8.0]},
			"frames": [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
		}
	)
	assert_array(Source.dialogue_frames(read)).is_equal(
		[{"style": "message", "name": "X/Y"}, {"style": "m_1", "name": "Gold"}]
	)


func test_a_text_s_shadow_is_drawn_right_down_and_both_as_studio_s_never_grown() -> void:
	var look := _look()
	# Under Studio's theme, whose shadow the copies must not draw again.
	var holder := Control.new()
	holder.theme = Look.text_theme(look)
	add_child(holder)
	var label := Look.shadowed_label("Bag", look)
	holder.add_child(label)
	assert_int(label.get_theme_constant(&"shadow_outline_size")).is_equal(0)
	var copies: Array = []
	for copy: Label in label.get_children():
		copies.append(
			[
				copy.text,
				copy.position,
				copy.show_behind_parent,
				(copy.material as ShaderMaterial).get_shader_parameter(&"shadow"),
				copy.get_theme_color(&"font_shadow_color").a
			]
		)
	assert_array(copies).is_equal(
		[
			["Bag", Vector2(1, 0), true, look.shadow_color, 0.0],
			["Bag", Vector2(0, 1), true, look.shadow_color, 0.0]
		]
	)
	# Sized as the text, whatever its size later.
	label.size = Vector2(60, 40)
	assert_that((label.get_child(0) as Control).get_rect()).is_equal(Rect2(1, 0, 60, 40))
	label.text = "Sac"
	Look.follow_shadow(label)
	assert_str((label.get_child(1) as Label).text).is_equal("Sac")
	holder.free()
	# Godot's own shadow never grown, in the theme too.
	var theme := Look.text_theme(look)
	for type: StringName in [&"Label", &"RichTextLabel"]:
		assert_bool(theme.has_constant(&"shadow_outline_size", type)).is_true()
		assert_int(theme.get_constant(&"shadow_outline_size", type)).is_equal(0)


func test_a_rich_text_s_shadow_follows_its_words_its_letters_shown_and_its_scroll() -> void:
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.size = Vector2(80, 16)
	rich.text = "[color=red]One[/color] two three four five six"
	add_child(rich)
	# Shadowed while fading in: the copies seen through the text's fade.
	rich.modulate.a = 0.0
	rich.self_modulate.a = 0.5
	Look.add_shadow(rich, _look())
	for copy: CanvasItem in [rich.get_node("Shadow10"), rich.get_node("Shadow01")]:
		assert_array([copy.modulate, copy.self_modulate]).is_equal([Color.WHITE, Color.WHITE])
	rich.modulate.a = 1.0
	rich.text = "Hello there, again and again and again."
	rich.visible_characters = 5
	rich.get_v_scroll_bar().max_value = 100
	rich.get_v_scroll_bar().page = 16
	rich.get_v_scroll_bar().value = 16
	Look.follow_shadow(rich)
	var copy := rich.get_node("Shadow01") as RichTextLabel
	copy.get_v_scroll_bar().max_value = 100
	copy.get_v_scroll_bar().page = 16
	Look.follow_shadow(rich)
	(
		assert_array(
			[copy.text, copy.visible_characters, copy.get_v_scroll_bar().value, copy.bbcode_enabled]
		)
		. is_equal([rich.text, 5, 16.0, true])
	)
	rich.free()


func test_the_arrow_shows_its_four_drawings_each_16_frames_and_the_cursor_pulses() -> void:
	(
		assert_array(
			[
				Arrow.cell_at(0.0),
				Arrow.cell_at(16.0 / 60.0 + 0.001),
				Arrow.cell_at(48.0 / 60.0 + 0.001),
				Arrow.cell_at(64.0 / 60.0 + 0.001)
			]
		)
		. is_equal([0, 1, 3, 0])
	)
	(
		assert_array(
			[
				WgStudioMessageBox.cursor_alpha(0),
				WgStudioMessageBox.cursor_alpha(64),
				WgStudioMessageBox.cursor_alpha(96),
				WgStudioMessageBox.cursor_alpha(128)
			]
		)
		. is_equal([255.0, 127.0, 192.0, 255.0])
	)


func test_the_box_the_name_the_arrow_and_the_choices_stand_where_studio_puts_them() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
		}
	)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	_world.dialogue.say("Hello there.", {"speaker": "Malo"})
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	assert_object(box).is_not_null()
	box.advance(10.0)
	await get_tree().process_frame
	var frame := (box.get_node("Frame") as Control).get_global_rect()
	var screen := box.get_global_rect()
	(
		assert_array(
			[frame.position.x, frame.size.y, screen.end.x - frame.end.x, screen.end.y - frame.end.y]
		)
		. is_equal([2.0, 48.0, 2.0, 2.0])
	)
	assert_str(String((box.get_node("Frame") as Control).theme_type_variation)).is_equal(
		"MessageFrame_message"
	)
	# Its line inside the generic builder's margins (16 pixels a line with
	# Studio's font: 32; the tests have Godot's).
	var speaker := (box.get_node("Speaker") as Control).get_global_rect()
	var line := (box.get_node("Speaker/Name") as Control).size.y
	assert_array([speaker.position.x, speaker.size.y, frame.position.y - speaker.end.y]).is_equal(
		[2.0, line + 16.0, 2.0]
	)
	assert_that((box.get_node("Waiting") as Control).get_global_position()).is_equal(
		frame.end - Vector2(13, 16)
	)
	# The arrow drawn from Studio's `pause2`, its first drawing.
	var arrow := (box.get_node("Waiting") as TextureRect).texture as AtlasTexture
	assert_object(arrow).is_not_null()
	assert_object(arrow.atlas).is_same(Look.skin(box.look, "pause2"))
	_world.dialogue.close()
	await get_tree().process_frame
	_world.dialogue.ask("Which?", ["One", "Two"], {"style": "m_1"})
	await get_tree().process_frame
	box = _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	for _frame in 2:
		await get_tree().process_frame
	var choices := box.get_node("Choices") as Control
	var rect := choices.get_global_rect()
	frame = (box.get_node("Frame") as Control).get_global_rect()
	var first := choices.get_node("Indent/List").get_child(0) as Button
	assert_array([rect.end.x, frame.position.y - rect.end.y, rect.size.y]).is_equal(
		[frame.end.x, 2.0, 2 * first.size.y + 16.0]
	)
	assert_str(String(choices.theme_type_variation)).is_equal("StudioChoices_m_1")
	var cursor := (box.get_node("Cursor") as Control).get_global_rect()
	assert_that(cursor.position).is_equal(
		Vector2(
			rect.position.x + 12, first.get_global_rect().position.y + (first.size.y - 16) / 2.0
		)
	)
	# Each choice written by a Label of its own, its shadow drawn.
	assert_str((first.get_child(0) as Label).text).is_equal("One")
	assert_object(first.get_child(0).get_node_or_null("Shadow10")).is_not_null()
	# Studio's shadow on the message and the name too.
	assert_object(box.get_node("Frame/Margin/Text").get_node_or_null("Shadow01")).is_not_null()
	assert_object(box.get_node("Speaker/Name").get_node_or_null("Shadow10")).is_not_null()
	# Made as the box faded in, drawn once it has.
	for shadow: String in ["Frame/Margin/Text/Shadow10", "Frame/Margin/Text/Shadow01"]:
		assert_float((box.get_node(shadow) as CanvasItem).modulate.a).is_equal(1.0)


func test_the_speaker_s_window_takes_a_frame_s_skin_for_one_message_then_studio_s_name() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
		}
	)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	_world.dialogue.next_message({"speaker_style": "m_1"})
	_world.dialogue.say("Gold.", {"speaker": "Malo"})
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	var speaker := box.get_node("Speaker") as Control
	var window := func() -> Array:
		return [
			String(speaker.theme_type_variation),
			(speaker.get_theme_stylebox(&"panel") as StyleBoxTexture).texture_margin_left
		]
	assert_array(window.call()).is_equal(["MessageSpeaker_m_1", 14.0])
	box.advance(10.0)
	_press("ui_accept")
	_world.dialogue.say("Plain.", {"speaker": "Malo"})
	assert_array(window.call()).is_equal(["StudioName", 16.0])


func _studio_box_with_frames() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
		}
	)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)


# As the reference's city picture: at the frame's top left inside its
# builder's margins (16, 8), the text 60 + 2 pixels right of it, its shadows
# too; gone with the next message.
func test_an_inset_stands_at_the_frame_s_corner_as_a_city_s_picture() -> void:
	_studio_box_with_frames()
	var city := ImageTexture.create_from_image(Image.create(60, 32, false, Image.FORMAT_RGBA8))
	for place: String in ["bottom", "top"]:
		_world.dialogue.say("Library.", {"inset": city, "style": "m_1", "place": place})
		await get_tree().process_frame
		var box := _world.dialogue.box as WgStudioMessageBox
		var frame := (box.get_node("Frame") as Control).get_global_rect()
		var inset := (box.get_node("Inset") as Control).get_global_rect()
		assert_that(inset).is_equal(Rect2(frame.position + Vector2(16, 8), Vector2(60, 32)))
		assert_float(frame.position.y).is_equal(190.0 if place == "bottom" else 2.0)
		var text := box.get_node("Frame/Margin/Text") as Control
		var shadow := text.get_node("Shadow10") as Control
		for written: Control in [text, shadow]:
			assert_float(written.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)).is_equal(62.0)
		box.advance(10.0)
		_press("ui_accept")
		_world.dialogue.say("Plain.")
		assert_bool((box.get_node("Inset") as CanvasItem).visible).is_false()
		assert_bool(shadow.has_theme_stylebox_override(&"normal")).is_false()
		box.advance(10.0)
		_press("ui_accept")
		_world.dialogue.close()
		await get_tree().process_frame


# A script's skin no frame names (`m_21`): its frame, its speaker's window
# and its choices cut as the frames' are; the theme's again after.
func test_a_skin_no_frame_names_dresses_the_box_s_windows_for_its_message() -> void:
	Image.create(44, 22, false, Image.FORMAT_RGBA8).save_png(_skins + "m_21.png")
	_studio_box_with_frames()
	_world.dialogue.ask(
		"Which?", ["One", "Two"], {"style": "m_21", "speaker_style": "m_21", "speaker": "Malo"}
	)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var look := Look.config_of(_world.config)
	var windows: Array[Control] = []
	for path: String in ["Frame", "Speaker", "Choices"]:
		windows.append(box.get_node(path) as Control)
	var skinned := func() -> Array:
		var found := []
		for window in windows:
			var panel := window.get_theme_stylebox(&"panel") as StyleBoxTexture
			found.append(panel.texture if panel != null else null)
		return found
	var m_21 := Look.skin(look, "m_21")
	# Made once for the look.
	assert_object(Look.window(look, "m_21")).is_same(Look.window(look, "m_21"))
	assert_array(skinned.call()).is_equal([m_21, m_21, m_21])
	(
		assert_float(
			(windows[2].get_theme_stylebox(&"panel") as StyleBoxTexture).content_margin_right
		)
		. is_equal(26.0)
	)
	_press("ui_accept")
	_world.dialogue.say("Plain.", {"speaker": "Malo"})
	for window in windows:
		assert_bool(window.has_theme_stylebox_override(&"panel")).is_false()
	assert_object(skinned.call()[0]).is_same(Look.skin(look, "message"))


func _ask_studio(choices: Array, answer: Array) -> void:
	answer[0] = await _world.dialogue.ask("Which?", choices)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


# As the reference's window of choices: no first wait, up and down resting
# 0.15 s after each move, confirm and cancel taken meanwhile.
func test_the_box_s_choices_rest_after_each_move_and_take_confirm_meanwhile() -> void:
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	var moved: Array[int] = []
	_world.dialogue.choice_moved.connect(func(index: int) -> void: moved.append(index))
	var answer: Array = [null]
	_ask_studio(["One", "Two", "Three"], answer)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	assert_int(box.state).is_equal(WgMessageBox.State.CHOOSING)
	_press("ui_down")
	_press("ui_down")
	box.advance(0.14)
	_press("ui_up")
	assert_array(moved).is_equal([1])
	box.advance(0.02)
	_press("ui_down")
	_press("ui_up")
	assert_array(moved).is_equal([1, 2])
	_press("ui_accept")
	assert_int(answer[0]).is_equal(2)
	# Asked again at once, written by the key: no rest left from the last
	# question, no wait; cancel taken resting.
	_ask_studio(["One", "Two"], answer)
	await get_tree().process_frame
	_press("ui_accept")
	assert_int(box.state).is_equal(WgMessageBox.State.CHOOSING)
	_press("ui_up")
	_press("ui_cancel")
	assert_array(moved).is_equal([1, 2, 1])
	assert_int(answer[0]).is_equal(1)


# The reference writes a message's line as any text in its box (step 4): its
# baseline 12 below the line's top; Godot's stands at the font's ascent.
func test_the_message_s_lines_stand_where_the_reference_writes_them() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}]
		}
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var font := FontFile.new()
	font.fixed_size = 13
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	look.built["font %s 13" % look.fonts_folder.path_join(str(look.fonts["0"]["file"]))] = font
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	_world.dialogue.say("Hello there.")
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var margins := box.get_node("Frame/Margin") as MarginContainer
	var text := box.get_node("Frame/Margin/Text") as Control
	# An ascent of 10: two pixels lower, the text as high as before.
	(
		assert_array(
			[
				margins.get_theme_constant(&"margin_top"),
				margins.get_theme_constant(&"margin_bottom"),
				text.position.y,
				text.size.y
			]
		)
		. is_equal([2, -2, 2.0, margins.size.y])
	)


func test_the_importer_copies_the_fonts_and_skins_and_writes_the_look_and_the_dialogue_s_frames(
) -> void:
	_world.sandbox.write(
		"Data/configs/window.json", '{"message_frames": {"message": "X/Y", "m_1": "Gold"}}'
	)
	_world.sandbox.write("Fonts/PokemonDS.ttf", "not a real font")
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/interface")
	_world.sandbox.write_json(
		"Data/Studio/types/water.json", {"klass": "Type", "id": 3, "dbSymbol": "water"}
	)
	for picture: String in [
		"interface/menu_button",
		"interface/menu_icons",
		"interface/numin_bg",
		"interface/bag_selector",
		"interface/bag/arrow",
		"interface/bag/unused",
		"interface/team/select_button",
		"pokedex/buttons",
		"pokedex/winsprite",
		"pokedex/types_fr",
		"icons/return",
		"interface/types_fr",
		"interface/summary/moves",
		"interface/skill_learn/skill_learn",
		"interface/options/arrow",
		"interface/quest/quest_bg",
		"battlebacks/back_cave"
	]:
		DirAccess.make_dir_recursive_absolute(
			(_world.sandbox.root + "graphics/%s.png" % picture).get_base_dir()
		)
		Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(
			_world.sandbox.root + "graphics/%s.png" % picture
		)
	_world.sandbox.write_json("config/dialogue.json", {"colors": ["#ffffff"]})
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	assert_str(importer.write_look()).is_equal(_world.sandbox.root + "config/look.json")
	assert_bool(FileAccess.file_exists(_world.sandbox.root + "game/fonts/PokemonDS.ttf")).is_true()
	assert_bool(FileAccess.file_exists(_world.sandbox.root + "game/skins/m_1.png")).is_true()
	# Only the interface pictures Studio's screens use.
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/")))
		. contains_exactly_in_any_order(
			["menu_button.png", "menu_icons.png", "numin_bg.png", "types_fr.png"]
		)
	)
	# In their folders: the bag's, the key buttons', the Cancel line's icon.
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/bag/")))
		. is_equal(["arrow.png"])
	)
	(
		assert_bool(
			FileAccess.file_exists(_world.sandbox.root + "game/interface/pokedex/buttons.png")
		)
		. is_true()
	)
	(
		assert_bool(
			FileAccess.file_exists(_world.sandbox.root + "game/interface/team/select_button.png")
		)
		. is_true()
	)
	(
		assert_bool(FileAccess.file_exists(_world.sandbox.root + "game/interface/icons/return.png"))
		. is_true()
	)
	(
		assert_bool(
			FileAccess.file_exists(_world.sandbox.root + "game/interface/summary/moves.png")
		)
		. is_true()
	)
	# The Pokédex's (feature 27, step 7).
	for copied: String in ["winsprite", "types_fr"]:
		(
			assert_bool(
				FileAccess.file_exists(
					_world.sandbox.root + "game/interface/pokedex/%s.png" % copied
				)
			)
			. is_true()
		)
	# The options' (feature 27, step 6).
	(
		assert_bool(
			FileAccess.file_exists(_world.sandbox.root + "game/interface/options/arrow.png")
		)
		. is_true()
	)
	# Learning a move's, and the battle backgrounds beside the interface (feature 29).
	(
		assert_bool(
			FileAccess.file_exists(
				_world.sandbox.root + "game/interface/skill_learn/skill_learn.png"
			)
		)
		. is_true()
	)
	(
		assert_bool(FileAccess.file_exists(_world.sandbox.root + "game/battlebacks/back_cave.png"))
		. is_true()
	)
	var look: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/look.json")
	)
	# Each type's row in the types' sheet: Studio's number for it.
	assert_dict(look["type_rows"]).is_equal({"water": 3.0})
	assert_array(look["frames"]).is_equal(
		[{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
	)
	assert_str(look["interface_folder"]).is_equal(_world.sandbox.root + "game/interface/")
	# The quests' banner's (feature 7): its picture copied, its config written.
	(
		assert_bool(
			FileAccess.file_exists(_world.sandbox.root + "game/interface/quest/quest_bg.png")
		)
		. is_true()
	)
	var banner: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/quest_banner.json")
	)
	assert_array([banner["background"], banner["pixel_font"]]).is_equal(
		[_world.sandbox.root + "game/interface/quest/quest_bg.png", true]
	)
	var dialogue: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/dialogue.json")
	)
	assert_dict(dialogue).is_equal(
		{
			"colors": ["#ffffff"],
			"frames": [{"style": "message", "name": "X/Y"}, {"style": "m_1", "name": "Gold"}],
			"advance": "scroll",
			"scroll_speed": 60.0
		}
	)


## A Studio box asking a number up to `top`, written, with Studio's
## `numin_bg` and colours and a font of ascent 10.
func _studio_number(top: int, place: String) -> WgStudioMessageBox:
	var interface := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(interface)
	Image.create(162, 44, false, Image.FORMAT_RGBA8).save_png(interface + "numin_bg.png")
	var colors := Image.create(2, 3, false, Image.FORMAT_RGBA8)
	colors.set_pixel(0, 1, Color("101821"))
	colors.set_pixel(1, 1, Color("f00000"))
	colors.save_png(_skins + "_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"interface_folder": interface,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}]
		}
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var font := FontFile.new()
	font.fixed_size = 13
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	look.built["font %s 13" % look.fonts_folder.path_join(str(look.fonts["0"]["file"]))] = font
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	if top < 0:
		return null
	_world.dialogue.ask_number("How many?", {"max": top, "place": place})
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	return box


## Each part of the number: its picture's region and its left, or a place's
## figure, the left of the place it is centred in by its ink (as the
## reference centres it), its top, its colour.
func _number_parts(box: WgStudioMessageBox) -> Array:
	var parts := []
	for child: Node in box.get_node("Number").get_children():
		if child is TextureRect:
			var cut := (child as TextureRect).texture as AtlasTexture
			parts.append([cut.region, (child as Control).position.x])
		else:
			var figure := child as Label
			var ink := StudioText.width_of(box.look, figure.text)
			(
				parts
				. append(
					[
						figure.text,
						figure.position - Vector2(StudioText.centred_x(0, 24, ink), 0),
						figure.get_theme_color(&"font_color").to_html(false),
					]
				)
			)
	return parts


func test_the_number_is_studio_s_numin_bg_a_place_a_digit_against_the_screen_s_edge() -> void:
	var box := _studio_number(15, "bottom")
	await get_tree().process_frame
	assert_bool(box.number_by_digit).is_true()
	# Its left end, a place, the separator, a place, its right end; each
	# figure centred in its place by its ink, its line 16 below the top:
	# the units chosen, in colour 1; no figure before the first.
	(
		assert_array(_number_parts(box))
		. is_equal(
			[
				[Rect2(0, 0, 33, 44), 0.0],
				[Rect2(33, 0, 24, 44), 33.0],
				[" ", Vector2(33, 16), "101821"],
				[Rect2(57, 0, 6, 44), 57.0],
				[Rect2(33, 0, 24, 44), 63.0],
				["0", Vector2(63, 16), "f00000"],
				[Rect2(83, 0, 10, 44), 87.0],
			]
		)
	)
	var frame := (box.get_node("Frame") as Control).get_global_rect()
	var number := (box.get_node("Number") as Control).get_global_rect()
	assert_that(number).is_equal(
		Rect2(box.get_global_rect().end.x - 97, frame.position.y - 2 - 44, 97, 44)
	)
	_press("ui_left")
	_press("ui_up")
	var parts := _number_parts(box)
	assert_array([parts[2][0], parts[2][2], parts[5][0], parts[5][2]]).is_equal(
		["1", "f00000", "0", "101821"]
	)
	assert_str((box.get_node("Number").get_child(2).get_node("Shadow10") as Label).text).is_equal(
		"1"
	)
	# Placed by its ink, not by Godot's centring.
	assert_int((box.get_node("Number").get_child(2) as Label).horizontal_alignment).is_equal(
		HORIZONTAL_ALIGNMENT_LEFT
	)


func test_the_number_stands_below_a_box_at_the_top_its_parts_made_again_for_another() -> void:
	var box := _studio_number(9, "top")
	await get_tree().process_frame
	var frame := (box.get_node("Frame") as Control).get_global_rect()
	var number := (box.get_node("Number") as Control).get_global_rect()
	assert_that(number.position.y).is_equal(frame.end.y + 2)
	assert_float(number.size.x).is_equal(67.0)
	_press("ui_accept")
	_world.dialogue.ask_number("How many?", {"max": 100})
	box.advance(10.0)
	# The last number's parts out at once, before the frame ends.
	assert_int(box.get_node("Number").get_child_count()).is_equal(10)
	await get_tree().process_frame
	assert_float((box.get_node("Number") as Control).size.x).is_equal(127.0)


# With a cost, `numin_bg`'s money part after its right end, the money's
# words of the number × the cost in it 2 pixels in, on the places' line;
# the whole number against the screen's edge. A number without: none.
func test_a_number_s_cost_is_numin_bg_s_money_part_its_amount_2_pixels_in() -> void:
	var box := _studio_number(-1, "")
	var words := Translation.new()
	words.locale = "en"
	words.add_message("wg.money.amount", "${money}")
	TranslationServer.add_translation(words)
	_world.dialogue.ask_number("How many?", {"max": 15, "cost": 300})
	box = _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var number := box.get_node("Number") as Control
	var parts := _number_parts(box)
	assert_array(parts.slice(6, 8)).is_equal(
		[[Rect2(83, 0, 10, 44), 87.0], [Rect2(94, 0, 68, 44), 97.0]]
	)
	var cost := number.get_child(8) as Label
	(
		assert_array([cost.text, cost.position, cost.get_theme_color(&"font_color").to_html(false)])
		. is_equal(["$0", Vector2(99, (number.get_child(2) as Label).position.y), "101821"])
	)
	_press("ui_up")
	_press("ui_left")
	_press("ui_up")
	assert_str(cost.text).is_equal("$3,300")
	assert_str((cost.get_node("Shadow10") as Label).text).is_equal("$3,300")
	assert_that(number.get_global_rect()).is_equal(
		Rect2(box.get_global_rect().end.x - 165, number.get_global_rect().position.y, 165, 44)
	)
	_press("ui_accept")
	_world.dialogue.ask_number("How many?", {"max": 15})
	box.advance(10.0)
	assert_int(number.get_child_count()).is_equal(7)
	assert_float(number.size.x).is_equal(97.0)


# The reference's fades: the text and the windows beside it from clear
# at 1440 levels of 255 a second, the whole box away at 2880.
func test_the_box_fades_as_the_reference_s() -> void:
	var scene := load("res://addons/wildgrass/studio/look/studio_message_box.tscn") as PackedScene
	var box := scene.instantiate() as WgStudioMessageBox
	assert_float(box.fade_in).is_equal_approx(255.0 / 1440.0, 0.000001)
	assert_float(box.fade_out).is_equal_approx(255.0 / 2880.0, 0.000001)
	box.free()


# The reference's money window: the `message` skin's window at the top
# right, 2 pixels from the edges, around 48 × 32; its title, then the
# amount right-aligned by its ink, each 44 wide, a line every 16.
func test_the_money_window_stands_at_the_top_right_its_two_lines_as_the_reference_s() -> void:
	_studio_number(-1, "")
	var words := Translation.new()
	words.locale = "en"
	words.add_message("wg.money.title", "Money")
	words.add_message("wg.money.amount", "${money}")
	TranslationServer.add_translation(words)
	_world.bag.add_money(300)
	_world.dialogue.say("Here.[money]")
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var money := box.get_node("Money") as PanelContainer
	assert_str(String(money.theme_type_variation)).is_equal("StudioName")
	var lines := box.get_node("Money/Lines") as Control
	assert_that(lines.size).is_equal(Vector2(48, 32))
	var shown := money.get_global_rect()
	assert_that(Vector2(shown.end.x, shown.position.y)).is_equal(
		Vector2(box.get_global_rect().end.x - 2, 2)
	)
	# The amount's ink ends at the line's right edge, as the reference's.
	var right := StudioText.width_of(box.look, "$300")
	var written: Array = []
	for line: Node in lines.get_children():
		var label := line as Label
		written.append([label.text, label.position, label.size.x, label.horizontal_alignment])
		assert_str((label.get_node("Shadow10") as Label).text).is_equal(label.text)
	(
		assert_array(written)
		. is_equal(
			[
				["Money", Vector2(0, 2), 44.0, HORIZONTAL_ALIGNMENT_LEFT],
				["$300", Vector2(44 - right, 18), 44.0, HORIZONTAL_ALIGNMENT_LEFT],
			]
		)
	)
	# The box kept and opened again: its lines made once.
	_world.dialogue.close()
	_world.dialogue.say("Again.[money]")
	assert_int(lines.get_child_count()).is_equal(2)
	TranslationServer.remove_translation(words)


func test_a_portrait_given_an_x_stands_on_the_screen_s_bottom_behind_the_box() -> void:
	_studio_number(-1, "")
	var face := ImageTexture.create_from_image(Image.create(169, 231, false, Image.FORMAT_RGBA8))
	var small := ImageTexture.create_from_image(Image.create(30, 40, false, Image.FORMAT_RGBA8))
	_world.dialogue.say(
		"Hi.",
		{"speaker": "Ann", "portrait": [{"picture": face, "x": 160}, {"picture": small, "x": -50}]}
	)
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	await get_tree().process_frame
	var first := box.get_node("Portrait") as TextureRect
	var second := box.get_node("Portrait2") as TextureRect
	# The reference's face: its origin the middle of its bottom (half its
	# width rounded down), at x across the screen (from the right if
	# negative) and the screen's bottom.
	assert_that(first.get_rect()).is_equal(Rect2(160 - 84, box.size.y - 231, 169, 231))
	assert_that(second.get_rect()).is_equal(Rect2(box.size.x - 50 - 15, box.size.y - 40, 30, 40))
	# Behind the frame and the speaker's window.
	assert_int(second.get_index()).is_less(box.get_node("Frame").get_index())
	# Without x, beside the frame as the engine's.
	_world.dialogue.close()
	_world.dialogue.say("Bye.", {"portrait": small})
	box.advance(10.0)
	await get_tree().process_frame
	assert_float(first.get_rect().end.y).is_equal(
		(box.get_node("Frame") as Control).get_rect().position.y
	)
