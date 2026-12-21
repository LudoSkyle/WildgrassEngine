extends GdUnitTestSuite

# Studio's clock on the engine's day and night: switch 7 the player's
# clock, switch 8 the time stopped, variables 10 to 16 written each minute
# and read back when a script writes them, the game's calendar, and the
# timed events of the map shown.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")
const _StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")

var _world: World
var _clock: _StudioClock


func before_test() -> void:
	_world = World.new(self)
	_world.maps.current_id = &"field"
	_world.maps._ids[_world.maps.current] = &"field"
	_settings({"minutes_per_second": 1.0})
	_clock = _StudioClock.new(_world.daytime, _world.story, _world.maps, _world.events, _world.save)


func after_test() -> void:
	_clock = null
	_world.root.free()
	_world.cleanup()


func _settings(fields: Dictionary) -> void:
	assert_array(Array(_world.daytime.config().load_data(fields, "test"))).is_empty()


func _gv(n: int) -> int:
	return int(_world.story.value(StringName("variable_%d" % n)))


func _set_gv(n: int, value: int) -> void:
	_world.story.set_value(StringName("variable_%d" % n), value)


## The game's clock run on by `minutes` minutes, a minute at a time.
func _run_minutes(minutes: int) -> void:
	_world.daytime.advance(0.0)
	for minute in minutes:
		_world.daytime.advance(1.0)


func test_a_new_game_runs_the_game_s_clock_from_midnight_on_day_1() -> void:
	assert_float(_StudioDaytime.config()["minutes_per_second"]).is_equal(0.1)
	assert_str(_world.daytime.source).is_equal("game")
	assert_float(_world.daytime.hour()).is_equal(0.0)
	assert_array([_gv(13), _gv(15), _gv(16)]).is_equal([1, 1, 1])
	_run_minutes(61)
	assert_array([_gv(10), _gv(11)]).is_equal([1, 1])


func test_a_script_writing_the_hour_sets_the_game_s_clock() -> void:
	_set_gv(10, 12)
	_set_gv(11, 30)
	assert_float(_world.daytime.hour()).is_equal(12.5)
	_run_minutes(2)
	assert_array([_gv(10), _gv(11)]).is_equal([12, 32])
	_set_gv(10, 7)
	_set_gv(11, 0)
	_run_minutes(1)
	assert_array([_gv(10), _gv(11), _gv(13), _gv(16)]).is_equal([7, 1, 1, 1])


func test_past_midnight_the_game_s_calendar_goes_a_day_on() -> void:
	_set_gv(10, 23)
	_set_gv(11, 59)
	_run_minutes(1)
	assert_array([_gv(10), _gv(11), _gv(13), _gv(14), _gv(16), _gv(15)]).is_equal(
		[0, 0, 2, 0, 2, 1]
	)
	_set_gv(13, 7)
	_set_gv(16, 28)
	_set_gv(15, 13)
	_set_gv(10, 23)
	_set_gv(11, 59)
	_run_minutes(1)
	assert_array([_gv(13), _gv(14), _gv(16), _gv(15)]).is_equal([1, 1, 1, 1])
	_set_gv(14, 0xFFFE)
	_set_gv(13, 7)
	_set_gv(10, 23)
	_set_gv(11, 59)
	_run_minutes(1)
	assert_array([_gv(13), _gv(14), _gv(16), _gv(15)]).is_equal([1, 0, 2, 1])
	_set_gv(13, 6)
	_set_gv(16, 27)
	_set_gv(10, 23)
	_set_gv(11, 59)
	_run_minutes(1)
	assert_array([_gv(13), _gv(14), _gv(16), _gv(15)]).is_equal([7, 0, 28, 1])


func test_switch_7_takes_the_player_s_clock_and_back() -> void:
	_world.story.set_flag(&"switch_7")
	assert_str(_world.daytime.source).is_equal("real")
	var now := Time.get_datetime_dict_from_system()
	assert_int(_gv(10)).is_equal(int(now["hour"]))
	assert_int(_gv(13)).is_equal(int(now["weekday"]))
	assert_int(_gv(16)).is_equal(int(now["day"]))
	assert_int(_gv(15)).is_equal(int(now["month"]))
	_world.story.clear_flag(&"switch_7")
	assert_str(_world.daytime.source).is_equal("game")
	assert_float(_world.daytime.hour()).is_between(float(now["hour"]), float(now["hour"]) + 1.0)


func test_a_part_of_a_minute_goes_on_once_its_minute_is_written() -> void:
	_world.daytime.advance(0.0)
	_world.daytime.advance(1.5)
	_world.daytime.advance(0.5)
	assert_array([_gv(10), _gv(11)]).is_equal([0, 2])


func test_with_the_player_s_clock_each_minute_writes_it_again() -> void:
	_world.story.set_flag(&"switch_7")
	_set_gv(10, 99)
	_world.daytime.forced_hour = 3.0
	_world.daytime.advance(0.0)
	_world.daytime.forced_hour = 4.0
	_world.daytime.advance(0.0)
	assert_int(_gv(10)).is_equal(int(Time.get_datetime_dict_from_system()["hour"]))


func test_switch_8_stops_the_time() -> void:
	_set_gv(10, 9)
	_world.story.set_flag(&"switch_8")
	_run_minutes(5)
	assert_array([_gv(10), _gv(11)]).is_equal([9, 0])
	_world.story.clear_flag(&"switch_8")
	_run_minutes(5)
	assert_array([_gv(10), _gv(11)]).is_equal([9, 5])


func test_current_time_counts_as_the_reference() -> void:
	_set_gv(11, 5)
	_set_gv(10, 2)
	_set_gv(16, 9)
	_set_gv(14, 3)
	assert_int(_StudioClock.current_time(_world.story)).is_equal(5 + 120 + 1440 + 3 * 10080)
	_world.story.set_flag(&"switch_7")
	var bias := int(Time.get_time_zone_from_system()["bias"])
	assert_int(_StudioClock.current_time(_world.story)).is_between(
		int(Time.get_unix_time_from_system() / 60.0) + bias - 1,
		int(Time.get_unix_time_from_system() / 60.0) + bias + 1
	)


func test_a_timed_event_due_turns_its_local_switch_on_each_minute_or_on_arrival() -> void:
	var rock := _world.event_at(Vector2i(2, 2), 19)
	var other := _world.event_at(Vector2i(3, 2), 20)
	var now := _StudioClock.current_time(_world.story)
	_world.story.set_value(&"field/event_19:timed_at", now + 3)
	_world.story.set_value(&"field/event_19:timed_letter", "B")
	_world.story.set_value(&"field/event_20:timed_at", now)
	_world.story.set_value(&"field/event_20:timed_letter", "C")
	_world.maps.map_changed.emit(_world.maps.current)
	assert_bool(_world.story.has(_world.story.local(other, &"C"))).is_true()
	assert_bool(_world.story.has_value(&"field/event_20:timed_at")).is_false()
	assert_bool(_world.story.has_value(&"field/event_20:timed_letter")).is_false()
	_run_minutes(2)
	assert_bool(_world.story.has(_world.story.local(rock, &"B"))).is_false()
	_run_minutes(1)
	assert_bool(_world.story.has(_world.story.local(rock, &"B"))).is_true()


func test_time_stopped_no_timed_event_turns_on() -> void:
	var rock := _world.event_at(Vector2i(2, 2), 19)
	_world.story.set_value(&"field/event_19:timed_at", 0)
	_world.story.set_value(&"field/event_19:timed_letter", "B")
	_world.story.set_flag(&"switch_8")
	_world.story.set_flag(&"switch_7")
	_world.daytime.forced_hour = 3.0
	_world.daytime.advance(0.0)
	_world.daytime.forced_hour = 4.0
	_world.daytime.advance(0.0)
	assert_bool(_world.story.has(_world.story.local(rock, &"B"))).is_false()


func test_force_update_tone_shows_the_tone_at_once_the_player_s_clock_read_again() -> void:
	_world.daytime.advance(0.0)
	_StudioClock.force_update_tone(_world.story, _world.daytime)
	assert_bool(_world.daytime.tone_at_once).is_true()
	_world.daytime.advance(0.0)
	_world.story.set_flag(&"switch_7")
	_set_gv(10, 99)
	_StudioClock.force_update_tone(_world.story, _world.daytime)
	assert_int(_gv(10)).is_equal(int(Time.get_datetime_dict_from_system()["hour"]))
	assert_bool(_world.daytime.tone_at_once).is_true()


func test_a_new_game_or_a_game_loaded_takes_its_switches_clock() -> void:
	_world.story.set_flag(&"switch_7")
	_set_gv(13, 0)
	_world.save.new_game(2)
	assert_str(_world.daytime.source).is_equal("game")
	assert_array([_gv(10), _gv(11), _gv(13)]).is_equal([0, 0, 1])
	# A save older than the clock's source: the switch says it.
	_world.daytime.restore({"minutes": 60.0})
	assert_str(_world.daytime.source).is_equal("real")
	_world.save.loaded.emit(1)
	assert_str(_world.daytime.source).is_equal("game")
	assert_bool(_world.daytime.paused).is_false()
	# Saved with switches 7 and 8 on, the game's own source in the config.
	_settings({"source": "game"})
	_world.story.set_flag(&"switch_7")
	_world.story.set_flag(&"switch_8")
	_world.daytime.restore({"minutes": 60.0})
	_world.save.loaded.emit(1)
	assert_str(_world.daytime.source).is_equal("real")
	assert_bool(_world.daytime.paused).is_true()


func test_released_it_lets_go_of_the_day_and_night_the_story_and_the_save() -> void:
	_clock.release()
	assert_bool(_world.daytime.moon_day_source.is_valid()).is_false()
	for signal_held: Signal in [
		_world.daytime.clock_minute_changed,
		_world.story.changed,
		_world.maps.map_changed,
		_world.save.loaded,
		_world.save.new_game_started,
	]:
		for connection: Dictionary in signal_held.get_connections():
			assert_object((connection["callable"] as Callable).get_object()).is_not_same(_clock)


func test_off_the_player_s_clock_the_moon_s_day_is_the_day_of_the_month() -> void:
	_set_gv(16, 14)
	assert_int(_world.daytime.moon_day()).is_equal(14)
	assert_str(WgMoon.phase(_world.daytime.moon_day())).is_equal("full_moon")
	_set_gv(16, 28)
	assert_str(WgMoon.phase(_world.daytime.moon_day())).is_equal("waning_crescent")
	_world.story.set_flag(&"switch_7")
	var reckoned := WgMoon.day_of(Time.get_date_dict_from_system())
	_set_gv(16, (reckoned + 5) % 30)
	assert_int(_world.daytime.moon_day()).is_equal(reckoned)
