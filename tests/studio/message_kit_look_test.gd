extends GdUnitTestSuite

# Message kits (feature 52): a frame with its own name plate, choices,
# selector, arrow, colours and item window; pictures made by the test.

const World := preload("res://tests/support/walking_world.gd")
const Kit := preload("res://addons/wildgrass/studio/look/studio_message_kit.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")

const KIT := {
	"windows": "m_1",
	"side": 3,
	"edge": 5,
	"gap": 7,
	"frame": [4, 4, 8, 8, 17, 11, 19, 8],
	"name": [4, 4, 12, 12, 9, 2, 11, 1],
	"name_width": 89,
	"button": [4, 4, 8, 8, 14, 3, 12, 1],
	"button_size": [47, 30],
	"button_gap": 6,
	"button_inset": 2,
	"selector_reach": 5,
	"arrow": [21, 16],
	"item_top": 40,
	"text_color": "#fffbe0",
	"text_shadow": "#c47a06",
	"name_color": "#102030",
	"colors": {"#3050c8": "#94b4f0", "#E00808": "#dc6d6d"},
	"plate_colors": {"#E00808": "#8c0808"}
}

var _world: World
var _skins := ""


func before_test() -> void:
	_world = World.new(self)
	_skins = _world.sandbox.root + "graphics/windowskins/"
	DirAccess.make_dir_recursive_absolute(_skins)
	for picture: Array in [
		["message", 40, 40],
		["m_1", 44, 22],
		["pause2", 20, 24],
		["cursor", 16, 16],
		["kit", 16, 16],
		["kit_name", 24, 24],
		["kit_button", 16, 16],
		["kit_item", 56, 56],
		["kit_selector", 23, 23],
		["kit_arrow", 18, 12]
	]:
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(
			_skins + str(picture[0]) + ".png"
		)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_write_look({"kit": KIT})
	_world.dialogue.style = "kit"
	for screen: String in ["message_box", "item_reveal"]:
		_world.screens.set_scene(
			StringName(screen), "res://addons/wildgrass/studio/look/studio_%s.tscn" % screen
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _write_look(kits: Dictionary) -> void:
	_world.sandbox.write_json(
		"config/look.json",
		{
			"skins_folder": _skins,
			"fonts_folder": _world.sandbox.root + "Fonts/",
			"frames": [{"skin": "message", "name": "X/Y"}, {"skin": "kit", "name": "Kit"}],
			"message_kits": kits
		}
	)


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The box with its message written, drawn once.
func _written() -> WgStudioMessageBox:
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	for _frame in 3:
		await get_tree().process_frame
	return box


func _asked(choices: Array, options := {}, answer: Array = [null]) -> WgStudioMessageBox:
	var ask := func() -> void: answer[0] = await _world.dialogue.ask("Which?", choices, options)
	ask.call()
	return await _written()


func _rect(box: WgStudioMessageBox, path: String) -> Rect2:
	return (box.get_node(path) as Control).get_global_rect()


func _buttons(box: WgStudioMessageBox) -> Array[Button]:
	var found: Array[Button] = []
	found.assign(box.get_node("Choices/Indent/List").get_children())
	return found


func _texture(control: Control) -> Texture2D:
	var box := control.get_theme_stylebox(&"panel") as StyleBoxTexture
	return box.texture if box != null else null


func test_the_box_the_name_s_plate_and_the_arrow_stand_where_the_kit_says() -> void:
	_world.dialogue.say("Hello there.", {"speaker": "Malo"})
	var box := await _written()
	var screen := box.get_global_rect()
	var frame := _rect(box, "Frame")
	(
		assert_array(
			[frame.position.x, screen.end.x - frame.end.x, screen.end.y - frame.end.y, frame.size.y]
		)
		. is_equal([3.0, 3.0, 5.0, 51.0])
	)
	assert_object(_texture(box.get_node("Frame") as Control)).is_same(Look.skin(box.look, "kit"))
	var plate := _rect(box, "Speaker")
	assert_array([plate.position.x, plate.size.x, frame.position.y - plate.end.y]).is_equal(
		[3.0, 89.0, 7.0]
	)
	var speaker := box.get_node("Speaker") as Control
	assert_object(_texture(speaker)).is_same(Look.skin(box.look, "kit_name"))
	var written := box.get_node("Speaker/Name") as Label
	assert_int(written.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	assert_int(written.vertical_alignment).is_equal(VERTICAL_ALIGNMENT_TOP)
	var arrow := box.get_node("Waiting") as TextureRect
	assert_vector(arrow.global_position).is_equal(frame.end - Vector2(21, 16))
	assert_vector(arrow.size).is_equal(Vector2(9, 6))
	assert_object((arrow.texture as AtlasTexture).atlas).is_same(Look.skin(box.look, "kit_arrow"))


func test_a_name_longer_than_the_plate_widens_it() -> void:
	_world.dialogue.say("Hello.", {"speaker": "A name longer than its plate is"})
	var box := await _written()
	var wide := (box.get_node("Speaker/Name") as Control).get_combined_minimum_size().x
	assert_float(wide).is_greater(89.0)
	assert_float(_rect(box, "Speaker").size.x).is_equal(wide + 20.0)


func test_a_few_choices_stand_side_by_side_the_selector_around_the_chosen_one() -> void:
	var box := await _asked(["Yes", "A longer no"])
	var frame := _rect(box, "Frame")
	var buttons := _buttons(box)
	var first := buttons[0].get_global_rect()
	var second := buttons[1].get_global_rect()
	assert_float(first.size.x).is_greater(47.0)
	(
		assert_array(
			[
				second.size.x,
				second.position.x - first.end.x,
				second.position.y - first.position.y,
				frame.end.x - second.end.x,
				frame.position.y - second.end.y,
				first.size.y
			]
		)
		. is_equal([first.size.x, 6.0, 0.0, 2.0, 7.0, 30.0])
	)
	assert_object((buttons[0].get_theme_stylebox(&"pressed") as StyleBoxTexture).texture).is_same(
		Look.skin(box.look, "kit_button")
	)
	assert_float(_rect(box, "Choices").position.x).is_equal(first.position.x)
	var selector := box.get_node("Selector") as NinePatchRect
	assert_bool(selector.visible).is_true()
	assert_object(selector.get_global_rect()).is_equal(first.grow(5))
	assert_object(selector.texture).is_same(Look.skin(box.look, "kit_selector"))
	assert_int(selector.patch_margin_right).is_equal(11)
	# It follows its button, laid out again since.
	buttons[0].custom_minimum_size.y = 44
	for _frame in 3:
		await get_tree().process_frame
	assert_object(selector.get_global_rect()).is_equal(buttons[0].get_global_rect().grow(5))
	buttons[0].custom_minimum_size.y = 30
	for _frame in 3:
		await get_tree().process_frame
	assert_bool((box.get_node("Cursor") as Control).visible).is_false()
	# Its words centred between the button's margins.
	var words := buttons[0].get_child(0) as Label
	assert_int(words.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	assert_array([words.offset_top, words.offset_bottom]).is_equal([3.0, -1.0])


func test_left_and_right_go_round_a_row_as_up_and_down_do() -> void:
	var answer: Array = [null]
	var box := await _asked(["One", "Two", "Three"], {}, answer)
	box.set_process(false)
	var moved: Array[int] = []
	_world.dialogue.choice_moved.connect(func(index: int) -> void: moved.append(index))
	for key: String in ["ui_left", "ui_left", "ui_right", "ui_right", "ui_down", "ui_up"]:
		_press(key)
		box.advance(1.0)
	assert_array(moved).is_equal([2, 1, 2, 0, 1, 0])
	# A press while the choices rest moves nothing.
	_press("ui_right")
	_press("ui_right")
	assert_array(moved).is_equal([2, 1, 2, 0, 1, 0, 1])
	_press("ui_accept")
	assert_int(answer[0]).is_equal(1)


func test_too_many_choices_or_too_wide_ones_make_a_column() -> void:
	var box := await _asked(["1", "2", "3", "4"])
	var buttons := _buttons(box)
	var first := buttons[0].get_global_rect()
	assert_vector(buttons[1].get_global_rect().position - first.position).is_equal(Vector2(0, 36))
	box.set_process(false)
	_press("ui_right")
	assert_array([buttons[0].button_pressed, buttons[1].button_pressed]).is_equal([true, false])
	_press("ui_cancel")
	_world.dialogue.close()
	await get_tree().process_frame
	# Two that fit the screen, but not beside the name's plate.
	var font := box.get_theme_font(&"font", &"Button")
	var font_size := box.get_theme_font_size(&"font_size", &"Button")
	var half := ""
	while (
		font.get_string_size(half, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		< box.size.x / 2.0 - 60.0
	):
		half += "i"
	box = await _asked([half, "No"])
	assert_bool((box.get_node("Choices/Indent/List") as BoxContainer).vertical).is_false()
	_world.dialogue.close()
	await get_tree().process_frame
	box = await _asked([half, "No"], {"speaker": "Malo"})
	assert_bool((box.get_node("Choices/Indent/List") as BoxContainer).vertical).is_true()


func test_with_a_price_every_choice_s_words_go_left_a_disabled_one_faint() -> void:
	var box := await _asked(["50 Coins: 1000$", {"text": "Leave", "disabled": true}])
	var buttons := _buttons(box)
	var price := buttons[0].get_node("Price") as Label
	for words: Label in [buttons[0].get_child(0), buttons[1].get_child(0)]:
		assert_int(words.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)
		assert_float(words.offset_left).is_equal(14.0)
	assert_array([price.text, price.offset_right]).is_equal(["1000$", -12.0])
	# Room for both, two lines' height apart, between its margins.
	var font := price.get_theme_font(&"font")
	var needed := (
		(buttons[0].get_child(0) as Label).get_combined_minimum_size().x
		+ price.get_combined_minimum_size().x
		+ 2.0 * font.get_height(price.get_theme_font_size(&"font_size"))
		+ 26.0
	)
	assert_float(buttons[0].size.x).is_greater_equal(needed)
	assert_object(price.get_theme_color(&"font_color")).is_equal(Color("fffbe0"))
	var faint := (buttons[1].get_child(0) as Label).get_theme_color(&"font_color")
	assert_object(faint).is_equal(Color(Color("fffbe0"), WgStudioMessageBox.DISABLED_ALPHA))


func test_the_words_take_the_kit_s_colours_and_its_own_shade() -> void:
	var box := await _asked(["[color=#e00808]Yes[/color]", "No"], {"speaker": "Malo"})
	var text := box.get_node("Frame/Margin/Text") as RichTextLabel
	assert_object(text.get_theme_color(&"default_color")).is_equal(Color("fffbe0"))
	assert_object(text.get_theme_color(&"font_shadow_color")).is_equal(Color("c47a06"))
	assert_bool((text.get_node("Shadow10") as Control).visible).is_false()
	var plate := box.get_node("Speaker/Name") as Label
	assert_object(plate.get_theme_color(&"font_color")).is_equal(Color("102030"))
	var colors: Array = _buttons(box).map(
		func(button: Button) -> Color:
			return (button.get_child(0) as Label).get_theme_color(&"font_color")
	)
	assert_array(colors).is_equal([Color("8c0808"), Color("fffbe0")])


func test_a_colour_a_message_names_is_written_as_the_kit_s() -> void:
	var said := (
		"[color=#3050c8]Blue[/color] [color=#e00808]red[/color] " + "[color=#30c850]green[/color]"
	)
	_world.dialogue.say(said, {"speaker": "Red", "speaker_color": Color("e00808")})
	var box := await _written()
	var written := (box.get_node("Frame/Margin/Text") as RichTextLabel).text
	assert_str(written).contains("[color=#94b4f0]Blue")
	assert_str(written).contains("[color=#dc6d6d]red")
	assert_str(written).contains("[color=#30c850]green")
	assert_object((box.get_node("Speaker/Name") as Label).get_theme_color(&"font_color")).is_equal(
		Color("8c0808")
	)
	# In another frame, as given.
	_press("ui_accept")
	_world.dialogue.say(said, {"style": "message"})
	box = await _written()
	written = (box.get_node("Frame/Margin/Text") as RichTextLabel).text
	assert_str(written).contains("[color=#3050c8]Blue")


func test_below_a_box_at_the_top_its_plate_and_choices_stand_the_same_gap() -> void:
	var box := await _asked(["Yes", "No"], {"speaker": "Malo", "place": "top"})
	var frame := _rect(box, "Frame")
	(
		assert_array(
			[
				frame.position.y,
				_rect(box, "Speaker").position.y - frame.end.y,
				_buttons(box)[0].get_global_rect().position.y - frame.end.y
			]
		)
		. is_equal([5.0, 7.0, 7.0])
	)


## All a frame's kit changes, as the box shows it now.
func _dressing(box: WgStudioMessageBox) -> Array:
	var text := box.get_node("Frame/Margin/Text") as Control
	var speaker := box.get_node("Speaker/Name") as Label
	var button := _buttons(box)[0]
	var arrow := box.get_node("Waiting") as TextureRect
	return [
		_rect(box, "Frame"),
		_rect(box, "Speaker"),
		_rect(box, "Choices"),
		_rect(box, "Cursor"),
		_texture(box.get_node("Frame") as Control),
		_texture(box.get_node("Speaker") as Control),
		_texture(box.get_node("Choices") as Control),
		(box.get_node("Selector") as Control).visible,
		(box.get_node("Cursor") as Control).visible,
		text.get_theme_color(&"default_color"),
		text.get_theme_color(&"font_shadow_color"),
		(text.get_node("Shadow10") as Control).visible,
		speaker.get_theme_color(&"font_color"),
		(speaker.get_node("Shadow01") as Control).visible,
		speaker.horizontal_alignment,
		speaker.vertical_alignment,
		button.get_global_rect(),
		button.has_theme_stylebox_override(&"normal"),
		(button.get_child(0) as Label).get_theme_color(&"font_color"),
		(arrow.texture as AtlasTexture).atlas,
		arrow.position,
		arrow.size,
		box.beside_gap
	]


func test_a_frame_without_a_kit_is_drawn_as_before_after_one_with() -> void:
	var options := {"speaker": "Malo"}
	_world.dialogue.style = "message"
	var box := await _asked(["Yes", "No"], options)
	var before := _dressing(box)
	_press("ui_accept")
	_world.dialogue.style = "kit"
	box = await _asked(["Yes", "No"], options)
	assert_array(_dressing(box)).is_not_equal(before)
	_press("ui_accept")
	_world.dialogue.style = "message"
	box = await _asked(["Yes", "No"], options)
	assert_array(_dressing(box)).is_equal(before)
	_press("ui_accept")
	# The colour its message gives a name, kept.
	options["speaker_color"] = Color("e00808")
	box = await _asked(["Yes", "No"], options)
	assert_object((box.get_node("Speaker/Name") as Label).get_theme_color(&"font_color")).is_equal(
		Color("e00808")
	)


func test_the_name_s_plate_is_its_own_frame_s_whatever_the_message_s() -> void:
	# The player's frame, the message's, the speaker's, the config's -> the
	# skin of the name's window, on a plate or not.
	for case: Array in [
		["kit", "", "", "", "kit_name", true],
		["kit", "message", "", "", "kit_name", true],
		["message", "kit", "", "", "message", false],
		["kit", "", "message", "", "message", false],
		["message", "", "kit", "", "kit_name", true],
		["message", "", "", "kit", "kit_name", true],
		["kit", "", "", "message", "message", false],
		["kit", "", "message", "kit", "message", false]
	]:
		_world.dialogue.style = case[0]
		_world.dialogue.config().speaker_style = case[3]
		var options := {"speaker": "Malo"}
		if case[1] != "":
			options["style"] = case[1]
		if case[2] != "":
			options["speaker_style"] = case[2]
		_world.dialogue.say("Hi.", options)
		var box := await _written()
		var speaker := box.get_node("Speaker") as Control
		var written := box.get_node("Speaker/Name") as Label
		var plated := [
			speaker.size.x == 89.0,
			written.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER,
			written.vertical_alignment == VERTICAL_ALIGNMENT_TOP,
			written.get_theme_color(&"font_color") == Color("102030"),
			not (written.get_node("Shadow10") as Control).visible
		]
		assert_array(plated).override_failure_message("%s: %s" % [case, plated]).is_equal(
			[case[5], case[5], case[5], case[5], case[5]]
		)
		assert_object(_texture(speaker)).is_same(Look.skin(box.look, case[4]))
		_press("ui_accept")


func test_while_no_frame_is_picked_the_box_and_the_name_are_in_the_first_one_s_kit() -> void:
	_world.dialogue.style = ""
	_look().frames = [{"skin": "kit", "name": "Kit"}]
	_world.dialogue.say("Hi.", {"speaker": "Malo"})
	var box := await _written()
	assert_object(_texture(box.get_node("Frame") as Control)).is_same(Look.skin(box.look, "kit"))
	assert_object(_texture(box.get_node("Speaker") as Control)).is_same(
		Look.skin(box.look, "kit_name")
	)


func test_a_kit_s_text_starts_at_its_builder_s_top() -> void:
	var font := FontFile.new()
	font.fixed_size = 13
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	var look := _look()
	look.built["font %s 13" % look.fonts_folder.path_join(str(look.fonts["0"]["file"]))] = font
	_world.dialogue.say("Hello.")
	var box := await _written()
	var margins := box.get_node("Frame/Margin") as MarginContainer
	assert_int(margins.get_theme_constant(&"margin_top")).is_equal(0)
	var top := _rect(box, "Frame/Margin/Text").position.y - _rect(box, "Frame").position.y
	assert_float(top).is_equal(11.0)


func test_a_rare_item_shows_in_the_kit_s_window_at_its_height() -> void:
	var bell := WgItem.new()
	bell.id = &"bell"
	bell.pocket = &"key_items"
	_world.items.register(bell)
	_world.dialogue.style = "kit"
	_world.dialogue.say("You got the Bell!")
	var box := await _written()
	box.set_process(false)
	var given := {"item": bell, "forward": box}
	var reveal := _world.screens.open(&"item_reveal", given) as WgStudioItemReveal
	reveal.set_process(false)
	var panel := reveal.get_node("Panel") as Panel
	assert_object(_texture(panel)).is_same(Look.skin(_look(), "kit_item"))
	assert_vector(panel.size).is_equal(Vector2(56, 56))
	assert_vector((panel.get_node("Icon") as Control).position).is_equal(Vector2(12, 12))
	var middle := floorf((reveal.get_viewport_rect().size.x - 56) / 2.0)
	assert_vector(panel.position).is_equal(Vector2(middle, 40))
	# Never on the box: just above it when it stands higher.
	var frame := box.get_node("Frame") as Control
	var half := reveal.get_viewport_rect().size.y / 2.0
	var look := _look()
	look.built.clear()
	(look.message_kits["kit"] as Dictionary)["item_top"] = 5000
	frame.global_position.y = half
	assert_vector(reveal.place()).is_equal(Vector2(middle, half - 7 - 56))
	frame.global_position.y = 0.0
	assert_vector(reveal.place()).is_equal(Vector2(middle, frame.size.y + 7))


func test_the_other_windows_of_the_player_s_frame_take_the_skin_the_kit_names() -> void:
	var look := _look()
	(
		assert_array(
			[
				Look.window_skin(look, "kit"),
				Look.window_skin(look, "m_7"),
				Look.window_skin(look, "")
			]
		)
		. is_equal(["m_1", "m_7", "message"])
	)
	look.frames = [{"skin": "kit", "name": "Kit"}]
	assert_str(Look.window_skin(look, "")).is_equal("m_1")
	_world.dialogue.style = "kit"
	for screen: Array in [
		[&"menu", "studio_column_menu_screen"], [&"debug", "studio_debug_screen"]
	]:
		_world.screens.set_scene(
			screen[0], "res://addons/wildgrass/studio/look/%s.tscn" % screen[1]
		)
	var menu := _world.menu.open() as WgStudioColumnMenuScreen
	assert_str(menu.skin_name()).is_equal("m_1")
	menu.close()
	var debug := _world.screens.open(&"debug", {}) as WgStudioDebugScreen
	assert_str(debug.skin_name()).is_equal("m_1")


func test_the_kits_are_read_as_the_game_starts_and_freed_with_the_look() -> void:
	var look := WgStudioLookConfig.new()
	look.skins_folder = _skins
	look.message_kits = {"kit": KIT, "wrong": 3}
	Kit.prepare(look)
	var built := look.built.size()
	var kit := Kit.of(look, "kit") as Kit
	assert_int(look.built.size()).is_equal(built)
	# An assertion on the kit itself would hold it.
	assert_bool(Kit.of(look, "kit") == kit).is_true()
	assert_object(kit.picture("selector")).is_same(Look.skin(look, "kit_selector"))
	assert_object(Kit.of(look, "wrong")).is_null()
	assert_object(Kit.of(look, "message")).is_null()
	# The colours of its names and choices, the messages' without any.
	assert_object(kit.plate_color(Color("3050c8"))).is_equal(Color("3050c8"))
	look.message_kits = {"kit_item": {"colors": {"#3050c8": "#94b4f0"}}}
	assert_object((Kit.of(look, "kit_item") as Kit).plate_color(Color("3050c8"))).is_equal(
		Color("94b4f0")
	)
	var held: WeakRef = weakref(kit)
	kit = null
	look = null
	assert_object(held.get_ref()).is_null()


func test_the_box_prepared_has_read_its_kits() -> void:
	var look := _look()
	WgStudioMessageBox._prepare(_world.services)
	assert_bool(look.built.has("kit kit")).is_true()


func test_a_kit_that_is_no_object_is_left_out_a_missing_picture_or_field_does_without() -> void:
	var look := WgStudioLookConfig.new()
	var problems := look.load_data({"message_kits": {"kit": KIT, "wrong": 3}}, "look")
	assert_array(problems).contains_exactly(["look: message_kits: wrong is no object; left out"])
	assert_array(look.message_kits.keys()).is_equal(["kit"])
	for part: String in ["name", "button", "item", "selector", "arrow"]:
		DirAccess.remove_absolute(_skins + "kit_%s.png" % part)
	_write_look({"kit": {"button_size": [1], "frame": [1, 2], "text_color": "none"}})
	var box := await _asked(["Yes", "No"], {"speaker": "Malo"})
	assert_array([_buttons(box).size(), _rect(box, "Frame").size.y]).is_equal([2, 48.0])
	var text := box.get_node("Frame/Margin/Text") as Control
	assert_object(text.get_theme_color(&"default_color")).is_equal(Color.WHITE)
	assert_vector(_buttons(box)[0].custom_minimum_size).is_equal(Vector2(47, 20))


func test_the_game_s_kits_and_frames_are_kept_through_each_import() -> void:
	var root := _world.sandbox.root
	_world.sandbox.write("Data/configs/window.json", '{"message_frames": {"message": "X/Y"}}')
	var frames := [{"skin": "kit", "name": "Kit"}, {"skin": "message", "name": "X/Y"}]
	_world.sandbox.write_json(
		"extras.json",
		{"version": 1, "configs": {"look": {"frames": frames, "message_kits": {"kit": KIT}}}}
	)
	var importer := StudioMaps.new(root + "Data", root + "maps")
	importer.config_folder = root + "imported"
	importer.fonts_folder = root + "game/fonts/"
	importer.skins_folder = root + "game/skins/"
	importer.interface_folder = root + "game/interface/"
	importer.extras = StudioExtras.new(root + "extras.json")
	for import in 2:
		var path := importer.write_look()
		var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert_array(written["frames"]).is_equal(frames)
		assert_array((written["message_kits"] as Dictionary).keys()).is_equal(["kit"])
		assert_str(str(written["skins_folder"])).is_equal(root + "game/skins/")
		var talk: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(root + "imported/dialogue.json")
		)
		assert_array(talk["frames"]).is_equal(
			[{"style": "kit", "name": "Kit"}, {"style": "message", "name": "X/Y"}]
		)
