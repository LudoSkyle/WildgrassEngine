extends GdUnitTestSuite

# Studio's `$game_system.windowskin_name` (doc 27, step 17): the frame of
# the lists' messages until changed, the player's back with `nil`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioGameSystem := preload("res://addons/wildgrass/studio/studio_game_system.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.dialogue.style = "m_3"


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


## The message shown and its frame's style, once written.
func _shown() -> Array:
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	return [box.shown_text(), (box.get(&"_options") as Dictionary).get("style", "")]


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


func test_the_skin_holds_for_the_next_messages_until_nil_gives_the_player_s_back() -> void:
	var shown := _messages(
		[
			_script('game_system.windowskin_name = "m_22"'),
			_say("One."),
			_say("Two."),
			_script("game_system.windowskin_name = null"),
			_say("Three."),
		],
		3
	)
	assert_array(shown).is_equal([["One.", "m_22"], ["Two.", "m_22"], ["Three.", "m_3"]])
	# The player's own frame is left as it was.
	assert_str(_world.dialogue.style).is_equal("m_3")


func test_read_back_the_skin_else_the_player_s_frame() -> void:
	assert_bool(_world.holds('game_system.windowskin_name == "m_3"', null)).is_true()
	await _world.run_script('game_system.windowskin_name = "m_22"')
	assert_bool(_world.holds('game_system.windowskin_name == "m_22"', null)).is_true()
	await _world.run_script('game_system.windowskin_name = ""')
	assert_str(_world.events.message_style).is_empty()
	# With no events, as nothing to change: empty, nothing kept.
	var alone := StudioGameSystem.new(null)
	alone.windowskin_name = "m_22"
	assert_str(str(alone.windowskin_name)).is_empty()


func test_a_script_s_window_wins_for_one_message_then_the_skin_again() -> void:
	var shown := _messages(
		[
			_script('game_system.windowskin_name = "m_22"'),
			_script('scene.message_window.windowskin_overwrite = "m_21"'),
			_say("Mine."),
			_say("Again."),
		],
		2
	)
	assert_array(shown).is_equal([["Mine.", "m_21"], ["Again.", "m_22"]])


func test_a_message_without_its_frame_stays_bare() -> void:
	_world.events.message_frame = false
	await _world.run_script('game_system.windowskin_name = "m_22"')
	assert_str(_world.events.message_options()["style"]).is_equal("transparent")
	_world.events.message_frame = true
	assert_str(_world.events.message_options()["style"]).is_equal("m_22")


func test_a_question_in_between_takes_the_skin() -> void:
	await _world.run_script('game_system.windowskin_name = "m_22"')
	var answer := [-2]
	var ask := func() -> void:
		answer[0] = await _world.dialogue.ask("Which?", ["A", "B"], _world.events.message_options())
	ask.call()
	assert_array(_shown()).is_equal(["Which?", "m_22"])
	_world.press("ui_accept")
	assert_int(answer[0]).is_equal(0)


func test_stopping_every_list_drops_the_skin() -> void:
	await _world.run_script('game_system.windowskin_name = "m_22"')
	_world.events.stop_all()
	assert_str(_world.events.message_style).is_empty()
	assert_bool(_world.events.message_options().has("style")).is_false()


func test_save_and_menu_access_the_flag_and_the_menu_read_back() -> void:
	await _world.run_script("game_system.save_disabled = true")
	await _world.run_script("game_system.menu_disabled = true")
	(
		assert_array(
			[
				_world.story.has(&"save_disabled"),
				_world.story.has(&"menu_disabled"),
				_world.menu.is_shut()
			]
		)
		. is_equal([true, true, true])
	)
	# The scene's lock is not the script's.
	assert_bool(_world.menu.enabled).is_true()
	(
		assert_bool(_world.holds("game_system.save_disabled and game_system.menu_disabled", null))
		. is_true()
	)
	await _world.run_script("game_system.save_disabled = false")
	await _world.run_script("game_system.menu_disabled = false")
	(
		assert_array(
			[
				_world.story.has(&"save_disabled"),
				_world.story.has(&"menu_disabled"),
				_world.menu.is_shut()
			]
		)
		. is_equal([false, false, false])
	)
	(
		assert_bool(_world.holds("game_system.save_disabled or game_system.menu_disabled", null))
		. is_false()
	)
	# With no events: nothing changed, both read false.
	var alone := StudioGameSystem.new(null)
	alone.save_disabled = true
	alone.menu_disabled = true
	assert_array([alone.save_disabled, alone.menu_disabled]).is_equal([false, false])
