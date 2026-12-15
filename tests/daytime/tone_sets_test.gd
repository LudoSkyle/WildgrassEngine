extends GdUnitTestSuite

# The sets of tones of the screen over the day (feature 16): their tones,
# gliding or changing at each mark, the tone shown outside, the set's own
# moments, the set chosen and saved.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_settings(
		{
			"tone_sets":
			{
				"glide":
				{
					"tones": [[0, [-52, -50, -5, 90]], [7, [28, 16, -24, 24]], [8, [0, 0, 0, 0]]],
					"glide": true,
					"keys": [[0, "night"], [8, "day"], [20, "night"]]
				},
				"steps":
				{"tones": [[0, [-85, -85, -20, 0]], [7, [17, -17, -34, 0]], [11, [0, 0, 0, 0]]]}
			},
			"moment_values": {"night": {"variable_17": 0}, "day": {"variable_17": 3}}
		}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _settings(fields: Dictionary) -> void:
	assert_array(Array(_world.daytime.config().load_data(fields, "test"))).is_empty()


func _outside() -> WgMap:
	var map := _world.map()
	map.outside = true
	return map


func test_without_a_set_there_is_no_tone_and_the_tint_alone() -> void:
	_outside()
	_world.daytime.forced_hour = 3.0
	_world.daytime.advance(0.0)
	assert_that(_world.daytime.tone()).is_equal(Vector4.ZERO)
	assert_that(_world.daytime.map_tone()).is_equal(Vector4.ZERO)
	assert_that(_world.daytime.canvas_modulate.color).is_equal(Color(0.38, 0.44, 0.78))


func test_a_gliding_set_glides_minute_by_minute_and_goes_round_the_day() -> void:
	var daytime := _world.daytime
	daytime.tone_set = &"glide"
	assert_that(daytime.tone(3.5)).is_equal(Vector4(-12, -17, -14.5, 57))
	assert_that(daytime.tone(7.5)).is_equal(Vector4(14, 8, -12, 12))
	# 7 h 30 and a half: still 7 h 30.
	assert_that(daytime.tone(7.5 + 0.5 / 60.0)).is_equal(Vector4(14, 8, -12, 12))
	assert_that(daytime.tone(16.0)).is_equal(Vector4(-26, -25, -2.5, 45))
	assert_that(daytime.tone(8.0)).is_equal(Vector4.ZERO)


func test_a_set_that_does_not_glide_holds_each_mark_s_tone() -> void:
	var daytime := _world.daytime
	daytime.tone_set = &"steps"
	assert_that(daytime.tone(6.9)).is_equal(Vector4(-85, -85, -20, 0))
	assert_that(daytime.tone(7.0)).is_equal(Vector4(17, -17, -34, 0))
	assert_that(daytime.tone(10.99)).is_equal(Vector4(17, -17, -34, 0))
	assert_that(daytime.tone(23.0)).is_equal(Vector4.ZERO)


func test_outside_the_tone_shows_at_once_then_changes_over_a_third_of_a_second() -> void:
	var daytime := _world.daytime
	_outside()
	daytime.tone_set = &"steps"
	daytime.forced_hour = 6.0
	daytime.advance(0.0)
	assert_that(daytime.map_tone()).is_equal(Vector4(-85, -85, -20, 0))
	daytime.forced_hour = 7.0
	daytime.advance(daytime.TONE_SECONDS / 2.0)
	assert_vector(daytime.map_tone()).is_equal_approx(Vector4(-34, -51, -27, 0), Vector4.ONE * 0.01)
	daytime.advance(daytime.TONE_SECONDS)
	assert_that(daytime.map_tone()).is_equal(Vector4(17, -17, -34, 0))
	# As a scene's tone comes, the day's goes.
	daytime.tint_share = 0.5
	assert_that(daytime.map_tone()).is_equal(Vector4(8.5, -8.5, -17, 0))


func test_inside_there_is_no_tone_and_another_map_shows_its_own_at_once() -> void:
	var daytime := _world.daytime
	daytime.tone_set = &"steps"
	daytime.forced_hour = 6.0
	_world.map()
	daytime.advance(0.0)
	assert_that(daytime.map_tone()).is_equal(Vector4.ZERO)
	_outside()
	daytime.advance(0.01)
	assert_that(daytime.map_tone()).is_equal(Vector4(-85, -85, -20, 0))


func test_a_new_game_and_a_game_loaded_show_the_tone_at_once() -> void:
	var daytime := _world.daytime
	_outside()
	daytime.tone_set = &"steps"
	daytime.forced_hour = 6.0
	daytime.advance(0.0)
	daytime.forced_hour = 12.0
	daytime.reset()
	daytime.advance(0.01)
	assert_that(daytime.map_tone()).is_equal(Vector4.ZERO)
	daytime.tone_set = &"steps"
	daytime.forced_hour = 6.0
	daytime.restore(daytime.state())
	daytime.advance(0.01)
	assert_that(daytime.map_tone()).is_equal(Vector4(-85, -85, -20, 0))


func test_a_set_s_own_marks_give_the_moments_and_each_moment_its_values() -> void:
	var daytime := _world.daytime
	daytime.forced_hour = 20.0
	assert_str(daytime.moment()).is_equal("dusk")
	daytime.tone_set = &"glide"
	assert_str(daytime.moment()).is_equal("night")
	daytime.advance(0.0)
	assert_int(_world.story.value(&"variable_17")).is_equal(0)
	daytime.forced_hour = 9.0
	daytime.advance(0.0)
	assert_int(_world.story.value(&"variable_17")).is_equal(3)
	assert_bool(_world.story.check("time:day")).is_true()


func test_the_set_is_chosen_saved_and_a_new_game_takes_the_config_s() -> void:
	var daytime := _world.daytime
	_settings({"tone_set": "steps"})
	daytime.tone_set = &"autumn"
	assert_str(daytime.tone_set).is_empty()
	assert_array(_world.logged).contains(["ERROR no set of tones autumn"])
	daytime.tone_set = &"glide"
	assert_that(daytime.config().tone_sets["steps"]["tones"][1]).is_equal(
		[7.0, Vector4(17, -17, -34, 0)]
	)
	var saved := JSON.parse_string(JSON.stringify(daytime.state())) as Dictionary
	daytime.reset()
	assert_str(daytime.tone_set).is_equal("steps")
	daytime.restore(saved)
	assert_str(daytime.tone_set).is_equal("glide")
	daytime.restore({"tone_set": "autumn"})
	assert_str(daytime.tone_set).is_empty()
	daytime.restore({})
	assert_str(daytime.tone_set).is_equal("steps")


func test_a_wrong_set_is_corrected() -> void:
	var settings := WgDaytimeConfig.new()
	var problems := settings.load_data(
		{
			"tone_sets":
			{
				"odd":
				{
					"tones": [[3, [1, 2, 3, 4]], [2, [0, 0, 0, 0]], [5, [1, 2]], [6, "x"]],
					"keys": [[1, "noon"]]
				},
				"empty": {"tones": []},
				"loud": {"tones": [[0, [300, -300, 0, 300]]], "keys": [[0, "day"]]}
			},
			"tone_set": "empty"
		},
		"daytime.json"
	)
	(
		assert_array(Array(problems))
		. is_equal(
			[
				"daytime.json: tone_sets.odd.tones: [2,[0,0,0,0]] is out of order; left out",
				"daytime.json: tone_sets.odd.tones: [5,[1,2]] is not [hour, a tone]; left out",
				'daytime.json: tone_sets.odd.tones: [6,"x"] is not [hour, a tone]; left out',
				'daytime.json: tone_sets.odd.keys: [1,"noon"] is not [hour, a moment]; left out',
				"daytime.json: tone_sets.empty has no tone; left out",
				"daytime.json: tone_set: no set empty; none",
			]
		)
	)
	assert_array(settings.tone_sets.keys()).is_equal(["odd", "loud"])
	assert_that(settings.tone_sets["odd"]).is_equal({"tones": [[3.0, Vector4(1, 2, 3, 4)]]})
	assert_that(settings.tone_sets["loud"]["tones"]).is_equal([[0.0, Vector4(255, -255, 0, 255)]])
	assert_that(settings.tone_sets["loud"]["keys"]).is_equal([[0.0, "day"]])
	assert_str(settings.tone_set).is_empty()


func test_a_tone_asked_at_once_shows_without_changing_over_time() -> void:
	var daytime := _world.daytime
	_outside()
	daytime.tone_set = &"steps"
	daytime.forced_hour = 6.0
	daytime.advance(0.0)
	daytime.forced_hour = 7.0
	daytime.tone_at_once = true
	daytime.advance(0.0)
	assert_that(daytime.map_tone()).is_equal(Vector4(17, -17, -34, 0))
