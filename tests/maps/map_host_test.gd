extends GdUnitTestSuite

# A game's own map host: the day's tint and the weather follow the maps there.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_host_given_later_takes_the_day_s_tint_and_the_weather_with_the_maps() -> void:
	var rain := WgWeather.new()
	rain.id = &"rain"
	_world.weather.register(rain)
	_world.weather.current = &"rain"
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	_world.daytime.advance(0.0)
	var viewport := SubViewport.new()
	_world.root.add_child(viewport)
	var host := Node2D.new()
	viewport.add_child(host)
	_world.maps.host = host
	map.reparent(host)
	_world.daytime.advance(0.0)
	_world.maps.map_changed.emit(map)
	assert_object(_world.daytime.canvas_modulate.get_parent()).is_same(host)
	assert_object(_world.weather.layer.get_parent()).is_same(host)
