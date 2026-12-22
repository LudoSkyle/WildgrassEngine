extends GdUnitTestSuite

# Studio's switches 56 to 60 say the weather shown, as the reference's
# `$env.apply_weather`: on as soon as a zone's weather comes.

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _held() -> Array:
	var switches := [&"switch_56", &"switch_57", &"switch_58", &"switch_59", &"switch_60"]
	return switches.filter(func(flag: StringName) -> bool: return _world.story.has(flag))


func test_a_zone_s_weather_turns_its_switch_on_at_once_the_last_one_s_off() -> void:
	var config := _world.config.get_config(&"weather") as WgWeatherConfig
	assert_bool(config.outside_only).is_false()
	for spec: Array in [[&"wet", &"rain"], [&"cold", &"snow"], [&"misty", &"fog"]]:
		var weather := WgWeather.new()
		weather.id = spec[1]
		_world.weather.register(weather)
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.weather = spec[1]
		_world.zones.register(zone)
	_world.maps.zone_changed.emit(&"", &"wet")
	assert_array(_held()).is_equal([&"switch_56"])
	_world.maps.zone_changed.emit(&"wet", &"cold")
	assert_array(_held()).is_equal([&"switch_59"])
	_world.maps.zone_changed.emit(&"cold", &"misty")
	assert_array(_held()).is_equal([&"switch_60"])
	# An event's storm is the reference's rain; hail is its snow's switch.
	_world.weather.current = &"storm"
	assert_array(_held()).is_equal([&"switch_56"])
	_world.weather.current = &"hail"
	assert_array(_held()).is_equal([&"switch_59"])
	_world.weather.current = &"sunny"
	assert_array(_held()).is_equal([&"switch_57"])
	_world.weather.current = &"sandstorm"
	assert_array(_held()).is_equal([&"switch_58"])
	_world.weather.current = &"none"
	assert_array(_held()).is_empty()
