extends GdUnitTestSuite

# The timer (RPG Maker's Control Timer, feature 21): started and stopped by a
# command, counted down while the map plays, read by a condition and a
# variable, shown at the top right, kept by the save.

const World := preload("res://tests/support/walking_world.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")

const QUARTER := 0.25

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _timer(seconds: int, start := true) -> WgEventTimer:
	var made := WgEventTimer.new()
	made.start = start
	made.seconds = seconds
	return made


static func _timer_if(value: int, at_least := true) -> WgEventIf:
	var made := WgEventIf.new()
	made.kind = WgEventIf.Kind.TIMER
	made.value = value
	made.on = at_least
	return made


func _run(command: WgEventCommand) -> Run:
	var run := Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	command.run(run)
	return run


func _holds(condition: WgEventIf) -> bool:
	return condition.holds(_run(WgEventComment.new()))


func _quarters(count: int) -> void:
	for _quarter in count:
		_world.events.advance(QUARTER)


func _shown() -> String:
	var display := _world.events.values.display
	return (display.get_node("Time") as Label).text if display != null and display.visible else ""


func test_a_started_timer_counts_down_on_the_map_whole_seconds_rounded_down() -> void:
	var values := _world.events.values
	_run(_timer(62))
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal(
		[true, 62, "01:02"]
	)
	_quarters(1)
	assert_array([values.timer_seconds(), _shown()]).is_equal([61, "01:01"])
	_quarters(3)
	assert_array([values.timer_seconds(), _shown()]).is_equal([61, "01:01"])
	_quarters(1)
	assert_int(values.timer_seconds()).is_equal(60)


func test_thirty_frames_of_a_thirtieth_make_a_whole_second() -> void:
	var values := _world.events.values
	_run(_timer(2))
	# Summed, thirty thirtieths fall short of 1 by a hair.
	for _frame in 30:
		_world.events.advance(1.0 / 30.0)
	assert_array([values.timer_seconds(), _shown()]).is_equal([1, "00:01"])


func test_at_zero_it_stays_on_and_shown() -> void:
	var values := _world.events.values
	_run(_timer(1))
	_quarters(12)
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal(
		[true, 0, "00:00"]
	)


func test_it_does_not_count_while_the_map_is_still() -> void:
	var values := _world.events.values
	_run(_timer(10))
	_world.events.paused = func() -> bool: return true
	_quarters(8)
	assert_int(values.timer_seconds()).is_equal(10)


func test_stopped_it_keeps_its_value_hidden_and_a_new_start_sets_it_again() -> void:
	var values := _world.events.values
	_run(_timer(30))
	_quarters(8)
	_run(_timer(0, false))
	_quarters(8)
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal([false, 28, ""])
	assert_bool(values.display.visible).is_false()
	_run(_timer(5))
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal(
		[true, 5, "00:05"]
	)


func test_a_start_below_nothing_starts_at_nothing() -> void:
	_run(_timer(-4))
	assert_int(_world.events.values.timer_seconds()).is_equal(0)


func test_minutes_past_ninety_nine_are_shown_whole() -> void:
	assert_array([WgTimerDisplay.text_of(0), WgTimerDisplay.text_of(6000)]).is_equal(
		["00:00", "100:00"]
	)


func test_the_condition_reads_it_while_on_and_never_once_stopped() -> void:
	assert_bool(_holds(_timer_if(0, false))).override_failure_message("never started").is_false()
	_run(_timer(20))
	(
		assert_array(
			[
				_holds(_timer_if(20)),
				_holds(_timer_if(21)),
				_holds(_timer_if(20, false)),
				_holds(_timer_if(19, false))
			]
		)
		. is_equal([true, false, true, false])
	)
	_run(_timer(0, false))
	assert_array([_holds(_timer_if(0)), _holds(_timer_if(99, false))]).is_equal([false, false])


func test_a_variable_reads_its_seconds_even_stopped() -> void:
	var read := WgEventSetVariables.new()
	read.operand = WgEventSetVariables.Operand.GAME
	read.game_value = WgEventSetVariables.Game.TIMER
	_run(read)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(0)
	_run(_timer(45))
	_quarters(5)
	_run(_timer(0, false))
	_run(read)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(43)
	assert_array(_world.logged).is_empty()


func test_the_save_keeps_it_through_json_and_a_new_game_has_none() -> void:
	var values := _world.events.values
	assert_array(_world.save.part_names()).contains([&"timer"])
	_run(_timer(90))
	_quarters(2)
	var saved: Variant = JSON.parse_string(JSON.stringify(values.timer_state()))
	_world.save.new_game(1)
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal([false, 0, ""])
	values.restore_timer(saved)
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal(
		[true, 89, "01:29"]
	)
	_quarters(2)
	assert_int(values.timer_seconds()).is_equal(89)
	_quarters(1)
	assert_int(values.timer_seconds()).is_equal(88)
	_run(_timer(0, false))
	saved = JSON.parse_string(JSON.stringify(values.timer_state()))
	values.reset_timer()
	values.restore_timer(saved)
	assert_array([values.is_timer_on(), values.timer_seconds(), _shown()]).is_equal([false, 88, ""])


func test_no_display_where_the_screen_points_is_logged_the_timer_counting_still() -> void:
	_world.screens.set_scene(&"timer", "res://nowhere.tscn")
	_run(_timer(3))
	assert_object(_world.events.values.display).is_null()
	assert_int(_world.events.values.timer_seconds()).is_equal(3)
	assert_array(_world.logged).contains(["ERROR timer: no WgTimerDisplay at 'res://nowhere.tscn'"])
