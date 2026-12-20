extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _gifts: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_gifts = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: _gifts.append("%s %d" % [id, count])
	)
	for entry: Array in [[&"potion", &"medicine", true], [&"bell", &"key_items", false]]:
		var item := WgItem.new()
		item.id = entry[0]
		item.pocket = entry[1]
		item.consumed = entry[2]
		item.icon = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _box() -> WgMessageBox:
	var box := _world.dialogue.box
	box.set_process(false)
	return box


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _reveal() -> WgItemReveal:
	var top := _world.screens.top()
	return top as WgItemReveal


func test_give_puts_items_in_the_bag_where_writing_reaches_it_in_the_game_s_voice() -> void:
	_world.dialogue.say("Here.[give=potion*3] Enjoy!", {"speaker": "Alix"})
	assert_bool((_box().get_node("Speaker") as Control).visible).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	_box().advance(10.0)
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_array(_gifts).is_equal(["potion 3"])
	assert_object(_reveal()).is_null()


func test_a_gift_that_does_not_fit_is_logged_and_the_message_goes_on() -> void:
	_world.bag.add(&"bell")
	_world.dialogue.say("Take it.[give=bell]")
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Take it.")
	assert_array(_gifts).is_empty()
	assert_array(_world.logged).is_equal(["WARN bell x1 does not fit in the bag"])


func test_take_removes_items_or_nothing_when_there_are_fewer() -> void:
	_world.bag.add(&"potion", 2)
	_world.dialogue.say("[take=potion]One.[take=potion*5]")
	_box().advance(10.0)
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_array(_world.logged).is_equal(["WARN cannot take potion x5: there are 1"])


func test_an_item_of_a_reveal_pocket_shows_while_written_then_goes_on_by_itself() -> void:
	var done := [false]
	var talk := func() -> void:
		await _world.dialogue.say("[give=bell]You got the Bell!")
		done[0] = true
	talk.call()
	assert_object(_reveal()).is_not_null()
	assert_object((_reveal().get_node("Panel/Icon") as TextureRect).texture).is_same(
		_world.items.item(&"bell").icon
	)
	_press("ui_accept")
	assert_str(_box().shown_text()).is_equal("You got the Bell!")
	_press("ui_accept")
	_box().advance(0.9)
	assert_bool(done[0]).is_false()
	_box().advance(0.2)
	assert_bool(done[0]).is_true()
	assert_object(_reveal()).is_null()


func test_a_click_anywhere_on_a_reveal_is_its_message_s_confirm_key_its_wait_kept() -> void:
	var done := [false]
	var talk := func() -> void:
		await _world.dialogue.say("[give=bell]You got the Bell!")
		done[0] = true
	talk.call()
	_world.screens.advance(1.0)
	var pointer := _reveal().get_node("Pointer") as Control
	assert_that(pointer.get_rect()).is_equal(Rect2(Vector2.ZERO, _reveal().size))
	Mouse.press_on(pointer, Vector2(5, 5))
	assert_str(_box().shown_text()).is_equal("You got the Bell!")
	Mouse.press_on(pointer, Vector2(5, 5))
	_box().advance(0.9)
	assert_bool(done[0]).is_false()
	_box().advance(0.2)
	assert_bool(done[0]).is_true()


func test_over_a_reveal_the_wheel_and_the_right_button_are_its_message_s_keys() -> void:
	var answer := [-2]
	var ask := func() -> void:
		answer[0] = await _world.dialogue.ask("[reveal=bell]Ring it?", ["Yes", "No"])
	ask.call()
	_box().advance(10.0)
	_world.screens.advance(1.0)
	var pointer := _reveal().get_node("Pointer") as Control
	_key(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(_box()._selected).is_equal(1)
	_key(MOUSE_BUTTON_WHEEL_UP)
	assert_int(_box()._selected).is_equal(0)
	Mouse.press_on(pointer, Vector2(5, 5))
	assert_int(answer[0]).is_equal(0)


func test_a_reveal_closes_with_its_dialogue() -> void:
	_world.dialogue.say("[give=bell]You got the Bell!")
	var shown := _reveal()
	_world.dialogue.close()
	assert_bool(shown.is_closed()).is_true()


# A script asks to show an item without giving it; one not known is logged.
func test_the_reveal_tag_shows_an_item_without_giving_it() -> void:
	_world.dialogue.say("[reveal=potion]A potion.")
	assert_object(_reveal()).is_not_null()
	assert_object(_reveal().item).is_same(_world.items.item(&"potion"))
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_array(_gifts).is_empty()
	_world.dialogue.close()
	_world.dialogue.say("[reveal=nothing]Nothing.")
	assert_object(_reveal()).is_null()
	assert_array(_world.logged).is_equal(["WARN cannot reveal 'nothing': no such item"])


# Faded: it shows by degrees, closes at once for its message, its picture
# fading out after, then freed.
func test_a_fading_reveal_fades_in_and_out_then_goes() -> void:
	var shown := _world.screens.open(&"item_reveal", {"item": _world.items.item(&"bell")})
	var reveal := shown as WgItemReveal
	reveal.set_process(false)
	reveal.fade_seconds = 0.2
	reveal.modulate.a = 0.0
	reveal.advance(0.1)
	assert_float(reveal.modulate.a).is_equal_approx(0.5, 0.001)
	reveal.advance(0.2)
	assert_float(reveal.modulate.a).is_equal(1.0)
	reveal.close()
	assert_bool(reveal.is_closed()).is_true()
	assert_bool(reveal.is_queued_for_deletion()).is_false()
	# Fading, it lets the pointer through.
	var pointer := reveal.get_node("Pointer") as Control
	assert_int(pointer.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	reveal.advance(0.1)
	assert_float(reveal.modulate.a).is_equal_approx(0.5, 0.001)
	assert_bool(reveal.is_queued_for_deletion()).is_false()
	reveal.advance(0.1)
	assert_bool(reveal.is_queued_for_deletion()).is_true()


func test_the_bag_s_tags_keep_no_service_alive() -> void:
	var other := World.new(self)
	var bag_ref: WeakRef = weakref(other.bag)
	other.root.free()
	other.cleanup()
	other = null
	assert_object(bag_ref.get_ref()).is_null()


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
