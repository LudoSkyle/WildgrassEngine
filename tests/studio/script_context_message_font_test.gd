extends GdUnitTestSuite

# Studio's `apply_message_font(5)` and `reset_message_font` (doc 27, step
# 21): the lists' messages written in a font of the look until reset, the
# events' `message_font`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioScene := preload("res://addons/wildgrass/studio/studio_scene.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _say(text: String) -> WgEventSay:
	var said := WgEventSay.new()
	said.text = text
	return said


func _script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


func _advance(frames := 3) -> void:
	for _frame in frames:
		_world.events.advance(1.0 / 60.0)


## The message shown and its font, once written.
func _shown() -> Array:
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	return [box.shown_text(), (box.get(&"_options") as Dictionary).get("font", "")]


## Runs `commands` as an event's list; each message shown, read with the key.
func _messages(commands: Array[WgEventCommand], count: int) -> Array:
	var event := _world.event_at(Vector2i(5, 5), 1)
	event.pages[0].commands.assign(commands)
	_world.events.start(event)
	var shown: Array = []
	for _message in count:
		_advance()
		shown.append(_shown())
		_world.press("ui_accept")
	_advance()
	return shown


func test_the_font_holds_for_the_next_messages_until_reset() -> void:
	var shown := _messages(
		[
			_script("apply_message_font(5)"),
			_say("One."),
			_say("Two."),
			_script("reset_message_font()"),
			_say("Three."),
		],
		3
	)
	assert_array(shown).is_equal([["One.", "5"], ["Two.", "5"], ["Three.", ""]])


func test_the_window_s_font_given_again_is_the_last_reset_alone_changes_nothing() -> void:
	await _world.run_script("scene.message_window.apply_font(5)")
	await _world.run_script("scene.message_window.apply_font(20)")
	assert_str(_world.events.message_font).is_equal("20")
	await _world.run_script("scene.message_window.reset_font()")
	assert_str(_world.events.message_font).is_empty()
	await _world.run_script("reset_message_font()")
	assert_str(_world.events.message_font).is_empty()
	assert_array(_world.logged).is_empty()
	# With no events, nothing to change: nothing kept, nothing said.
	var alone := StudioScene.MessageWindow.new(null)
	alone.apply_font(5)
	alone.reset_font()


func test_a_question_in_between_is_written_in_the_font() -> void:
	await _world.run_script("apply_message_font(5)")
	var answer := [-2]
	var ask := func() -> void:
		answer[0] = await _world.dialogue.ask("Which?", ["A", "B"], _world.events.message_options())
	ask.call()
	assert_array(_shown()).is_equal(["Which?", "5"])
	_world.press("ui_accept")
	assert_int(answer[0]).is_equal(0)


func test_a_new_game_or_a_game_loaded_drops_the_font() -> void:
	await _world.run_script("apply_message_font(5)")
	_world.events.stop_all()
	assert_str(_world.events.message_font).is_empty()
	assert_bool(_world.events.message_options().has("font")).is_false()
