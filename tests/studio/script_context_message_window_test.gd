extends GdUnitTestSuite

# Studio's `$scene.message_window` (doc 27, step 14): a script dresses the
# next message alone, its frame, its speaker's, its place, its going on.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioScene := preload("res://addons/wildgrass/studio/studio_scene.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _said(text: String, options := {}) -> Array:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say(text, options)
		done[0] = true
	say.call()
	return done


## The options of the message shown, once written.
func _shown() -> Array:
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var options: Dictionary = box.get(&"_options")
	return [
		box.shown_text(),
		options.get("style", ""),
		options.get("speaker_style", ""),
		options.get("place", ""),
	]


func test_a_script_s_window_dresses_the_next_message_alone() -> void:
	await _world.run_script(
		(
			'scene.message_window.windowskin_overwrite = "m_18"\n'
			+ 'scene.message_window.nameskin_overwrite = "m_2"\n'
			+ 'scene.message_window.position_overwrite = &"top"'
		)
	)
	_said("Got it!", {"speaker": "Alix"})
	assert_array(_shown()).is_equal(["Got it!", "m_18", "m_2", "top"])
	_world.press("ui_accept")
	_said("Next.", {"speaker": "Alix"})
	assert_array(_shown()).is_equal(["Next.", "", "", ""])


func test_auto_skip_goes_on_once_written_the_next_message_waits_again() -> void:
	await _world.run_script("scene.message_window.auto_skip = true")
	var done := _said("Got it!")
	_shown()
	_world.dialogue.box.advance(0.0)
	assert_bool(done[0]).is_true()
	var after := _said("Read me.")
	_shown()
	_world.dialogue.box.advance(10.0)
	assert_bool(after[0]).is_false()


func test_a_message_under_way_keeps_its_own_the_next_takes_the_script_s() -> void:
	_said("Mine.")
	_shown()
	await _world.run_script('scene.message_window.windowskin_overwrite = "m_21"')
	assert_array(_shown()).is_equal(["Mine.", "", "", ""])
	_world.press("ui_accept")
	_said("Next.")
	assert_array(_shown()).is_equal(["Next.", "m_21", "", ""])


func test_left_is_the_bottom_the_right_and_a_point_are_said_not_followed() -> void:
	await _world.run_script('scene.message_window.position_overwrite = &"left"')
	_said("Left.")
	assert_array(_shown()).is_equal(["Left.", "", "", "bottom"])
	_world.press("ui_accept")
	await _world.run_script(
		(
			'scene.message_window.position_overwrite = &"right"\n'
			+ "scene.message_window.position_overwrite = [4, 8]"
		)
	)
	_said("Right.")
	assert_array(_shown()).is_equal(["Right.", "", "", ""])
	assert_array(_world.logged_lines("a message's place right")).has_size(1)
	assert_array(_world.logged_lines("a message's place [4, 8]")).has_size(1)


func test_without_its_frame_the_window_s_skin_is_dropped_the_speaker_s_kept() -> void:
	_world.events.message_frame = false
	await _world.run_script(
		(
			'scene.message_window.windowskin_overwrite = "m_18"\n'
			+ 'scene.message_window.nameskin_overwrite = "m_2"'
		)
	)
	_said("Bare.", {"speaker": "Alix"})
	assert_array(_shown().slice(1, 3)).is_equal(["", "m_2"])


func test_with_no_dialogue_nothing_is_kept_for_a_later_message() -> void:
	var dialogue := _world.events.dialogue
	_world.events.dialogue = null
	await _world.run_script(
		'scene.message_window.windowskin_overwrite = "m_18"\nscene.message_window.auto_skip = true'
	)
	_world.events.dialogue = dialogue
	_said("Later.")
	assert_array(_shown()).is_equal(["Later.", "", "", ""])
	# With no events at all, as the reference with no scene: given, read
	# back, nothing else.
	var alone := StudioScene.MessageWindow.new(null)
	alone.windowskin_overwrite = "m_18"
	alone.position_overwrite = &"right"
	alone.auto_skip = true
	assert_array([alone.windowskin_overwrite, alone.auto_skip]).is_equal(["m_18", true])
