extends GdUnitTestSuite

# Options for the next message only (`next_message()`): a frame, a
# speaker's frame, `skip`.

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


func _box() -> WgMessageBox:
	var box := _world.dialogue.box
	box.set_process(false)
	return box


func _said(text: String, options := {}) -> Array:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say(text, options)
		done[0] = true
	say.call()
	return done


func _variations() -> Array[String]:
	return [
		String((_box().get_node("Frame") as Control).theme_type_variation),
		String((_box().get_node("Speaker") as Control).theme_type_variation),
	]


func test_the_next_message_s_options_add_up_win_over_its_own_and_go_with_it() -> void:
	_world.dialogue.style = "dark"
	_world.dialogue.next_message({"style": "sign"})
	_world.dialogue.next_message({"speaker_style": "gold"})
	_said("Mine.", {"speaker": "Alix", "style": "own"})
	assert_array(_variations()).is_equal(["MessageFrame_sign", "MessageSpeaker_gold"])
	_box().advance(10.0)
	_press("ui_accept")
	_said("Next.", {"speaker": "Alix", "skip": false})
	assert_array(_variations()).is_equal(["MessageFrame_dark", ""])
	assert_array(_world.logged).is_empty()


func test_the_next_options_are_kept_through_a_warp_and_dropped_by_a_battle() -> void:
	_world.dialogue.style = "dark"
	_world.dialogue.next_message({"style": "sign"})
	_world.maps.map_changed.emit(_world.maps.current)
	_said("After the warp.")
	assert_str(_variations()[0]).is_equal("MessageFrame_sign")
	_box().advance(10.0)
	_press("ui_accept")
	_world.dialogue.next_message({"style": "sign"})
	_world.screens.set_scene(&"battle", _world.sandbox.scene("plain.tscn", WgScreen))
	_world.screens.open(&"battle", {}).close()
	_said("After the battle.")
	assert_str(_variations()[0]).is_equal("MessageFrame_dark")


func test_a_skipped_message_goes_on_once_written_without_the_key_or_its_arrow() -> void:
	_world.dialogue.letters_per_second = 100.0
	_world.dialogue.next_message({"skip": true})
	var done := _said("Got it![pause=0.5]")
	_box().advance(0.3)
	assert_bool(done[0]).is_false()
	_box().advance(0.3)
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITTEN)
	assert_bool((_box().get_node("Waiting") as CanvasItem).visible).is_false()
	assert_bool(done[0]).is_false()
	_box().advance(0.0)
	assert_bool(done[0]).is_true()
	var after := _said("Read me.")
	_box().advance(10.0)
	_box().advance(10.0)
	assert_bool(after[0]).is_false()
	assert_bool((_box().get_node("Waiting") as CanvasItem).visible).is_true()


func test_a_skipped_message_goes_on_while_held_and_leaves_no_hold_behind() -> void:
	_world.dialogue.next_message({"skip": true})
	var done := _said("Got it!")
	_world.dialogue.hold_until(never_ends)
	_box().advance(10.0)
	_box().advance(0.0)
	assert_bool(done[0]).is_true()
	var after := _said("Read me.")
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(after[0]).is_true()


func test_a_skipped_message_waits_for_the_key_between_its_pages() -> void:
	_world.dialogue.next_message({"skip": true})
	var done := _said("One.[page]Two.")
	_box().advance(10.0)
	_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.PAGE_WRITTEN)
	_press("ui_accept")
	for _step in 3:
		_box().advance(10.0)
	_box().advance(0.0)
	assert_bool(done[0]).is_true()


func test_a_question_takes_the_next_options_and_still_waits_for_its_answer() -> void:
	_world.dialogue.next_message({"skip": true, "style": "sign"})
	var answer := [-2]
	var ask := func() -> void: answer[0] = await _world.dialogue.ask("Which?", ["A", "B"])
	ask.call()
	_box().advance(10.0)
	_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.CHOOSING)
	assert_array(_variations()).contains(["MessageFrame_sign"])
	_press("ui_accept")
	assert_int(answer[0]).is_equal(0)
	var after := _said("Read me.")
	_box().advance(10.0)
	_box().advance(10.0)
	assert_bool(after[0]).is_false()
