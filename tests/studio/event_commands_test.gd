extends GdUnitTestSuite

# RPG Maker's commands of a Studio event written as the engine's (feature 10
# quater), those of lot 13: the timer, items, encounters, a button input,
# the player's transparency, the menu and the save screen.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")

var _events := StudioEvents.new("")


func before_test() -> void:
	_events = StudioEvents.new("")


func _built(code: int, parameters: Array) -> WgEventCommand:
	var made := _events.build_commands([{"code": code, "indent": 0, "parameters": parameters}])
	return made[0]


func test_control_timer_starts_on_its_seconds_or_stops() -> void:
	var started := _built(124, [0, 95]) as WgEventTimer
	assert_array([started.start, started.seconds]).is_equal([true, 95])
	var stopped := _built(124, [1, 95]) as WgEventTimer
	assert_array([stopped.start, stopped.seconds]).is_equal([false, 0])
	assert_dict(_events.raw_counts).is_empty()
