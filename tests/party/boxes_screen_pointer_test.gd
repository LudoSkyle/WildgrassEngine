extends GdUnitTestSuite

# The PC's box screen and the pointer (feature 45): real mouse events on
# its places, its name and its marks; the wheel and the right button as the
# engine gives them to the top screen.

const World := preload("res://tests/support/boxes_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const _BoxesPointer := preload("res://addons/wildgrass/party/boxes_pointer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func test_hover_puts_the_cursor_on_a_place_or_the_name_with_its_sound_once() -> void:
	_world.fill_party([&"pichu", &"eevee"])
	var sounds := _world.sounds()
	var screen := _world.open()
	await get_tree().process_frame
	Mouse.move_onto(_world.box_place(screen, 9))
	assert_str(_world.where(screen)).is_equal("box 9")
	Mouse.move_onto(_world.box_place(screen, 9))
	assert_array(sounds.played).is_equal([&"pc_on", &"cursor"])
	# Into the party, the way back is the row's end, as the keys keep it.
	Mouse.move_onto(_world.party_place(screen, 1))
	assert_str(_world.where(screen)).is_equal("party 1")
	_world.press("ui_left")
	_world.press("ui_left")
	assert_str(_world.where(screen)).is_equal("box 11")
	# Onto the name, the column kept for the way down.
	Mouse.move_onto(screen.get_node("Box/Name") as Control)
	assert_str(_world.where(screen)).is_equal("name")
	Mouse.move_onto(screen.get_node("Box/Name") as Control)
	_world.press("ui_down")
	assert_str(_world.where(screen)).is_equal("box 5")
	# The party's place of the same number is another place.
	Mouse.move_onto(_world.party_place(screen, 5))
	assert_str(_world.where(screen)).is_equal("party 5")
	assert_array(sounds.played).is_equal([&"pc_on", &"cursor", &"cursor", &"cursor", &"cursor"])


func test_a_click_confirms_where_it_lands_the_buzzer_alone_on_an_empty_place() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 4, &"ralts")
	var sounds := _world.sounds()
	var screen := _world.open()
	await get_tree().process_frame
	Mouse.press_on(_world.box_place(screen, 3))
	assert_str(_world.where(screen)).is_equal("box 3")
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	Mouse.press_on(_world.box_place(screen, 4))
	assert_str(_world.where(screen)).is_equal("box 4")
	_world.write()
	assert_array(_world.choices()).contains(["Move", "Release"])
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"confirm"])
	_world.press("ui_cancel")
	await _world.settle()
	Mouse.press_on(screen.get_node("Box/Name") as Control)
	assert_str(_world.where(screen)).is_equal("name")
	_world.write()
	assert_array(_world.choices()).contains(["Name", "Wallpaper"])


func test_the_wheel_changes_box_going_round_the_right_button_cancels() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 0, &"ralts")
	var screen := _world.open()
	await get_tree().process_frame
	var count := _world.boxes.count()
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_int(screen.box).is_equal(1)
	assert_int(_world.boxes.current).is_equal(1)
	_button(MOUSE_BUTTON_WHEEL_UP)
	_button(MOUSE_BUTTON_WHEEL_UP)
	assert_int(screen.box).is_equal(count - 1)
	assert_str(_world.where(screen)).is_equal("box 0")
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	# A Pokémon lifted: the right button puts it back, then closes.
	await _world.lift()
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE)
	_button(MOUSE_BUTTON_RIGHT)
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_bool(screen.is_closed()).is_false()
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()


func test_a_click_on_the_view_or_the_way_goes_to_the_next_as_their_keys() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	await get_tree().process_frame
	Mouse.press_on(screen.get_node("View") as Control)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.ITEM)
	Mouse.press_on(screen.get_node("Mode") as Control)
	assert_int(screen.mode).is_equal(WgBoxesScreen.Mode.QUICK)


func test_a_wallpaper_turns_with_the_wheel_a_click_keeps_it_the_right_button_puts_back() -> void:
	_world.fill_party([&"pichu"])
	_world.sandbox.write_json("config/boxes.json", {"wallpapers": 3})
	var sounds := _world.sounds()
	var screen := _world.open()
	await get_tree().process_frame
	_world.press("ui_up")
	await _world.choose("Wallpaper")
	_button(MOUSE_BUTTON_WHEEL_UP)
	assert_int(_world.boxes.wallpaper(0)).is_equal(3)
	assert_int(screen.box).is_equal(0)
	# Hovering, the view's mark: not while a wallpaper is chosen.
	Mouse.move_onto(_world.box_place(screen, 2))
	Mouse.press_on(screen.get_node("View") as Control)
	assert_str(_world.where(screen)).is_equal("name")
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	sounds.played.clear()
	Mouse.press_on(_world.box_place(screen, 2))
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_int(_world.boxes.wallpaper(0)).is_equal(3)
	assert_str(_world.where(screen)).is_equal("name")
	assert_array(sounds.played).is_equal([&"confirm"])
	await _world.choose("Wallpaper")
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(_world.boxes.wallpaper(0)).is_equal(1)
	_button(MOUSE_BUTTON_RIGHT)
	assert_int(_world.boxes.wallpaper(0)).is_equal(3)
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)


func test_nothing_is_read_while_the_screen_is_busy() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 4, &"ralts")
	var screen := _world.open()
	await get_tree().process_frame
	screen._busy = true
	_BoxesPointer.point_at(screen, true, 7)
	_BoxesPointer.point_at_name(screen)
	_BoxesPointer.click_on_name(screen)
	_BoxesPointer.click_on(screen, true, 4)
	_BoxesPointer.click_part(screen, screen._switch_view)
	assert_str(_world.where(screen)).is_equal("box 0")
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	screen._busy = false
	_BoxesPointer.click_on(screen, true, 4)
	assert_str(_world.where(screen)).is_equal("box 4")
