extends GdUnitTestSuite

# Studio's words for events' scripts about events themselves: the event the
# player faces calling a common event (the field moves' common events ask
# so), the events' own variables, the trainers' data; with them the player
# back to walking.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## An event numbered `number` on `cell` whose list starts with `commands`.
func _event(cell: Vector2i, number: int, commands: Array[WgEventCommand]) -> WgEvent:
	var event := _world.event_at(cell, number)
	event.pages[0].commands.assign(commands)
	return event


func _gv(n: int) -> int:
	return int(_world.story.value(StringName("variable_%d" % n)))


func _calls(common: int) -> WgEventCallCommon:
	var calls := WgEventCallCommon.new()
	calls.common_event = common
	return calls


## Runs `source` as a list started for no event (a common event the party
## menu starts); returns the run.
func _run_for_none(source: String) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	await run.run_script(source)
	return run


func test_front_event_calling_finds_the_faced_event_past_comments_and_switches_set() -> void:
	# The player stands on (5, 6) facing up.
	_event(
		Vector2i(5, 5),
		4,
		[WgEventComment.new(), WgEventSetSwitches.new(), WgEventSetVariables.new(), _calls(21)]
	)
	(
		assert_array(
			[
				_world.holds("front_event_calling(21)", null),
				_world.holds("front_event_calling(12)", null),
			]
		)
		. is_equal([true, false])
	)
	_world.player.facing = Vector2i.LEFT
	assert_bool(_world.holds("front_event_calling(21)", null)).is_false()


func test_front_event_calling_is_false_for_an_event_saying_first_on_another_level_or_too_high(
) -> void:
	var saying := _event(Vector2i(5, 5), 4, [WgEventSay.new(), _calls(21)])
	assert_bool(_world.holds("front_event_calling(21)", null)).is_false()
	var above := _event(Vector2i(5, 5), 5, [_calls(25)])
	above.level = 1
	assert_bool(_world.holds("front_event_calling(25)", null)).is_false()
	# Raised out of the player's reach, then near it (`WgWalker.height`).
	_world.events.erase(saying)
	above.level = 0
	above.height = 5
	assert_bool(_world.holds("front_event_calling(25)", null)).is_false()
	above.height = 2
	assert_bool(_world.holds("front_event_calling(25)", null)).is_true()
	above.height = 5
	var erased := _event(Vector2i(5, 5), 6, [_calls(30)])
	_world.events.erase(erased)
	assert_bool(_world.holds("front_event_calling(30)", null)).is_false()


func test_a_list_run_for_no_event_then_runs_for_the_faced_one() -> void:
	var tree := _event(Vector2i(5, 5), 4, [_calls(21)])
	var run := await _run_for_none(
		'if front_event_calling(21):\n\tset_self_switch(true, "A")\n\tset_gv(1, ge().x)'
	)
	assert_object(run.event).is_same(tree)
	assert_bool(_world.story.has(_world.story.local(tree, &"A"))).is_true()
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(5)


func test_a_list_run_for_an_event_keeps_it_when_another_is_faced() -> void:
	var tree := _event(Vector2i(5, 5), 4, [_calls(21)])
	var own := _world.event_at(Vector2i(2, 2), 7)
	await _world.run_script('if front_event_calling(21):\n\tset_self_switch(true, "A")', own)
	assert_bool(_world.story.has(_world.story.local(own, &"A"))).is_true()
	assert_bool(_world.story.has(_world.story.local(tree, &"A"))).is_false()


func test_event_calling_reads_an_event_by_its_number() -> void:
	_event(Vector2i(2, 3), 4, [WgEventComment.new(), _calls(3)])
	_event(Vector2i(4, 3), 5, [WgEventSay.new(), _calls(3)])
	_event(Vector2i(6, 3), 6, [_calls(3)]).page = null
	(
		assert_array(
			[
				_world.holds("event_calling(3, 4)", null),
				_world.holds("event_calling(4, 4)", null),
				_world.holds("event_calling(3, 5)", null),
				_world.holds("event_calling(3, 9)", null),
				_world.holds("event_calling(3, 6)", null),
			]
		)
		. is_equal([true, false, false, false, false])
	)


func test_a_local_variable_counts_from_0_for_this_event_or_another_by_its_number() -> void:
	_world.maps.current_id = &"field"
	_world.maps._ids[_world.maps.current] = &"field"
	var counter := _world.event_at(Vector2i(2, 3), 21)
	var rock := _world.event_at(Vector2i(4, 3), 4)
	assert_bool(_world.holds('get_local_variable(&"boulders") == 0', counter)).is_true()
	await _world.run_script(
		(
			'get_local_variable(21, &"boulders", &"add", 1)\n'
			+ 'set_gv(1, get_local_variable(21, &"boulders", &"add", 1))'
		),
		rock
	)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(2)
	assert_int(int(_world.story.value(&"field/event_21:boulders"))).is_equal(2)
	assert_bool(_world.holds('get_local_variable(21, &"boulders") == 2', rock)).is_true()
	await _world.run_script('set_local_variable(5, &"boulders")', rock)
	assert_int(int(_world.story.value(_world.story.local(rock, &"boulders")))).is_equal(5)
	assert_bool(_world.holds('get_local_variable(&"boulders") == 5', rock)).is_true()
	# Written by its number, event 21 reads it as its own (map 007's boulders).
	assert_bool(_world.holds('get_local_variable(&"boulders") == 2', counter)).is_true()


func test_a_local_variable_s_operations_and_another_map_s_by_its_number() -> void:
	var event := _world.event_at(Vector2i(2, 3), 3)
	await _world.run_script(
		(
			'set_local_variable(10, &"n")\n'
			+ 'var seen := [get_local_variable(&"n", &"sub", 3), '
			+ 'get_local_variable(&"n", &"mul", 4), get_local_variable(&"n", &"div", 5), '
			+ 'get_local_variable(&"n", &"mod", 4), get_local_variable(&"n", &"count"), '
			+ 'get_local_variable(&"n", &"uncount"), get_local_variable(&"n", &"set", 9)]\n'
			+ 'set_gv(1, ",".join(seen.map(func(n): return str(n))))\n'
			+ 'set_local_variable(-7, &"m")\nset_gv(2, get_local_variable(&"m", &"div", 2))\n'
			+ 'get_local_variable(19, 3, &"far", &"set", 6)\n'
			+ 'set_local_variable(8, &"near", 2, 20)'
		),
		event
	)
	assert_str(str(_world.story.value(&"variable_1"))).is_equal("7,28,5,1,2,1,9")
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(-4)
	assert_int(int(_world.story.value(&"hub/event_3:far"))).is_equal(6)
	assert_int(int(_world.story.value(&"harbour/event_2:near"))).is_equal(8)
	await _world.run_script('get_local_variable(&"n", &"del")', event)
	assert_bool(_world.story.has_value(_world.story.local(event, &"n"))).is_false()


func test_a_local_variable_s_unknown_operation_or_map_is_logged_and_changes_nothing() -> void:
	var event := _world.event_at(Vector2i(2, 3), 3)
	await _world.run_script(
		(
			'set_local_variable(4, &"n")\nget_local_variable(&"n", &"spin")\n'
			+ 'get_local_variable(42, 3, &"n", &"set", 1)\nset_local_variable(5, "")\n'
			+ 'get_local_variable(&"never", &"spin")'
		),
		event
	)
	assert_bool(_world.story.has_value(_world.story.local(event, &"never"))).is_false()
	assert_bool(_world.story.has_value(_world.story.local(event, &""))).is_false()
	assert_int(int(_world.story.value(_world.story.local(event, &"n")))).is_equal(4)
	assert_array(_world.logged_lines("operation spin")).has_size(1)
	assert_array(_world.logged_lines("no map numbered 42")).has_size(1)


func test_a_local_variable_s_true_and_false_as_ruby_s() -> void:
	var event := _world.event_at(Vector2i(2, 3), 3)
	await _world.run_script(
		(
			'var seen := [get_local_variable(&"t", &"toggle"), get_local_variable(&"t", &"toggle"),'
			+ ' get_local_variable(&"t", &"and", 0), get_local_variable(&"t", &"and", false),'
			+ ' get_local_variable(&"t", &"and", true), get_local_variable(&"t", &"or", 7),'
			+ ' get_local_variable(&"t", &"xor", true), get_local_variable(&"t", &"xor", null),'
			+ ' get_local_variable(&"t", &"xor", 0), get_local_variable(&"t", &"or", 4)]\n'
			+ 'set_gv(1, ",".join(seen.map(func(n): return str(n))))\n'
			+ 'set_local_variable(true, &"s")\nset_gs(2, get_local_variable(&"s") is bool)\n'
			+ 'set_local_variable(6, &"b")\nset_gv(3, get_local_variable(&"b", &"xor", 3))\n'
			+ 'get_local_variable(&"b", &"set", "x")\nget_local_variable(&"b", &"xor", 1)\n'
			+ 'set_local_variable(true, &"c")\n'
			+ 'set_gs(5, get_local_variable(&"c", &"xor", 1) == false)\n'
			+ 'set_gs(6, get_local_variable(&"c", &"xor", 0) == true)\n'
			+ 'set_gs(8, get_local_variable(&"c", &"xor", null) == true)'
		),
		event
	)
	# Ruby's: unset is 0, true; `and` gives the operand, `or` the variable.
	assert_str(str(_world.story.value(&"variable_1"))).is_equal(
		"false,true,0,false,false,7,7,7,7,7"
	)
	assert_str(str(_world.story.value(_world.story.local(event, &"s")))).is_equal("studio:true")
	assert_bool(_world.story.has(&"switch_2")).is_true()
	assert_int(int(_world.story.value(&"variable_3"))).is_equal(5)
	# Ruby's nil is false: true xor nil is true.
	var switches := [&"switch_5", &"switch_6", &"switch_8"]
	var held := switches.map(func(on: StringName) -> bool: return _world.story.has(on))
	assert_array(held).is_equal([true, true, true])
	assert_array(_world.logged_lines("xor of String")).has_size(1)
	assert_str(str(_world.story.value(_world.story.local(event, &"b")))).is_equal("x")


func test_a_trainer_s_data_gives_its_name_and_its_class_in_the_language_shown() -> void:
	var joey := WgTrainer.new()
	joey.id = &"trainer_3"
	joey.title = "Youngster"
	joey.name = "Joey"
	_world.battles.trainers.register(joey)
	await _world.run_script(
		(
			'text.set_variable("[CLASS]", data_trainer(3).trainer_class)\n'
			+ 'text.set_variable("[NAME]", data_trainer(3).name)\n'
			+ 'set_gv(1, data_trainer(99).name + "|" + data_trainer(99).trainer_class)'
		)
	)
	assert_str(_world.texts.format("{class} {name}")).is_equal("Youngster Joey")
	assert_str(str(_world.story.value(&"variable_1"))).is_equal("|")


func test_the_player_walks_again_off_its_bike_another_character_untouched() -> void:
	var event := _world.event_at(Vector2i(2, 2), 4)
	_world.services.ride.ride(&"bike")
	_world.player.is_running = true
	event.is_running = true
	await _world.run_script("ge(4).enter_in_walking_state()", event)
	assert_bool(event.is_running).is_true()
	assert_that(_world.services.ride.mode).is_equal(&"bike")
	await _world.run_script("gp.enter_in_walking_state()", event)
	assert_bool(_world.player.is_running).is_false()
	assert_that(_world.services.ride.mode).is_equal(&"")


func test_a_surfing_player_walks_again_still_surfing_nothing_logged() -> void:
	_world.services.ride.restore({"mode": "surf"})
	_world.player.is_running = true
	await _world.run_script("gp.enter_in_walking_state()")
	assert_bool(_world.services.ride.surfing()).is_true()
	assert_bool(_world.player.is_running).is_false()
	assert_array(_world.logged_lines("get_off")).is_empty()


func test_a_timed_event_turns_its_switch_off_then_on_once_its_minutes_passed() -> void:
	_world.maps.current_id = &"field"
	_world.maps._ids[_world.maps.current] = &"field"
	var clock := _StudioClock.new(_world.daytime, _world.story, _world.maps, _world.events)
	assert_bool(_world.daytime.config().load_data({"minutes_per_second": 1.0}, "t").is_empty())
	var rock := _world.event_at(Vector2i(2, 2), 19)
	var froslass := _world.event_at(Vector2i(3, 2), 4)
	_world.story.set_flag(_world.story.local(rock, &"B"))
	_world.story.set_flag(&"hub/event_4:C")
	_world.story.set_value(&"variable_11", 5)
	await _world.run_script(
		(
			'trigger_event_in(60, "B")\nset_gv(1, timed_event_remaining_time())\n'
			+ "set_gv(2, timed_event_remaining_time(4))\n"
			+ 'set_gv(3, current_time())\ntrigger_event_in(3, "C", 4, 19)'
		),
		rock
	)
	assert_bool(_world.story.has(_world.story.local(rock, &"B"))).is_false()
	assert_array([_gv(1), _gv(2), _gv(3)]).is_equal([60, 0, 5])
	assert_bool(_world.story.has(&"hub/event_4:C")).is_false()
	assert_int(int(_world.story.value(&"hub/event_4:timed_at"))).is_equal(8)
	assert_str(str(_world.story.value(&"hub/event_4:timed_letter"))).is_equal("C")
	_world.daytime.advance(0.0)
	for minute in 60:
		_world.daytime.advance(1.0)
	assert_bool(_world.story.has(_world.story.local(rock, &"B"))).is_true()
	assert_bool(_world.story.has(_world.story.local(froslass, &"C"))).is_false()
	assert_object(clock).is_not_null()


func test_force_update_tone_shows_the_hour_s_tone_at_once() -> void:
	_world.daytime.advance(0.0)
	await _world.run_script("force_update_tone()")
	assert_bool(_world.daytime.tone_at_once).is_true()
