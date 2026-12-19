extends GdUnitTestSuite

# A message the key cannot pass on yet (held by a jingle, locked, waiting
# for a tag) shows no marker, and the key pressed meanwhile is taken
# without a sound (feature 4).

## Emitted by the test: the jingle holding the message ends.
signal jingle_done
## Emitted by the test: the tag writing waits for is done.
signal tag_done

const World := preload("res://tests/support/walking_world.gd")

var _world: World
## Each key the screens took: true if taken quietly.
var _quiet: Array[bool] = []


func before_test() -> void:
	_world = World.new(self)
	_quiet.clear()
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: _quiet.append(event.has_meta(&"quiet"))
	)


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


func _marker() -> bool:
	return (_box().get_node("Waiting") as CanvasItem).visible


func _said(text: String, options := {}) -> Array:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say(text, options)
		done[0] = true
	say.call()
	return done


func test_a_held_message_shows_its_marker_and_takes_the_key_once_the_hold_ends() -> void:
	_world.dialogue.letters_per_second = 10.0
	var done := _said("Got it!")
	_world.dialogue.hold_until(jingle_done)
	# The key still finishes writing it, with its sound.
	_press("ui_accept")
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITTEN)
	assert_bool(_marker()).is_false()
	_press("ui_accept")
	assert_bool(done[0]).is_false()
	assert_array(_quiet).is_equal([false, true])
	jingle_done.emit()
	assert_bool(_marker()).is_true()
	_press("ui_accept")
	assert_bool(done[0]).is_true()
	assert_array(_quiet).is_equal([false, true, false])


func test_a_held_message_s_page_and_wait_tag_show_no_marker_until_the_hold_ends() -> void:
	var done := _said("One.[page]Two.[wait]Three.")
	_world.dialogue.hold_until(jingle_done)
	_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.PAGE_WRITTEN)
	assert_bool(_marker()).is_false()
	_press("ui_accept")
	assert_int(_box().state).is_equal(WgMessageBox.State.PAGE_WRITTEN)
	jingle_done.emit()
	assert_bool(_marker()).is_true()
	_press("ui_accept")
	assert_bool(_marker()).is_false()
	_world.dialogue.hold_until(jingle_done)
	for _step in 3:
		_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.WAITING_KEY)
	assert_bool(_marker()).is_false()
	jingle_done.emit()
	assert_bool(_marker()).is_true()
	_press("ui_accept")
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(done[0]).is_true()
	assert_array(_quiet).is_equal([true, false, false, false])


func test_a_message_going_on_by_itself_shows_no_marker_yet_the_key_still_takes_it() -> void:
	var done := _said("Saving…", {"auto": 1.0})
	_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITTEN)
	assert_bool(_marker()).is_false()
	_press("ui_accept")
	assert_bool(done[0]).is_true()
	assert_array(_quiet).is_equal([false])


func test_a_locked_message_shows_no_marker_and_its_key_is_quiet() -> void:
	var done := _said("Saving…", {"locked": true})
	_box().advance(10.0)
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITTEN)
	assert_bool(_marker()).is_false()
	_press("ui_accept")
	assert_bool(done[0]).is_false()
	assert_array(_quiet).is_equal([true])
	_world.dialogue.close()
	assert_bool(done[0]).is_true()


func test_writing_waiting_for_a_tag_takes_the_key_quietly() -> void:
	_world.dialogue.add_tag(&"knock", func(_value: String) -> Signal: return tag_done)
	var done := _said("Ho[knock]hum.")
	_box().advance(10.0)
	_press("ui_accept")
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITING)
	tag_done.emit()
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(done[0]).is_true()
	assert_array(_quiet).is_equal([true, false])


func test_a_held_box_closing_leaves_no_hold_behind() -> void:
	_said("Got it!")
	_world.dialogue.hold_until(jingle_done)
	_world.dialogue.close()
	jingle_done.emit()
	var done := _said("Next.")
	_box().advance(10.0)
	assert_bool(_marker()).is_true()
	_press("ui_accept")
	assert_bool(done[0]).is_true()
