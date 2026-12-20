extends GdUnitTestSuite

# Studio's pause menu (feature 27, step 2): the buttons, their icons and
# texts, the chosen one, the slides and the blur, the hooks, the pointer.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")


## Records the sounds the pointer plays.
class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


var _world: World
var _sounds: Sounds


func before_test() -> void:
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(folder)
	Image.create(126, 23, false, Image.FORMAT_RGBA8).save_png(folder + "menu_button.png")
	Image.create(46, 176, false, Image.FORMAT_RGBA8).save_png(folder + "menu_icons.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(&"menu", "res://addons/wildgrass/studio/look/studio_menu_screen.tscn")
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds
	_world.trainer.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)
	return event


## The menu opened, its buttons in place.
func _opened() -> WgStudioMenuScreen:
	var screen := _world.menu.open() as WgStudioMenuScreen
	_after(screen, 1.0)
	return screen


## `seconds` of frames on the screen, a slide started on its first frame.
func _after(screen: WgStudioMenuScreen, seconds: float) -> void:
	if not screen._slide.is_empty() and not screen._slide["started"]:
		screen._process(0.0)
	screen._process(seconds)


func _button(screen: WgStudioMenuScreen, index: int) -> Control:
	return screen._buttons[index]


func _icon(screen: WgStudioMenuScreen, index: int) -> TextureRect:
	return _button(screen, index).get_node("Icon") as TextureRect


## An icon's cell in `menu_icons.png`, and its angle counter-clockwise.
func _icon_state(screen: WgStudioMenuScreen, index: int) -> Array:
	var icon := _icon(screen, index)
	return [(icon.texture as AtlasTexture).region.position, snappedf(-icon.rotation_degrees, 0.001)]


func test_a_button_per_entry_down_the_right_edge_its_icon_s_row_and_its_text() -> void:
	var screen := _opened()
	var places: Array[Vector2] = []
	var rows: Array[int] = []
	var words: Array[String] = []
	for index in screen._buttons.size():
		places.append(_button(screen, index).position)
		rows.append(int(_button(screen, index).get_node("Icon").get_meta(&"row")))
		words.append((_button(screen, index).get_node("Text") as Label).text)
	# The first is chosen: 6 pixels to the left.
	assert_array(places).is_equal(
		[Vector2(186, 16), Vector2(192, 40), Vector2(192, 64), Vector2(192, 88)]
	)
	assert_array(rows).is_equal([2, 4, 5, 6])
	assert_array(words).is_equal(["Bag", "Options", "Save", "Exit"])
	# A capital 7 pixels below the button's top, measured on Studio's screen.
	assert_that((_button(screen, 0).get_node("Text") as Label).position).is_equal(Vector2(40, 6))
	assert_int((_button(screen, 0).get_node("Text") as Label).get_child_count()).is_equal(2)


func test_a_girl_s_bag_the_trainer_card_s_name_and_an_entry_without_an_icon() -> void:
	_world.trainer.girl = true
	_world.trainer.girl_name = "Lyra"
	_world.menu.add_entry(&"trainer_card", "Card", func() -> bool: return false, "", &"options")
	_world.menu.add_entry(&"debug", "Debug", func() -> bool: return false)
	var screen := _opened()
	assert_int(int(_button(screen, 0).get_node("Icon").get_meta(&"row"))).is_equal(7)
	assert_int(int(_button(screen, 1).get_node("Icon").get_meta(&"row"))).is_equal(3)
	assert_str((_button(screen, 1).get_node("Text") as Label).text).is_equal("Lyra")
	assert_object(_button(screen, 4).get_node_or_null("Icon")).is_null()
	assert_str((_button(screen, 4).get_node("Text") as Label).text).is_equal("Debug")
	# Shown again with the same entries: the same buttons, their words new.
	var card := _button(screen, 1)
	_world.trainer.girl_name = "Kris"
	screen.refresh()
	assert_object(_button(screen, 1)).is_same(card)
	(
		assert_array(
			[(card.get_node("Text") as Label).text, (card.get_node("Text/Shadow10") as Label).text]
		)
		. is_equal(["Kris", "Kris"])
	)


func test_opening_slides_the_buttons_in_on_whole_pixels_with_the_blur_then_marks_the_chosen(
) -> void:
	var screen := _world.menu.open() as WgStudioMenuScreen
	(
		assert_array([screen.offset, screen.blur, screen.chosen, _button(screen, 0).position.x])
		. is_equal([150, 0.0, -1, 342.0])
	)
	_after(screen, 0.1)
	assert_array([screen.offset, screen.blur, screen.chosen]).is_equal([90, 0.4, -1])
	# Keys wait, taken without a sound.
	assert_bool(_press("ui_down").has_meta(&"quiet")).is_true()
	_after(screen, 0.2)
	assert_array([screen.offset, screen.blur, screen.chosen, screen.selected()]).is_equal(
		[0, 1.0, 0, &"bag"]
	)
	assert_float(_button(screen, 0).position.x).is_equal(186.0)


func test_a_slide_starts_on_the_first_frame_that_shows_it_the_opening_s_time_not_counted() -> void:
	var screen := _world.menu.open() as WgStudioMenuScreen
	screen._process(0.5)
	assert_array([screen.offset, screen.blur]).is_equal([150, 0.0])
	screen._process(0.1)
	assert_array([screen.offset, screen.blur]).is_equal([90, 0.4])


func test_a_slide_truncates_to_whole_pixels_as_studio_does() -> void:
	(
		assert_array(
			[
				WgStudioMenuScreen.slide_offset(150, 0, 1.0 / 3.0),
				WgStudioMenuScreen.slide_offset(0, 150, 0.333),
				WgStudioMenuScreen.slide_offset(150, 0, 1.0)
			]
		)
		. is_equal([100, 49, 0])
	)


func test_the_chosen_icon_swings_from_15_degrees_to_minus_15_and_back_each_second() -> void:
	var angles: Array[float] = []
	for seconds: float in [0.0, 0.25, 0.45, 0.5, 0.75, 1.0, 1.125]:
		angles.append(snappedf(WgStudioMenuScreen.swing_angle(seconds), 0.001))
	assert_array(angles).is_equal([15.0, 0.0, -12.0, -15.0, 0.0, 15.0, 7.5])


func test_moving_marks_the_next_its_icon_in_colour_swinging_anew_the_left_one_grey_and_upright(
) -> void:
	var screen := _opened()
	_after(screen, 0.3)
	assert_array(_icon_state(screen, 0)).is_equal(
		[Vector2(23, 44), snappedf(WgStudioMenuScreen.swing_angle(0.3), 0.001)]
	)
	_press("ui_down")
	(
		assert_array(
			[
				screen.chosen,
				screen.swing_time,
				_button(screen, 0).position.x,
				_button(screen, 1).position.x
			]
		)
		. is_equal([1, 0.0, 192.0, 186.0])
	)
	assert_array(_icon_state(screen, 0)).is_equal([Vector2(0, 44), 0.0])
	assert_array(_icon_state(screen, 1)).is_equal([Vector2(23, 88), 15.0])
	# Turned about its centre, where Studio's stands in its button.
	(
		assert_array(
			[_icon(screen, 1).position, _icon(screen, 1).pivot_offset, _icon(screen, 1).size]
		)
		. is_equal([Vector2(12, 0), Vector2(11, 11), Vector2(23, 22)])
	)


func test_cancel_slides_out_with_the_blur_without_a_sound_then_closes() -> void:
	var screen := _opened()
	assert_bool(_press("ui_cancel").has_meta(&"quiet")).is_true()
	assert_array([screen.is_closed(), screen.chosen, _button(screen, 0).position.x]).is_equal(
		[false, -1, 192.0]
	)
	_after(screen, 0.125)
	assert_array([screen.offset, screen.blur]).is_equal([75, 0.5])
	_after(screen, 0.125)
	assert_bool(screen.is_closed()).is_true()


func test_an_entry_s_screen_opens_once_the_menu_has_left_and_the_menu_slides_back_after_it(
) -> void:
	var screen := _opened()
	var first := _button(screen, 0)
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(screen)
	_after(screen, 0.25)
	assert_str(_world.screens.top().screen_name).is_equal("bag")
	assert_bool(screen.visible).is_false()
	_press("ui_cancel")
	# Back: chosen at once, sliding in.
	assert_array([screen.visible, screen.chosen, screen.offset, screen.is_busy()]).is_equal(
		[true, 0, 150, true]
	)
	assert_float(_button(screen, 0).position.x).is_equal(336.0)
	_after(screen, 0.25)
	assert_array([screen.offset, screen.blur, screen.is_busy()]).is_equal([0, 1.0, false])
	# The same buttons, back.
	assert_object(_button(screen, 0)).is_same(first)


func test_an_entry_s_screen_crossfading_goes_back_in_8_ticks_then_the_menu_slides_in() -> void:
	var screen := _opened()
	_press("ui_accept")
	_after(screen, 0.25)
	var bag := _world.screens.top()
	# Over the menu gone its own way: at once.
	assert_bool(_world.screens.is_crossfading()).is_false()
	bag.crossfade = 16.0 / 60.0
	_press("ui_cancel")
	for _tick in 7:
		_world.screens.advance(1.0 / 60.0)
	assert_array([_world.screens.top() == bag, screen.visible]).is_equal([true, false])
	_world.screens.advance(1.0 / 60.0)
	assert_array([_world.screens.top() == screen, screen.visible, screen.offset]).is_equal(
		[true, true, 150]
	)


func test_studio_s_screens_crossfade_in_16_ticks_its_menu_takes_them_back_in_8() -> void:
	var crossfades: Array[float] = []
	for script: GDScript in [
		WgStudioBagScreen,
		WgStudioMoveTeachingScreen,
		WgStudioMoveReminderScreen,
		WgStudioNamingScreen,
		WgStudioOptionsScreen,
		WgStudioPartyScreen,
		WgStudioPokedexScreen,
		WgStudioSaveScreen,
		WgStudioSaveSlotsScreen,
		WgStudioSummaryScreen,
		WgStudioTrainerCardScreen,
		WgStudioShopScreen,
		WgStudioShortcutsScreen,
		WgStudioBattleScreen,
		# The town map's; from the Pokédex, none (SSC-133).
		WgStudioWorldMapScreen,
		WgStudioEvolutionScreen,
		WgStudioHatchingScreen,
		# The mining game's: the reference's opens behind its own curtain.
		WgStudioMiningScreen,
		# Not the reference's own screens: a window and a page of the list's.
		WgStudioLevelUpScreen,
		WgStudioPokedexEntryScreen,
		WgStudioMenuScreen,
	]:
		var made := script.new() as WgScreen
		crossfades.append(snappedf(made.crossfade * 60.0, 0.001))
		made.free()
	assert_array(crossfades).is_equal(
		[
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			16.0,
			0.0,
			0.0,
			0.0,
			0.0
		]
	)
	var menu := WgStudioMenuScreen.new()
	assert_float(menu.crossfade_back * 60.0).is_equal_approx(8.0, 0.001)
	menu.free()


func test_an_entry_opening_two_screens_leaves_once_the_second_opening_at_once() -> void:
	_world.menu.add_entry(
		&"twice",
		"Twice",
		func() -> bool:
			await _world.menu.show_screen(&"bag")
			await _world.menu.show_screen(&"bag")
			return false,
		"",
		&"bag"
	)
	var screen := _opened()
	_press("ui_accept")
	_after(screen, 0.25)
	var first := _world.screens.top()
	_press("ui_cancel")
	assert_object(_world.screens.top()).is_not_same(first)
	assert_str(_world.screens.top().screen_name).is_equal("bag")
	_press("ui_cancel")
	assert_object(_world.screens.top()).is_same(screen)


func test_an_entry_ending_the_menu_takes_its_screen_into_the_map_in_8_ticks_no_slide() -> void:
	_world.menu.add_entry(
		&"saved",
		"Saved",
		func() -> bool:
			await _world.menu.show_screen(&"bag")
			return true,
		"",
		&"bag"
	)
	var screen := _opened()
	_press("ui_accept")
	_after(screen, 0.25)
	var bag := _world.screens.top()
	bag.crossfade = 16.0 / 60.0
	_press("ui_cancel")
	for _tick in 7:
		_world.screens.advance(1.0 / 60.0)
	assert_array([_world.screens.top() == bag, screen.is_closed()]).is_equal([true, false])
	_world.screens.advance(1.0 / 60.0)
	# The menu gone with the bag, without sliding back in.
	assert_array([screen.is_closed(), screen.visible, _world.screens.stack().is_empty()]).is_equal(
		[true, false, true]
	)


func test_an_entry_that_ends_the_menu_closes_it_at_once_exit_leaves_first() -> void:
	_world.menu.add_entry(&"done", "Done", func() -> bool: return true, "", &"bag")
	var screen := _opened()
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	screen = _opened()
	_press("ui_up")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_after(screen, 0.25)
	assert_bool(screen.is_closed()).is_true()


func test_the_pointer_chooses_and_a_click_runs_once_the_slide_is_over() -> void:
	var screen := _world.menu.open() as WgStudioMenuScreen
	screen.point_at(1)
	assert_str(screen.selected()).is_equal("bag")
	_after(screen, 0.25)
	screen.point_at(1)
	assert_array([screen.selected(), screen.chosen]).is_equal([&"options", 1])
	screen.point_at(1)
	assert_array(_sounds.played).is_equal([&"cursor"])
	screen.click_on(3)
	assert_array(_sounds.played).is_equal([&"cursor", &"confirm"])
	assert_str(screen.selected()).is_equal("exit")
	_after(screen, 0.25)
	assert_bool(screen.is_closed()).is_true()


func test_the_mouse_reaches_the_buttons_through_their_pictures() -> void:
	var screen := _opened()
	Mouse.move_onto(_button(screen, 2))
	assert_str(screen.selected()).is_equal("save")
	Mouse.press_on(_button(screen, 3))
	assert_str(screen.selected()).is_equal("exit")
	_after(screen, 0.25)
	assert_bool(screen.is_closed()).is_true()


func test_its_blur_covers_the_game_its_opacity_in_whole_steps() -> void:
	var screen := _world.menu.open() as WgStudioMenuScreen
	screen.size = Vector2(256, 192)
	# 0.12 of the way: 30.6 of 255, drawn 30.
	_after(screen, 0.03)
	var blur := screen.get_node("Blur") as ColorRect
	assert_float(blur.color.a).is_equal_approx(30.0 / 255.0, 0.0001)
	# Over the whole game.
	assert_that(blur.get_rect()).is_equal(Rect2(0, 0, 256, 192))
	assert_that((blur.material as ShaderMaterial).get_shader_parameter(&"game_size")).is_equal(
		Vector2(256, 192)
	)
