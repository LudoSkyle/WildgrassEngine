extends GdUnitTestSuite

# The box's fades (feature 4): the text and the windows beside the frame
# appear as a conversation opens it; the whole box goes as it ends.

## Never emitted: a jingle that never ends.
signal never_ends

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The kept box, its fades set, a first conversation over: the next one
## opens it again.
func _faded_box(fade_in: float, fade_out: float) -> WgMessageBox:
	_world.dialogue.say("One.")
	var box := _world.dialogue.box
	box.set_process(false)
	_world.dialogue.close()
	box.fade_in = fade_in
	box.fade_out = fade_out
	return box


func _alphas(box: WgMessageBox) -> Array[float]:
	var shown: Array[float] = []
	for path: String in ["Frame", "Frame/Margin/Text", "Speaker", "Portrait"]:
		shown.append((box.get_node(path) as CanvasItem).modulate.a)
	return shown


func test_the_text_and_the_windows_beside_the_frame_appear_the_frame_at_once() -> void:
	var box := _faded_box(0.2, 0.0)
	var portrait := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	_world.dialogue.say("Two.", {"speaker": "Malo", "portrait": portrait, "inset": portrait})
	box.set_process(false)
	assert_array(_alphas(box)).is_equal([1.0, 0.0, 0.0, 0.0])
	box.advance(0.05)
	assert_array(_alphas(box)).is_equal([1.0, 0.25, 0.25, 0.25])
	# The inset picture in the frame fades in with the text.
	assert_float((box.get_node("Inset") as CanvasItem).modulate.a).is_equal(0.25)
	box.advance(0.2)
	assert_array(_alphas(box)).is_equal([1.0, 1.0, 1.0, 1.0])
	# The next message of the conversation: shown at once.
	_press("ui_accept")
	_world.dialogue.say("Three.")
	assert_array(_alphas(box)).is_equal([1.0, 1.0, 1.0, 1.0])


## How much of `node` is drawn: its fade and every parent's, up to the box.
static func _drawn(box: WgMessageBox, path: String) -> float:
	var item := box.get_node(path) as CanvasItem
	var alpha := 1.0
	while item != null:
		alpha *= item.modulate.a
		item = null if item == box else item.get_parent() as CanvasItem
	return alpha


func test_the_choices_the_number_and_the_arrow_show_at_once() -> void:
	var box := _faded_box(0.2, 0.0)
	_world.dialogue.ask("Which?", ["Yes", "No"])
	box.set_process(false)
	box.advance(0.05)
	assert_float(_drawn(box, "Frame/Margin/Text")).is_equal(0.25)
	assert_array([_drawn(box, "Choices"), _drawn(box, "Waiting")]).is_equal([1.0, 1.0])
	_press("ui_accept")
	_world.dialogue.close()
	_world.dialogue.ask_number("How many?", {"max": 5})
	box.advance(0.05)
	assert_float(_drawn(box, "Frame/Margin/Text")).is_equal(0.25)
	assert_float(_drawn(box, "Number")).is_equal(1.0)


func test_every_portrait_fades_in_its_opacity_kept() -> void:
	var box := _faded_box(0.2, 0.0)
	var portrait := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	_world.dialogue.say(
		"Two.", {"portrait": [{"picture": portrait}, {"picture": portrait, "opacity": 51}]}
	)
	box.set_process(false)
	var second := box.get_node("Portrait2") as CanvasItem
	box.advance(0.05)
	assert_array([(box.get_node("Portrait") as CanvasItem).modulate.a, second.modulate.a]).is_equal(
		[0.25, 0.25]
	)
	box.advance(0.2)
	assert_float(second.modulate.a).is_equal(1.0)
	assert_float(second.self_modulate.a).is_equal_approx(0.2, 0.0001)


func test_without_fades_the_box_shows_and_goes_at_once() -> void:
	var box := _faded_box(0.0, 0.0)
	_world.dialogue.say("Two.", {"speaker": "Malo"})
	box.set_process(false)
	assert_array(_alphas(box)).is_equal([1.0, 1.0, 1.0, 1.0])
	box.advance(10.0)
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()


func test_the_box_goes_once_the_conversation_ends_the_player_waiting_meanwhile() -> void:
	var box := _faded_box(0.0, 0.1)
	var closed := [0]
	_world.dialogue.closed.connect(func() -> void: closed[0] += 1)
	var done := [false]
	var talk := func() -> void:
		await _world.dialogue.say("Two.")
		done[0] = true
	talk.call()
	box.set_process(false)
	box.advance(10.0)
	_press("ui_accept")
	await get_tree().process_frame
	# Read: `say()` returned; the box still on screen, going.
	assert_bool(done[0]).is_true()
	assert_array([_world.dialogue.is_open(), _world.screens.stack(), closed[0]]).is_equal(
		[true, [box], 0]
	)
	box.advance(0.025)
	assert_float(box.modulate.a).is_equal_approx(0.75, 0.0001)
	box.advance(0.1)
	assert_array([_world.dialogue.is_open(), _world.screens.stack(), closed[0]]).is_equal(
		[false, [], 1]
	)
	# Opened again, drawn.
	_world.dialogue.say("Three.")
	assert_float(box.modulate.a).is_equal(1.0)


func test_a_message_said_while_the_box_goes_brings_it_back_at_once() -> void:
	var box := _faded_box(0.2, 0.1)
	_world.dialogue.say("Two.")
	box.set_process(false)
	box.advance(10.0)
	_press("ui_accept")
	await get_tree().process_frame
	box.advance(0.05)
	_world.dialogue.say("Three.")
	assert_object(_world.dialogue.box).is_same(box)
	assert_float(box.modulate.a).is_equal(1.0)
	assert_array(_alphas(box)).is_equal([1.0, 1.0, 1.0, 1.0])
	box.advance(1.0)
	assert_bool(_world.dialogue.is_open()).is_true()


func test_a_box_closed_while_it_goes_closes_at_once() -> void:
	var box := _faded_box(0.0, 0.1)
	_world.dialogue.say("Two.")
	box.set_process(false)
	box.advance(10.0)
	_press("ui_accept")
	await get_tree().process_frame
	box.advance(0.05)
	_world.dialogue.close()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.screens.stack()).is_empty()
	# Opened again: drawn, and going no more.
	_world.dialogue.say("Three.")
	assert_float(box.modulate.a).is_equal(1.0)
	box.advance(1.0)
	assert_bool(_world.dialogue.is_open()).is_true()


func test_a_hold_asked_while_the_box_goes_holds_nothing_as_a_closed_box() -> void:
	var box := _faded_box(0.0, 0.1)
	_world.dialogue.say("Two.")
	box.set_process(false)
	box.advance(10.0)
	_press("ui_accept")
	await get_tree().process_frame
	# Asked between two conversations.
	_world.dialogue.hold_until(never_ends)
	var done := [false]
	var talk := func() -> void:
		await _world.dialogue.say("Three.")
		done[0] = true
	talk.call()
	box.advance(10.0)
	_press("ui_accept")
	assert_bool(done[0]).is_true()


func test_a_hold_asked_while_a_message_is_under_way_still_holds_it() -> void:
	var box := _faded_box(0.0, 0.1)
	var done := [false]
	var talk := func() -> void:
		await _world.dialogue.say("Two.")
		done[0] = true
	talk.call()
	box.set_process(false)
	_world.dialogue.hold_until(never_ends)
	box.advance(10.0)
	_press("ui_accept")
	assert_bool(done[0]).is_false()
