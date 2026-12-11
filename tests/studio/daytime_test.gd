extends GdUnitTestSuite

# The day and night as the reference's, from the Studio layer (feature 16):
# its switches and variable, its hours, its six sets of tones, the set a
# script chooses.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var problems := _world.daytime.config().load_data(StudioDaytime.config(), "studio")
	assert_array(Array(problems)).is_empty()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_new_game_takes_the_default_set_its_five_tones_at_the_reference_s_hours() -> void:
	var daytime := _world.daytime
	daytime.reset()
	assert_str(daytime.tone_set).is_equal("default")
	var tones := []
	var moments := []
	for hour: float in [3.0, 7.0, 10.9, 11.0, 19.0, 22.0, 23.9]:
		tones.append(daytime.tone(hour))
		moments.append(String(daytime.moment(hour)))
	(
		assert_array(tones)
		. is_equal(
			[
				Vector4(-75, -75, -10, 0),
				Vector4(17, -17, -34, 0),
				Vector4(17, -17, -34, 0),
				Vector4.ZERO,
				Vector4(-17, -51, -34, 0),
				Vector4(-85, -85, -20, 0),
				Vector4(-85, -85, -20, 0),
			]
		)
	)
	assert_array(moments).is_equal(["night", "dawn", "dawn", "day", "dusk", "night", "night"])
	assert_that(daytime.tint(3.0)).is_equal(Color.WHITE)
	# Without a set, the reference's hours still.
	daytime.tone_set = &""
	assert_array([daytime.moment(10.0), daytime.moment(21.0)]).is_equal([&"dawn", &"dusk"])


func test_the_switches_and_variable_17_follow_the_moment_while_switch_10_is_on() -> void:
	var daytime := _world.daytime
	daytime.reset()
	_world.maps.current.outside = true
	# Switch 10 off, the game's: no tone, nothing set.
	daytime.forced_hour = 3.0
	daytime.advance(0.0)
	(
		assert_array(
			[
				_world.story.value(&"variable_17"),
				_world.story.has(&"switch_12"),
				daytime.map_tone(),
				daytime.map_tint(),
			]
		)
		. is_equal([0, false, Vector4.ZERO, Color.WHITE])
	)
	_world.story.set_flag(&"switch_10")
	var seen := []
	for hour: float in [3.0, 8.0, 12.0, 20.0]:
		daytime.forced_hour = hour
		daytime.advance(0.0)
		seen.append(
			[
				_world.story.value(&"variable_17"),
				[11, 12, 13, 14].filter(
					func(n: int) -> bool: return _world.story.has(StringName("switch_%d" % n))
				),
			]
		)
	# Each moment's own switch, the others off: night 12, morning 13, day 11,
	# evening 14; switch 10 left as the game set it.
	assert_array(seen).is_equal([[0, [12]], [2, [13]], [3, [11]], [1, [14]]])
	assert_bool(_world.story.has(&"switch_10")).is_true()
	daytime.advance(1.0)
	assert_that(daytime.map_tone()).is_equal(Vector4(-17, -51, -34, 0))
	# Off again: the tone goes, the moment's switch and variable stay.
	_world.story.clear_flag(&"switch_10")
	daytime.forced_hour = 3.0
	daytime.advance(1.0)
	(
		assert_array(
			[
				_world.story.value(&"variable_17"),
				_world.story.has(&"switch_14"),
				_world.story.has(&"switch_12"),
				daytime.map_tone(),
			]
		)
		. is_equal([1, true, false, Vector4.ZERO])
	)
	# On again: the moment's at once.
	_world.story.set_flag(&"switch_10")
	daytime.advance(0.0)
	assert_array([_world.story.value(&"variable_17"), _world.story.has(&"switch_12")]).is_equal(
		[0, true]
	)
	# Off and on again in one moment: its switch set again, the game had cleared it.
	_world.story.clear_flag(&"switch_10")
	daytime.advance(0.0)
	_world.story.clear_flag(&"switch_12")
	_world.story.set_flag(&"switch_10")
	daytime.advance(0.0)
	assert_bool(_world.story.has(&"switch_12")).is_true()


func test_the_seasons_hours_and_the_winter_s_hourly_tones() -> void:
	var daytime := _world.daytime
	daytime.tone_set = &"fall"
	assert_array([daytime.moment(9.0), daytime.moment(17.0), daytime.moment(19.0)]).is_equal(
		[&"dawn", &"dusk", &"night"]
	)
	assert_that(daytime.tone(9.0)).is_equal(Vector4(17, -17, -34, 0))
	daytime.tone_set = &"winter"
	assert_array([daytime.moment(10.0), daytime.moment(16.0), daytime.moment(17.0)]).is_equal(
		[&"dawn", &"dusk", &"night"]
	)
	assert_that(daytime.tone(11.5)).is_equal(Vector4(2.5, -4, -10, 0))


func test_the_platinum_set_glides_each_hour_its_night_falling_with_its_tones() -> void:
	var daytime := _world.daytime
	await _world.run_script('pokemon_party.tint_time_set = &"platinum_daynight"')
	assert_str(daytime.tone_set).is_equal("platinum_daynight")
	assert_bool(_world.holds('pokemon_party.tint_time_set == &"platinum_daynight"', null)).is_true()
	assert_that(daytime.tone(7.5)).is_equal(Vector4(14, 8, -12.5, 12.5))
	assert_that(daytime.tone(20.0)).is_equal(Vector4(-48, -46, -12, 90))
	assert_array([daytime.moment(5.0), daytime.moment(8.0), daytime.moment(17.0)]).is_equal(
		[&"dawn", &"day", &"dusk"]
	)
	assert_str(daytime.moment(20.0)).is_equal("night")
