extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return _world.screens.handle_input(event)


func _splash() -> WgSplashScreen:
	var texture := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var screen := _world.screens.open(&"splash", {"texture": texture}) as WgSplashScreen
	screen.set_process(false)
	return screen


func test_a_splash_fades_in_stays_fades_out_then_closes() -> void:
	var screen := _splash()
	var image := screen.get_node("Image") as TextureRect
	assert_object(image.texture).is_not_null()
	var seen: Array[float] = []
	for step: float in [0.0, 0.2, 0.2, 1.0, 0.2, 0.1]:
		screen.advance(step)
		seen.append(snappedf(image.modulate.a, 0.01))
	assert_array(seen).is_equal([0.0, 0.5, 1.0, 1.0, 0.5, 0.25])
	assert_bool(screen.is_closed()).is_false()
	screen.advance(0.1)
	assert_bool(screen.is_closed()).is_true()


func test_confirm_skips_a_splash_and_it_takes_every_other_key() -> void:
	var screen := _splash()
	assert_bool(_press("ui_down")).is_true()
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(screen.is_closed()).is_true()


func _choice() -> WgLanguageChoiceScreen:
	_world.sandbox.write_json(
		"config/language.json",
		{"choosable": ["en", "fr", "es"], "names": ["English", "Français", "Español"]}
	)
	_world.texts.language = "fr"
	var screen := (
		_world.screens.open(&"language_choice", {"languages": _world.texts.languages()})
		as WgLanguageChoiceScreen
	)
	return screen


func _pressed(screen: WgLanguageChoiceScreen) -> Array[String]:
	var shown: Array[String] = []
	for button: Node in screen.get_node("Panel/Margin/Languages").get_children():
		shown.append(
			("[%s]" if (button as Button).button_pressed else "%s") % (button as Button).text
		)
	return shown


func test_the_languages_show_by_their_names_from_the_current_one_and_go_round() -> void:
	var screen := _choice()
	assert_array(_pressed(screen)).is_equal(["English", "[Français]", "Español"])
	_press("ui_down")
	_press("ui_down")
	assert_array(_pressed(screen)).is_equal(["[English]", "Français", "Español"])
	_press("ui_up")
	assert_str(screen.selected()).is_equal("es")


func test_a_language_is_picked_with_confirm_and_cancel_does_nothing() -> void:
	var screen := _choice()
	var picked: Array[String] = []
	screen.chosen.connect(func(code: String) -> void: picked.append(code))
	assert_bool(_press("ui_cancel")).is_true()
	assert_bool(screen.is_closed()).is_false()
	_press("ui_up")
	_press("ui_accept")
	assert_array(picked).is_equal(["en"])
	assert_bool(screen.is_closed()).is_true()


func _language(screen: WgLanguageChoiceScreen, index: int) -> Button:
	return screen.get_node("Panel/Margin/Languages").get_child(index) as Button


func test_the_pointer_puts_the_cursor_on_a_language_and_a_click_picks_it() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var screen := _choice()
	_world.screens.advance(1.0)
	# The list laid out.
	await get_tree().process_frame
	var picked: Array[String] = []
	screen.chosen.connect(func(code: String) -> void: picked.append(code))
	Mouse.move_onto(_language(screen, 2))
	assert_array(_pressed(screen)).is_equal(["English", "Français", "[Español]"])
	assert_array(sounds.played).is_equal([&"cursor"])
	# Still on it: no second sound.
	Mouse.move_onto(_language(screen, 2), Vector2(3, 3))
	assert_array(sounds.played).is_equal([&"cursor"])
	# The wheel is up and down, the right button cancel, which does nothing.
	_key(MOUSE_BUTTON_WHEEL_UP)
	assert_str(screen.selected()).is_equal("fr")
	_key(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_false()
	Mouse.press_on(_language(screen, 0))
	assert_array(_pressed(screen)).is_equal(["[English]", "Français", "Español"])
	assert_array(picked).is_equal(["en"])
	assert_bool(screen.is_closed()).is_true()


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
