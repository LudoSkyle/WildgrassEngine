extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write_json(
		"config/dialogue.json",
		{"frames": [{"style": "", "name": "Plain"}, {"style": "gold", "name": "Gold"}]}
	)
	_world.sandbox.write_json(
		"config/language.json", {"choosable": ["en", "fr"], "names": ["English", "Français"]}
	)
	# A single volume, as a Studio project's order asks.
	_world.sandbox.write_json(
		"config/options.json", {"order": ["message_speed", "message_frame", "volume", "language"]}
	)
	_world.options.add_engine_options(_world.dialogue, _world.texts)


func after_test() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(bus, 0.0)
	AudioServer.set_bus_mute(bus, false)
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _open() -> WgOptionsScreen:
	return _world.screens.open(&"options") as WgOptionsScreen


## Presses `action`; the event, taken quietly or not.
func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)
	return event


func _rows(screen: WgOptionsScreen) -> Array:
	var shown := []
	for row: TreeItem in (screen.get_node("Box/List") as Tree).get_root().get_children():
		shown.append([row.get_text(0), row.get_text(1)])
	return shown


func _description(screen: WgOptionsScreen) -> String:
	return (screen.get_node("Box/Description") as Label).text


func test_each_option_shows_its_name_and_value_and_the_description_follows_the_cursor() -> void:
	var screen := _open()
	assert_array(_rows(screen)).is_equal(
		[
			["Text speed", "Normal"],
			["Message frame", "Plain"],
			["Volume", "100%"],
			["Language", "English"]
		]
	)
	(
		assert_float(
			(
				((screen.get_node("Panel") as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat)
				. bg_color
				. a
			)
		)
		. is_equal(1.0)
	)
	assert_str(_description(screen)).is_equal("Choose how fast messages are written.")
	assert_str((screen.get_node("Box/List") as Tree).get_selected().get_text(0)).is_equal(
		"Text speed"
	)
	_press("ui_up")
	assert_str(screen.selected()).is_equal("message_speed")
	_press("ui_down")
	_press("ui_down")
	_press("ui_down")
	_press("ui_down")
	assert_str(screen.selected()).is_equal("language")
	assert_str(_description(screen)).is_equal("Choose the language of the game.")
	assert_int((screen.get_node("Box/List") as Tree).get_column_width(1)).is_equal(110)


func test_left_and_right_change_a_value_round_and_a_slider_stops_at_its_ends() -> void:
	var screen := _open()
	_press("ui_right")
	_press("ui_right")
	assert_int(_world.options.value(&"message_speed")).is_equal(1)
	assert_array(_rows(screen)[0]).is_equal(["Text speed", "Slow"])
	_press("ui_left")
	assert_int(_world.options.value(&"message_speed")).is_equal(3)
	_press("ui_down")
	_press("ui_down")
	_press("ui_right")
	assert_int(_world.options.value(&"volume")).is_equal(100)
	_press("ui_left")
	assert_int(_world.options.value(&"volume")).is_equal(99)
	assert_array(_rows(screen)[2]).is_equal(["Volume", "99%"])
	# Applied at once, written once as the screen closes.
	assert_bool(FileAccess.file_exists(_world.options.file_path)).is_false()
	var rows := (screen.get_node("Box/List") as Tree).get_root().get_children()
	for step in 99:
		_press("ui_left")
	assert_int(_world.options.value(&"volume")).is_equal(0)
	# Only the value of its row written again, the rows kept.
	assert_array((screen.get_node("Box/List") as Tree).get_root().get_children()).is_equal(rows)
	screen.close()
	var kept: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.options.file_path)
	)
	assert_array([int(kept["volume"]), int(kept["message_speed"])]).is_equal([0, 3])


func test_a_language_changed_writes_the_rows_again_in_it() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.options.text_speed", "Vitesse du texte")
	french.add_message("wg.options.normal", "Normale")
	TranslationServer.add_translation(french)
	var screen := _open()
	assert_array(_rows(screen)[0]).is_equal(["Text speed", "Normal"])
	_world.texts.language = "fr"
	assert_array(_rows(screen)[0]).is_equal(["Vitesse du texte", "Normale"])
	TranslationServer.remove_translation(french)
	_world.texts.language = "en"
	for step in 3:
		_press("ui_down")
	_press("ui_right")
	assert_str(_world.texts.language).is_equal("fr")
	assert_array(_rows(screen)[3]).is_equal(["Language", "Français"])


func test_confirm_on_the_frame_shows_a_message_in_it_and_cancel_closes() -> void:
	var screen := _open()
	_press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	_press("ui_down")
	_press("ui_right")
	_press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_true()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str(box.shown_text()).is_equal("This is how messages look.")
	assert_str(screen.frame_sample_text).is_equal("wg.options.frame_sample")
	assert_str((box.get_node("Frame") as Control).theme_type_variation).is_equal(
		"MessageFrame_gold"
	)
	_press("ui_accept")
	await get_tree().process_frame
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_the_menu_opens_it_and_comes_back() -> void:
	var menu := _world.menu.open() as WgMenuScreen
	_press("ui_down")
	_press("ui_accept")
	assert_str(_world.screens.top().screen_name).is_equal("options")
	_press("ui_cancel")
	assert_object(_world.screens.top()).is_same(menu)


func test_opened_alone_it_uses_the_engine_s_services() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_str(engine.screens.scene_path(&"options")).is_equal(
		"res://addons/wildgrass/options/options_screen.tscn"
	)
	var screen := engine.screens.open(&"options") as WgOptionsScreen
	assert_object(screen.options).is_same(engine.options)
	assert_object(screen.texts).is_same(engine.texts)
	screen.close()


func test_with_no_sample_text_confirm_on_the_frame_says_the_frame_s_name() -> void:
	var screen := _open()
	screen.frame_sample_text = ""
	_press("ui_down")
	_press("ui_right")
	_press("ui_accept")
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str(box.shown_text()).is_equal("Gold")


func test_a_key_that_changes_nothing_makes_no_sound_and_a_value_at_its_end_buzzes() -> void:
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = audio
	_open()
	assert_bool(_press("ui_up").has_meta(&"quiet")).is_true()
	assert_bool(_press("ui_down").has_meta(&"quiet")).is_false()
	# Confirm does nothing but on the frame.
	assert_bool(_press("ui_accept").has_meta(&"quiet")).is_false()
	_world.dialogue.close()
	_press("ui_down")
	assert_bool(_press("ui_accept").has_meta(&"quiet")).is_true()
	# The volume at 100: right cannot go further.
	assert_array(audio.played).is_empty()
	assert_bool(_press("ui_right").has_meta(&"quiet")).is_true()
	assert_array(audio.played).is_equal(["play buzzer"])
	assert_bool(_press("ui_left").has_meta(&"quiet")).is_false()
	_press("ui_down")
	assert_bool(_press("ui_down").has_meta(&"quiet")).is_true()
	assert_array(audio.played).is_equal(["play buzzer"])


func test_the_volume_goes_by_one() -> void:
	_world.options.add_volume_options({})
	for volume: StringName in [&"volume", &"music_volume", &"effects_volume", &"cries_volume"]:
		assert_array(_world.options.values_of(volume)).is_equal(range(0, 101))


## The audio service, what the screen asks of it recorded instead of played.
class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func play(role: StringName) -> void:
		played.append("play %s" % role)


func test_an_entry_opens_its_screen_and_shows_no_value() -> void:
	_world.options.config().order = ["message_speed", "controls"]
	_world.controls.add_option()
	var screen := _open()
	assert_array(_rows(screen)).is_equal([["Text speed", "Normal"], ["Controls", ""]])
	_press("ui_down")
	assert_str(_description(screen)).is_equal("Change the keys and the buttons.")
	# Left and right change nothing, quietly.
	assert_bool(_press("ui_right").has_meta(&"quiet")).is_true()
	assert_array(_rows(screen)[1]).is_equal(["Controls", ""])
	_press("ui_accept")
	assert_object(_world.screens.top()).is_instanceof(WgControlsScreen)
	_world.screens.top().close()
	assert_object(_world.screens.top()).is_same(screen)


func test_what_is_stored_beside_the_options_is_written_and_read_again() -> void:
	_world.options.store("controls", {"ui_accept": {"keys": [], "pad": null}})
	_world.options.write()
	_world.options.store("controls", null)
	assert_object(_world.options.stored("controls")).is_null()
	_world.options.write()
	# Taken away, not written as null.
	assert_str(FileAccess.get_file_as_string(_world.options.file_path)).not_contains("controls")
	_world.options.store("controls", {"x": "y"})
	_world.options.write()
	_world.options.read()
	assert_dict(_world.options.stored("controls")).is_equal({"x": "y"})
	assert_bool(_world.options.opens(&"message_speed").is_empty()).is_true()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func _row_point(screen: WgOptionsScreen, at: int) -> Vector2:
	var tree := screen.get_node("Box/List") as Tree
	return tree.get_item_area_rect(tree.get_root().get_child(at)).get_center()


# Feature 45: the pointer moves the cursor, a click confirms as the key;
# the wheel and the right button are keys.
func test_the_pointer_moves_the_cursor_a_click_confirms_as_the_key() -> void:
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = audio
	var screen := _open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	Mouse.move_onto(tree, _row_point(screen, 2))
	assert_str(screen.selected()).is_equal("volume")
	assert_str(_description(screen)).is_equal(screen.description_of(&"volume"))
	Mouse.move_onto(tree, _row_point(screen, 2))
	assert_array(audio.played).is_equal(["play cursor"])
	# On an option that opens nothing, the cursor there, nothing more.
	Mouse.press_on(tree, _row_point(screen, 3))
	assert_str(screen.selected()).is_equal("language")
	assert_array(audio.played).is_equal(["play cursor"])
	assert_object(_world.screens.top()).is_same(screen)
	# On the frame, its sample.
	Mouse.press_on(tree, _row_point(screen, 1))
	assert_str(screen.selected()).is_equal("message_frame")
	assert_array(audio.played).is_equal(["play cursor", "play confirm"])
	assert_bool(_world.dialogue.is_busy()).is_true()
	_world.dialogue.close()
	assert_bool(_button(MOUSE_BUTTON_WHEEL_UP)).is_true()
	assert_str(screen.selected()).is_equal("message_speed")
	screen.point_at(4)
	screen.click_on(-1)
	assert_str(screen.selected()).is_equal("message_speed")
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()
